//the sequencer. A tiny processor for quantum gates.
// walks through the instruction memory (a program written by the ARM), and for every
// instruction either initialises the state, runs one gate on the sweeper, or stops.
//
// Instruction format (64 bits):
//   [63:60] opcode   0 NOP, 1 INIT_BASIS, 2 APPLY_1Q, 3 HALT
//   [59:56] matrix_id   (APPLY_1Q) which entry of the matrix table
//   [55:52] target      (APPLY_1Q)
//   [51:36] ctrl_mask   (APPLY_1Q)
//   [35:20] ctrl_val    (APPLY_1Q)
//   [19:0]  imm         (INIT_BASIS) basis state index
//
// Error codes: 1 unknown opcode, 2 target not below n, 3 target bit inside ctrl_mask,
//              4 ctrl_mask/ctrl_val bits at or above n (or val outside mask), 5 n is 0 or above N_MAX,
//              6 ran to PROG_LEN without HALT, 7 INIT_BASIS index not below 2^n.
module sequencer #(
    parameter int N_MAX      = 11,
    parameter int DATA_WIDTH = 18
) (
    input  logic                         clk,
    input  logic                         rst_n,

    // from the register block
    input  logic                         start,        // one-tick pulse
    input  logic [3:0]                   n_qubits,
    input  logic [10:0]                  prog_len,

    // instruction memory: two 32-bit RAMs sharing one address (read latency 1)
    output logic [9:0]                   instr_addr,
    input  logic [31:0]                  instr_lo,
    input  logic [31:0]                  instr_hi,

    // matrix table select (the table lives in the register block)
    output logic [3:0]                   mat_sel,

    // to the sweeper (one gate per start)
    output logic                         sw_start,
    output logic [3:0]                   sw_n,
    output logic [3:0]                   sw_target,
    output logic [N_MAX-1:0]             sw_mask,
    output logic [N_MAX-1:0]             sw_val,
    input  logic                         sw_done,
    input  logic                         sw_err,
    input  logic [2:0]                   sw_err_code,

    // INIT_BASIS writes into the current state bank (through bank_ports)
    output logic                         init_en,
    output logic [N_MAX-1:0]             init_addr,
    output logic signed [DATA_WIDTH-1:0] init_re,
    output logic signed [DATA_WIDTH-1:0] init_im,

    // status
    output logic                         busy,
    output logic                         done,         // 1-tick pulse: HALT reached, or stopped on an error
    output logic                         err,          // 1-tick pulse together with done
    output logic [2:0]                   err_code,
    output logic [10:0]                  err_pc,       // instruction number that caused the error
    output logic                         gate_pulse    // 1 tick per finished APPLY_1Q
);
    typedef enum logic [3:0] {
        S_IDLE, S_FETCH, S_LATCH, S_DECODE, S_INIT, S_NEXT, S_GATE, S_GATE_WAIT, S_HALT, S_ERR
    } state_t;
    state_t state;

    logic [10:0] pc;
    logic [63:0] instr_q;
    logic [3:0]  n_l;                // n latched at start, held for the whole program
    logic [11:0] init_k;             // INIT counter (counts up to 2^n - 1, at most 2047)

    // ---------- instruction fields ----------
    logic [3:0]  opcode, tgt;
    logic [15:0] mask16, val16;
    logic [19:0] imm;
    assign opcode = instr_q[63:60];
    assign tgt    = instr_q[55:52];
    assign mask16 = instr_q[51:36];
    assign val16  = instr_q[35:20];
    assign imm    = instr_q[19:0];

    assign instr_addr = pc[9:0];
    assign mat_sel    = instr_q[59:56];

    // ---------- legality checks (done in DECODE, before anything runs) ----------
    logic [2:0] chk_apply;
    logic       imm_bad;
    always_comb begin
        chk_apply = 3'd0;
        if (tgt >= n_l)                                          chk_apply = 3'd2;
        else if (mask16[tgt])                                    chk_apply = 3'd3;
        else if ((mask16 >> n_l) != 16'd0 || (val16 & ~mask16) != 16'd0)
                                                                 chk_apply = 3'd4;
        imm_bad = (imm >= (20'd1 << n_l));
    end

    // ---------- gate request for the sweeper (held steady by instr_q) ----------
    assign sw_start  = (state == S_GATE);
    assign sw_n      = n_l;
    assign sw_target = tgt;
    assign sw_mask   = mask16[N_MAX-1:0];
    assign sw_val    = val16[N_MAX-1:0];

    wire [11:0] init_last = (12'd1 << n_l) - 12'd1;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE; pc <= '0; instr_q <= '0; n_l <= '0; init_k <= '0;
            init_en <= 1'b0; init_addr <= '0; init_re <= '0; init_im <= '0;
            busy <= 1'b0; done <= 1'b0; err <= 1'b0; err_code <= 3'd0; err_pc <= '0; gate_pulse <= 1'b0;
        end else begin
            // pulses and the INIT write strobe last one tick unless set again below
            done <= 1'b0; err <= 1'b0; gate_pulse <= 1'b0; init_en <= 1'b0;

            case (state)
                S_IDLE: begin
                    busy <= 1'b0;
                    if (start) begin
                        busy <= 1'b1;
                        pc   <= '0;
                        n_l  <= n_qubits;
                        if (n_qubits == 4'd0 || n_qubits > N_MAX) begin
                            err_code <= 3'd5; err_pc <= '0; state <= S_ERR;
                        end else state <= S_FETCH;
                    end
                end

                S_FETCH: begin            // pc drives the instruction RAM address this tick
                    if (pc >= prog_len || pc[10]) begin
                        err_code <= 3'd6; err_pc <= pc; state <= S_ERR;   // ran off the end without HALT
                    end else state <= S_LATCH;
                end

                S_LATCH: begin            // RAM data is valid this tick (read latency 1)
                    instr_q <= {instr_hi, instr_lo};
                    state   <= S_DECODE;
                end

                S_DECODE: begin
                    case (opcode)
                        4'd0: state <= S_NEXT;                                        // NOP
                        4'd1: begin                                                   // INIT_BASIS
                            if (imm_bad) begin err_code <= 3'd7; err_pc <= pc; state <= S_ERR; end
                            else begin init_k <= '0; state <= S_INIT; end
                        end
                        4'd2: begin                                                   // APPLY_1Q
                            if (chk_apply != 3'd0) begin err_code <= chk_apply; err_pc <= pc; state <= S_ERR; end
                            else state <= S_GATE;
                        end
                        4'd3: state <= S_HALT;                                         // HALT
                        default: begin err_code <= 3'd1; err_pc <= pc; state <= S_ERR; end
                    endcase
                end

                S_INIT: begin             // one write per tick: amplitude 1.0 at imm, zero elsewhere
                    init_en   <= 1'b1;
                    init_addr <= init_k[N_MAX-1:0];
                    init_re   <= (init_k == imm[11:0]) ? 18'sd65536 : 18'sd0;
                    init_im   <= 18'sd0;
                    if (init_k == init_last) state <= S_NEXT;
                    else init_k <= init_k + 1'b1;
                end

                S_GATE: state <= S_GATE_WAIT;     // sw_start is high during this tick

                S_GATE_WAIT: begin
                    if (sw_done) begin
                        if (sw_err) begin err_code <= sw_err_code; err_pc <= pc; state <= S_ERR; end
                        else begin gate_pulse <= 1'b1; state <= S_NEXT; end
                    end
                end

                S_NEXT: begin pc <= pc + 1'b1; state <= S_FETCH; end

                S_HALT: begin busy <= 1'b0; done <= 1'b1; state <= S_IDLE; end

                S_ERR:  begin busy <= 1'b0; done <= 1'b1; err <= 1'b1; state <= S_IDLE; end

                default: state <= S_IDLE;
            endcase
        end
    end
endmodule