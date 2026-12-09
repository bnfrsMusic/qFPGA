// general sweep controller
// designed to sweep a single gate over a state vector in-place, with a single source and destination bank
module sweeper #(
    parameter int N_MAX      = 11,
    parameter int DATA_WIDTH = 18,
    parameter int TAG_WIDTH  = 16,
    parameter int RAM_LAT    = 1
) (
    input  logic                          clk,
    input  logic                          rst_n,

    // Control (one-tick pulses)
    input  logic                          start,
    input  logic                          soft_reset,//src_bank back to A
    // Gate description (sampled on start)
    input  logic [3:0]                    n,
    input  logic [3:0]                    target,
    input  logic [N_MAX-1:0]              ctrl_mask,
    input  logic [N_MAX-1:0]              ctrl_val,
    // u00r,u00i,u01r,u01i,u10r,u10i,u11r,u11i, 18 bits each, u00r in the lowest bits
    input  logic [8*DATA_WIDTH-1:0]       mat_flat,

    // Status
    output logic                          busy,
    output logic                          done,           // 1-tick pulse (finished OR rejected)
    output logic                          err,            // 1-tick pulse together with done (gate rejected)
    output logic [2:0]                    err_code,       // valid from the err pulse on
    output logic                          src_bank,       // 0: A holds the state, 1: B
    output logic                          sat_pulse,      // 1 tick per non-bypassed engine output with clamping

    // Source bank read side
    output logic [N_MAX-1:0]              src_rd_addr,
    input  logic signed [DATA_WIDTH-1:0]  src_rd_re,
    input  logic signed [DATA_WIDTH-1:0]  src_rd_im,

    // Destination bank write side
    output logic                          dst_wr_en,
    output logic [N_MAX-1:0]              dst_wr_addr,
    output logic signed [DATA_WIDTH-1:0]  dst_wr_re,
    output logic signed [DATA_WIDTH-1:0]  dst_wr_im,

    // gateEngine
    output logic                          ge_in_valid,
    output logic signed [DATA_WIDTH-1:0]  ge_a0_real, ge_a0_imag, ge_a1_real, ge_a1_imag,
    output logic signed [DATA_WIDTH-1:0]  ge_u00_real, ge_u00_imag, ge_u01_real, ge_u01_imag,
    output logic signed [DATA_WIDTH-1:0]  ge_u10_real, ge_u10_imag, ge_u11_real, ge_u11_imag,
    output logic [TAG_WIDTH-1:0]          ge_tag_in,
    output logic                          ge_bypass_in,
    input  logic                          ge_out_valid,
    input  logic signed [DATA_WIDTH-1:0]  ge_o0_real, ge_o0_imag, ge_o1_real, ge_o1_imag,
    input  logic [TAG_WIDTH-1:0]          ge_tag_out,
    input  logic                          ge_sat
);
    typedef enum logic [2:0] { ST_IDLE, ST_PRIME, ST_ISSUE, ST_DRAIN, ST_FINISH } state_t;
    state_t state;

    // ---------- legality check (done before anything runs) ----------
    logic [2:0] chk_code;
    always_comb begin
        chk_code = 3'd0;
        if (n == 4'd0 || n > N_MAX)                                   chk_code = 3'd5; // n invalid
        else if (target >= n)                                         chk_code = 3'd2; // target not below n
        else if (ctrl_mask[target])                                   chk_code = 3'd3; // target bit inside ctrl_mask
        else if ((ctrl_mask >> n) != '0 || (ctrl_val & ~ctrl_mask) != '0)
                                                                      chk_code = 3'd4; // bits at/above n, or val outside mask
    end

    // ---------- latched gate (held constant for the whole sweep) ----------
    logic [3:0]                  t_l;
    logic [N_MAX-1:0]            mask_l, val_l, tbit_l;
    logic [8*DATA_WIDTH-1:0]     mat_l;

    always_comb begin
        ge_u00_real = mat_l[0*DATA_WIDTH +: DATA_WIDTH];
        ge_u00_imag = mat_l[1*DATA_WIDTH +: DATA_WIDTH];
        ge_u01_real = mat_l[2*DATA_WIDTH +: DATA_WIDTH];
        ge_u01_imag = mat_l[3*DATA_WIDTH +: DATA_WIDTH];
        ge_u10_real = mat_l[4*DATA_WIDTH +: DATA_WIDTH];
        ge_u10_imag = mat_l[5*DATA_WIDTH +: DATA_WIDTH];
        ge_u11_real = mat_l[6*DATA_WIDTH +: DATA_WIDTH];
        ge_u11_imag = mat_l[7*DATA_WIDTH +: DATA_WIDTH];
    end

    // ---------- counters ----------
    logic [N_MAX-2:0] pair_idx;
    logic [N_MAX-1:0] num_pairs, writes_done;
    logic             rd_phase;         // 0: read idx0, 1: read idx1

    // ---------- address generator (prefetches the next pair while the current one is read) ----------
    logic [N_MAX-1:0] gen_idx0, gen_idx1;
    logic             gen_match;
    logic             gen_en;
    logic [N_MAX-2:0] gen_i;
    assign gen_en = (state == ST_PRIME) || ((state == ST_ISSUE) && rd_phase);
    assign gen_i  = (state == ST_PRIME) ? '0 : (pair_idx + 1'b1);

    address_gen #(.N_MAX(N_MAX)) agen (
        .clk(clk), .en(gen_en), .i(gen_i), .t(t_l),
        .ctrl_mask(mask_l), .ctrl_val(val_l),
        .idx0(gen_idx0), .idx1(gen_idx1), .match(gen_match)
    );

    // ---------- read side ----------
    always_comb begin
        src_rd_addr = '0;
        if (state == ST_ISSUE)
            src_rd_addr = rd_phase ? gen_idx1 : gen_idx0;
    end

    // valid / tag / bypass travel with the read for RAM_LAT ticks
    logic                 pair_issue;
    assign pair_issue = (state == ST_ISSUE) && rd_phase;
    logic [RAM_LAT-1:0]   pair_valid_pipe, idx0_rd_pipe, byp_pipe;
    logic [TAG_WIDTH-1:0] tag_pipe [0:RAM_LAT-1];

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pair_valid_pipe <= '0;
            idx0_rd_pipe    <= '0;
            byp_pipe        <= '0;
            for (int k = 0; k < RAM_LAT; k++) tag_pipe[k] <= '0;
        end else begin
            pair_valid_pipe[0] <= pair_issue;
            idx0_rd_pipe[0]    <= (state == ST_ISSUE) && !rd_phase;
            byp_pipe[0]        <= !gen_match;
            tag_pipe[0]        <= TAG_WIDTH'(gen_idx0);
            for (int k = 1; k < RAM_LAT; k++) begin
                pair_valid_pipe[k] <= pair_valid_pipe[k-1];
                idx0_rd_pipe[k]    <= idx0_rd_pipe[k-1];
                byp_pipe[k]        <= byp_pipe[k-1];
                tag_pipe[k]        <= tag_pipe[k-1];
            end
        end
    end

    logic signed [DATA_WIDTH-1:0] a0_re_l, a0_im_l;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            a0_re_l <= '0; a0_im_l <= '0;
            ge_in_valid <= 1'b0;
            ge_a0_real <= '0; ge_a0_imag <= '0; ge_a1_real <= '0; ge_a1_imag <= '0;
            ge_tag_in <= '0; ge_bypass_in <= 1'b0;
        end else begin
            if (idx0_rd_pipe[RAM_LAT-1]) begin
                a0_re_l <= src_rd_re;
                a0_im_l <= src_rd_im;
            end
            ge_in_valid <= pair_valid_pipe[RAM_LAT-1];
            if (pair_valid_pipe[RAM_LAT-1]) begin
                ge_a0_real   <= a0_re_l;
                ge_a0_imag   <= a0_im_l;
                ge_a1_real   <= src_rd_re;
                ge_a1_imag   <= src_rd_im;
                ge_tag_in    <= tag_pipe[RAM_LAT-1];
                ge_bypass_in <= byp_pipe[RAM_LAT-1];
            end
        end
    end

    // ---------- write side: o0 at tag, then o1 at tag | (1<<t) on the next tick ----------
    logic                         wr_pending;
    logic [N_MAX-1:0]             wr_base;
    logic signed [DATA_WIDTH-1:0] wr_o1_re, wr_o1_im;

    assign sat_pulse = ge_out_valid && ge_sat;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            dst_wr_en <= 1'b0; dst_wr_addr <= '0; dst_wr_re <= '0; dst_wr_im <= '0;
            wr_pending <= 1'b0; wr_base <= '0; wr_o1_re <= '0; wr_o1_im <= '0;
        end else begin
            dst_wr_en <= 1'b0;
            if (ge_out_valid) begin
                dst_wr_en   <= 1'b1;
                dst_wr_addr <= ge_tag_out[N_MAX-1:0];
                dst_wr_re   <= ge_o0_real;
                dst_wr_im   <= ge_o0_imag;
                wr_base     <= ge_tag_out[N_MAX-1:0];
                wr_o1_re    <= ge_o1_real;
                wr_o1_im    <= ge_o1_imag;
                wr_pending  <= 1'b1;
            end else if (wr_pending) begin
                dst_wr_en   <= 1'b1;
                dst_wr_addr <= wr_base | tbit_l;
                dst_wr_re   <= wr_o1_re;
                dst_wr_im   <= wr_o1_im;
                wr_pending  <= 1'b0;
            end
        end
    end

    // ---------- main FSM ----------
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= ST_IDLE; busy <= 1'b0; done <= 1'b0; err <= 1'b0; err_code <= 3'd0;
            src_bank <= 1'b0;
            pair_idx <= '0; num_pairs <= '0; writes_done <= '0; rd_phase <= 1'b0;
            t_l <= '0; mask_l <= '0; val_l <= '0; tbit_l <= '0; mat_l <= '0;
        end else begin
            done <= 1'b0;
            err  <= 1'b0;

            // count finished pairs (second write of a pair is being issued)
            if (wr_pending) writes_done <= writes_done + 1'b1;

            case (state)
                ST_IDLE: begin
                    busy <= 1'b0;
                    if (soft_reset) src_bank <= 1'b0;
                    if (start) begin
                        if (chk_code != 3'd0) begin
                            err <= 1'b1; done <= 1'b1; err_code <= chk_code;   // rejected, nothing runs
                        end else begin
                            t_l       <= target;
                            mask_l    <= ctrl_mask;
                            val_l     <= ctrl_val;
                            tbit_l    <= N_MAX'(1) << target;
                            mat_l     <= mat_flat;
                            num_pairs <= N_MAX'(1) << (n - 1'b1);
                            pair_idx  <= '0;
                            rd_phase  <= 1'b0;
                            writes_done <= '0;
                            busy      <= 1'b1;
                            state     <= ST_PRIME;
                        end
                    end
                end
                ST_PRIME: state <= ST_ISSUE;     // address_gen loads pair 0 on this edge
                ST_ISSUE: begin
                    if (!rd_phase) rd_phase <= 1'b1;
                    else begin
                        rd_phase <= 1'b0;
                        pair_idx <= pair_idx + 1'b1;
                        if (N_MAX'(pair_idx) == num_pairs - 1'b1) state <= ST_DRAIN;
                    end
                end
                ST_DRAIN: begin
                    if (!wr_pending && (writes_done == num_pairs)) state <= ST_FINISH;
                end
                ST_FINISH: begin
                    busy     <= 1'b0;
                    done     <= 1'b1;
                    src_bank <= ~src_bank;       // the destination now holds the state
                    state    <= ST_IDLE;
                end
                default: state <= ST_IDLE;
            endcase
        end
    end
endmodule
