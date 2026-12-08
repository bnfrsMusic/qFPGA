//address generator for the gateEngine.
//Outputs appear 1 clock after the inputs.
module address_gen #(
    parameter int N_MAX = 11
) (
    input  logic                 clk,
    input  logic                 en,
    input  logic [N_MAX-2:0]     i,
    input  logic [3:0]           t,
    input  logic [N_MAX-1:0]     ctrl_mask,
    input  logic [N_MAX-1:0]     ctrl_val,
    output logic [N_MAX-1:0]     idx0,
    output logic [N_MAX-1:0]     idx1,
    output logic                 match
);
    logic [N_MAX-1:0] i_ext, tbit, low_mask, low, high, idx0_c;
    // combinational logic to compute idx0, idx1, and match
    always_comb begin
        i_ext    = {1'b0, i};
        tbit     = N_MAX'(1) << t;
        low_mask = tbit - 1'b1;
        low      = i_ext & low_mask;
        high     = i_ext >> t;
        idx0_c   = (high << (t + 1'b1)) | low;
    end
    // sequential logic to register outputs
    always_ff @(posedge clk) begin
        if (en) begin
            idx0  <= idx0_c;
            idx1  <= idx0_c | tbit;
            match <= ((idx0_c & ctrl_mask) == ctrl_val);
        end
    end
endmodule
