// control/status registers behind an Avalon-MM slave, temporary, will be replaced with program memory 
module csr #(
    parameter int N_MAX = 11,
    parameter int DATA_WIDTH = 18
) (
    input  logic        clk,
    input  logic        rst_n,
    input  logic [11:0] address,
    input  logic        read,
    input  logic        write,
    input  logic [31:0] writedata,
    input  logic [3:0]  byteenable,
    output logic [31:0] readdata,
    output logic        readdatavalid,
    output logic        waitrequest,

    output logic        start,
    output logic        soft_reset,
    output logic [3:0]  n_qubits,
    output logic [3:0]  target,
    output logic [N_MAX-1:0] ctrl_mask,
    output logic [N_MAX-1:0] ctrl_val,
    output logic [8*DATA_WIDTH-1:0] mat_flat,

    input  logic        busy,
    input  logic        done,
    input  logic        err,
    input  logic [2:0]  err_code,
    input  logic        src_bank,
    input  logic        sat_pulse,
    output logic        status_done
);
    localparam logic [31:0] ID_VERSION = 32'h5146_0400;

    assign waitrequest = 1'b0;

    logic done_s, err_s;
    logic [2:0]  err_code_s;
    logic [31:0] cycle_count, gate_count, sat_count;
    logic [DATA_WIDTH-1:0] mat [0:7];
    assign status_done = done_s;

    always_comb begin
        for (int k = 0; k < 8; k++) mat_flat[k*DATA_WIDTH +: DATA_WIDTH] = mat[k];
    end

    wire [11:0] a = {address[11:2], 2'b00};

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            start <= 1'b0; soft_reset <= 1'b0;
            n_qubits <= 4'd4; target <= '0; ctrl_mask <= '0; ctrl_val <= '0;
            for (int k = 0; k < 8; k++) mat[k] <= '0;
            done_s <= 1'b0; err_s <= 1'b0; err_code_s <= 3'd0;
            cycle_count <= '0; gate_count <= '0; sat_count <= '0;
            readdata <= '0; readdatavalid <= 1'b0;
        end else begin
            start <= 1'b0;
            soft_reset <= 1'b0;
            readdatavalid <= read;

            // ----- writes -----
            if (write) begin
                case (a)
                    12'h004: begin start <= writedata[0]; soft_reset <= writedata[1]; end
                    12'h00C: n_qubits  <= writedata[3:0];
                    12'h100: target    <= writedata[3:0];
                    12'h104: ctrl_mask <= writedata[N_MAX-1:0];
                    12'h108: ctrl_val  <= writedata[N_MAX-1:0];
                    default: begin
                        if (a >= 12'h120 && a <= 12'h13C) mat[a[4:2]] <= writedata[DATA_WIDTH-1:0];
                    end
                endcase
            end

            // ----- status / counters -----
            if (start || soft_reset) begin done_s <= 1'b0; err_s <= 1'b0; err_code_s <= 3'd0; end
            if (done) done_s <= 1'b1;
            if (err)  begin err_s <= 1'b1; err_code_s <= err_code; end
            if (start) cycle_count <= '0;
            else if (busy) cycle_count <= cycle_count + 1'b1;
            if (soft_reset) begin
                gate_count <= '0; sat_count <= '0; err_code_s <= 3'd0; cycle_count <= '0;
            end else begin
                if (done && !err) gate_count <= gate_count + 1'b1;
                if (sat_pulse)    sat_count  <= sat_count + 1'b1;
            end

            // ----- reads (data valid one tick after the read) -----
            case (a)
                12'h000: readdata <= ID_VERSION;
                12'h008: readdata <= {29'b0, err_s, done_s, busy};
                12'h00C: readdata <= {28'b0, n_qubits};
                12'h014: readdata <= cycle_count;
                12'h018: readdata <= gate_count;
                12'h01C: readdata <= sat_count;
                12'h020: readdata <= {31'b0, src_bank};
                12'h024: readdata <= {29'b0, err_code_s};
                12'h100: readdata <= {28'b0, target};
                12'h104: readdata <= 32'(ctrl_mask);
                12'h108: readdata <= 32'(ctrl_val);
                default: begin
                    if (a >= 12'h120 && a <= 12'h13C)
                        readdata <= {{(32-DATA_WIDTH){mat[a[4:2]][DATA_WIDTH-1]}}, mat[a[4:2]]};
                    else readdata <= 32'd0;
                end
            endcase
        end
    end
endmodule
