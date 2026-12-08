

//lil runner script that will let us run the gateEngine (this will be replaced by a more sophisticated runner in the future) 
//runs single H gate on qubit 0 for a given number of qubits (1 to MAX_QUBITS)


module runner #(
    parameter int DATA_WIDTH = 18,
    parameter int FRAC_BITS  = 16,
    parameter int TAG_WIDTH  = 16,
    parameter int ADDR_WIDTH = 12,
    parameter int MAX_QUBITS = 11,
    parameter int RAM_LAT    = 1
) (
    input  logic                         clk,
    input  logic                         rst_n,

    // Control & status
    input  logic                         start,
    input  logic [$clog2(MAX_QUBITS+1)-1:0] num_qubits,
    output logic                         busy,
    output logic                         done,

    // Bank A read interface (source state)
    output logic                         a_rd_en,
    output logic [ADDR_WIDTH-1:0]        a_rd_addr,
    input  logic signed [DATA_WIDTH-1:0] a_rd_re,
    input  logic signed [DATA_WIDTH-1:0] a_rd_im,

    // Bank B write interface (destination state)
    output logic                         b_wr_en,
    output logic [ADDR_WIDTH-1:0]        b_wr_addr,
    output logic signed [DATA_WIDTH-1:0] b_wr_re,
    output logic signed [DATA_WIDTH-1:0] b_wr_im,

    // gateEngine interface
    output logic                         ge_in_valid,
    output logic signed [DATA_WIDTH-1:0] ge_a0_real,
    output logic signed [DATA_WIDTH-1:0] ge_a0_imag,
    output logic signed [DATA_WIDTH-1:0] ge_a1_real,
    output logic signed [DATA_WIDTH-1:0] ge_a1_imag,
    output logic signed [DATA_WIDTH-1:0] ge_u00_real,
    output logic signed [DATA_WIDTH-1:0] ge_u00_imag,
    output logic signed [DATA_WIDTH-1:0] ge_u01_real,
    output logic signed [DATA_WIDTH-1:0] ge_u01_imag,
    output logic signed [DATA_WIDTH-1:0] ge_u10_real,
    output logic signed [DATA_WIDTH-1:0] ge_u10_imag,
    output logic signed [DATA_WIDTH-1:0] ge_u11_real,
    output logic signed [DATA_WIDTH-1:0] ge_u11_imag,
    output logic [TAG_WIDTH-1:0]         ge_tag_in,
    output logic                         ge_bypass_in,

    input  logic                         ge_out_valid,
    input  logic signed [DATA_WIDTH-1:0] ge_o0_real,
    input  logic signed [DATA_WIDTH-1:0] ge_o0_imag,
    input  logic signed [DATA_WIDTH-1:0] ge_o1_real,
    input  logic signed [DATA_WIDTH-1:0] ge_o1_imag,
    input  logic [TAG_WIDTH-1:0]         ge_tag_out,
    input  logic                         ge_sat
);

    localparam int PAIR_CNT_WIDTH = (MAX_QUBITS > 0) ? MAX_QUBITS : 1;

    // Q2.16 Hadamard constants: +1/sqrt(2) ~= 0.70710678 * 65536 = 46341
    localparam logic signed [DATA_WIDTH-1:0] H_POS = 18'sd46341;
    localparam logic signed [DATA_WIDTH-1:0] H_NEG = -18'sd46341;

    typedef enum logic [1:0] {
        ST_IDLE,
        ST_ISSUE,
        ST_DRAIN,
        ST_DONE
    } state_t;

    state_t state, next_state;

    logic [PAIR_CNT_WIDTH-1:0] pair_idx;
    logic [PAIR_CNT_WIDTH:0]   num_pairs;
    logic [PAIR_CNT_WIDTH:0]   writes_done;
    logic                      rd_phase; // 0: read idx0 (2*k), 1: read idx1 (2*k + 1)

    //latched Bank A read data for amplitude 0 while amplitude 1 arrives
    logic signed [DATA_WIDTH-1:0] a0_re_latched, a0_im_latched;

    //RAM_LAT alignment pipeline for pair completion and idx0 tag
    logic [RAM_LAT-1:0]            pair_valid_pipe;
    logic [TAG_WIDTH-1:0]          pair_tag_pipe [0:RAM_LAT-1];

    //write-back state for writing o0 at tag_out, then o1 at tag_out + 1
    logic                      wr_pending;
    logic [ADDR_WIDTH-1:0]     wr_base_addr;
    logic signed [DATA_WIDTH-1:0] wr_o1_re_q, wr_o1_im_q;

    //hardcode H gate on qubit 0
    always_comb begin
        ge_u00_real  = H_POS;
        ge_u00_imag  = '0;
        ge_u01_real  = H_POS;
        ge_u01_imag  = '0;
        ge_u10_real  = H_POS;
        ge_u10_imag  = '0;
        ge_u11_real  = H_NEG;
        ge_u11_imag  = '0;
        ge_bypass_in = 1'b0;
    end

    //next-state logic
    always_comb begin
        next_state = state;
        case (state)
            ST_IDLE: begin
                if (start && (num_qubits >= 1) && (num_qubits <= MAX_QUBITS))
                    next_state = ST_ISSUE;
            end
            ST_ISSUE: begin
                if ((pair_idx == (num_pairs - 1'b1)) && (rd_phase == 1'b1))
                    next_state = ST_DRAIN;
            end
            ST_DRAIN: begin
                if (!wr_pending && (writes_done == num_pairs))
                    next_state = ST_DONE;
            end
            ST_DONE: begin
                next_state = ST_IDLE;
            end
            default: next_state = ST_IDLE;
        endcase
    end

    // Bank A read addressing (qubit 0 pairs: idx0 = {pair_idx, 1'b0}, idx1 = {pair_idx, 1'b1})
    always_comb begin
        a_rd_en   = 1'b0;
        a_rd_addr = '0;
        if (state == ST_ISSUE) begin
            a_rd_en = 1'b1;
            if (!rd_phase)
                a_rd_addr = {{(ADDR_WIDTH-PAIR_CNT_WIDTH-1){1'b0}}, pair_idx, 1'b0};
            else
                a_rd_addr = {{(ADDR_WIDTH-PAIR_CNT_WIDTH-1){1'b0}}, pair_idx, 1'b1};
        end
    end

    //Align pair_valid and idx0 tag with Bank A read latency (RAM_LAT)
    logic pair_issued_this_cycle;
    assign pair_issued_this_cycle = (state == ST_ISSUE) && (rd_phase == 1'b1);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pair_valid_pipe <= '0;
            for (int i = 0; i < RAM_LAT; i++) begin
                pair_tag_pipe[i] <= '0;
            end
        end else begin
            pair_valid_pipe[0] <= pair_issued_this_cycle;
            pair_tag_pipe[0]   <= {{(TAG_WIDTH-PAIR_CNT_WIDTH-1){1'b0}}, pair_idx, 1'b0};
            for (int i = 1; i < RAM_LAT; i++) begin
                pair_valid_pipe[i] <= pair_valid_pipe[i-1];
                pair_tag_pipe[i]   <= pair_tag_pipe[i-1];
            end
        end
    end

    // Track whether each read issued in ST_ISSUE was idx0 (even) vs idx1 (odd)
    logic [RAM_LAT-1:0] idx0_rd_pipe;
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            idx0_rd_pipe <= '0;
        end else begin
            idx0_rd_pipe[0] <= (state == ST_ISSUE) && (rd_phase == 1'b0);
            for (int i = 1; i < RAM_LAT; i++) begin
                idx0_rd_pipe[i] <= idx0_rd_pipe[i-1];
            end
        end
    end

    // Capture a0 when idx0 read data returns, and assert ge_in_valid with (a0, a1) when idx1 arrives
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            a0_re_latched <= '0;
            a0_im_latched <= '0;
            ge_in_valid   <= 1'b0;
            ge_a0_real    <= '0;
            ge_a0_imag    <= '0;
            ge_a1_real    <= '0;
            ge_a1_imag    <= '0;
            ge_tag_in     <= '0;
        end else begin
            if (idx0_rd_pipe[RAM_LAT-1]) begin
                a0_re_latched <= a_rd_re;
                a0_im_latched <= a_rd_im;
            end

            if (pair_valid_pipe[RAM_LAT-1]) begin
                ge_in_valid <= 1'b1;
                ge_a0_real  <= a0_re_latched;
                ge_a0_imag  <= a0_im_latched;
                ge_a1_real  <= a_rd_re;
                ge_a1_imag  <= a_rd_im;
                ge_tag_in   <= pair_tag_pipe[RAM_LAT-1];
            end else begin
                ge_in_valid <= 1'b0;
            end
        end
    end

    // //track whether the previous cycle issued an idx0 read vs idx1 read
    // logic [RAM_LAT-1:0] idx0_rd_pipe;
    // always_ff @(posedge clk or negedge rst_n) begin
    //     if (!rst_n) begin
    //         idx0_rd_pipe <= '0;
    //     end else begin
    //         idx0_rd_pipe[0] <= (state == ST_ISSUE) && (rd_phase == 1'b0);
    //         for (int i = 1; i < RAM_LAT; i++) begin
    //             idx0_rd_pipe[i] <= idx0_rd_pipe[i-1];
    //         end
    //     end
    // end

    //drive gateEngine inputs cleanly aligned with RAM_LAT = 1 (or general RAM_LAT)
    // always_ff @(posedge clk or negedge rst_n) begin
    //     if (!rst_n) begin
    //         a0_re_latched <= '0;
    //         a0_im_latched <= '0;
    //         ge_in_valid   <= 1'b0;
    //         ge_a0_real    <= '0;
    //         ge_a0_imag    <= '0;
    //         ge_a1_real    <= '0;
    //         ge_a1_imag    <= '0;
    //         ge_tag_in     <= '0;
    //     end else begin
    //         if (idx0_rd_pipe[RAM_LAT-1]) begin
    //             a0_re_latched <= a_rd_re;
    //             a0_im_latched <= a_rd_im;
    //         end

    //         if (pair_valid_pipe[RAM_LAT-1]) begin
    //             ge_in_valid <= 1'b1;
    //             ge_a0_real  <= a0_re_latched;
    //             ge_a0_imag  <= a0_im_latched;
    //             ge_a1_real  <= a_rd_re;
    //             ge_a1_imag  <= a_rd_im;
    //             ge_tag_in   <= pair_tag_pipe[RAM_LAT-1];
    //         end else begin
    //             ge_in_valid <= 1'b0;
    //         end
    //     end
    // end

    //FSM & sweep counters
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= ST_IDLE;
            pair_idx    <= '0;
            num_pairs   <= '0;
            writes_done <= '0;
            rd_phase    <= 1'b0;
            busy        <= 1'b0;
            done        <= 1'b0;
        end else begin
            state <= next_state;
            done  <= 1'b0;

            case (state)
                ST_IDLE: begin
                    busy        <= 1'b0;
                    pair_idx    <= '0;
                    rd_phase    <= 1'b0;
                    writes_done <= '0;
                    if (start && (num_qubits >= 1) && (num_qubits <= MAX_QUBITS)) begin
                        num_pairs <= (1'b1 << (num_qubits - 1));
                        busy      <= 1'b1;
                    end
                end

                ST_ISSUE: begin
                    busy <= 1'b1;
                    if (!rd_phase) begin
                        rd_phase <= 1'b1;
                    end else begin
                        rd_phase <= 1'b0;
                        if (pair_idx < (num_pairs - 1'b1))
                            pair_idx <= pair_idx + 1'b1;
                    end
                end

                ST_DRAIN: begin
                    busy <= 1'b1;
                end

                ST_DONE: begin
                    busy <= 1'b0;
                    done <= 1'b1;
                end

                default: begin
                    busy <= 1'b0;
                end
            endcase

            // Count each completed pair write-back to Bank B
            if (state == ST_IDLE && start) begin
                writes_done <= '0;
            end else if (wr_pending) begin
                writes_done <= writes_done + 1'b1;
            end
        end
    end

    //write o0 at tag_out on ge_out_valid, then write o1 at tag_out + 1 on next cycle
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            b_wr_en      <= 1'b0;
            b_wr_addr    <= '0;
            b_wr_re      <= '0;
            b_wr_im      <= '0;
            wr_pending   <= 1'b0;
            wr_base_addr <= '0;
            wr_o1_re_q   <= '0;
            wr_o1_im_q   <= '0;
        end else begin
            b_wr_en <= 1'b0;

            if (ge_out_valid) begin
                b_wr_en      <= 1'b1;
                b_wr_addr    <= ge_tag_out[ADDR_WIDTH-1:0];
                b_wr_re      <= ge_o0_real;
                b_wr_im      <= ge_o0_imag;
                wr_base_addr <= ge_tag_out[ADDR_WIDTH-1:0];
                wr_o1_re_q   <= ge_o1_real;
                wr_o1_im_q   <= ge_o1_imag;
                wr_pending   <= 1'b1;
            end else if (wr_pending) begin
                b_wr_en    <= 1'b1;
                b_wr_addr  <= wr_base_addr + 1'b1;
                b_wr_re    <= wr_o1_re_q;
                b_wr_im    <= wr_o1_im_q;
                wr_pending <= 1'b0;
            end
        end
    end

endmodule