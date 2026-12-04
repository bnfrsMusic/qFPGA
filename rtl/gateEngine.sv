//This is the main Gate Engine for the whole simulator
module gateEngine #(
    parameter integer DATA_WIDTH = 18, //Data width of the inputs and outputs (18 bit signed)
    parameter integer FRAC_BITS = 16, //Fractional bits for the fixed-point representation
    parameter integer TAG_WIDTH = 16 //Width of the tag for identification


)
(
    //-------------------Inputs-------------------
    input logic     clk, //CLock
    input logic     rst_n, //active-low reset
    input logic     in_valid,//1 when inputs this tick are valid


    // Real and imaginary pair inputs for gate engine; 18-bit signed
    input logic signed [DATA_WIDTH-1:0] a0_real, a0_imag,
    input logic signed [DATA_WIDTH-1:0] a1_real, a1_imag,

    //2x2 Unitary gate
    input logic signed [DATA_WIDTH-1:0] u00_real, u00_imag,
    input logic signed [DATA_WIDTH-1:0] u01_real, u01_imag,
    input logic signed [DATA_WIDTH-1:0] u10_real, u10_imag,
    input logic signed [DATA_WIDTH-1:0] u11_real, u11_imag,


    //Metadata for the gate engine
    input logic signed [TAG_WIDTH-1:0] tag_in, //Tag for the inputs
    input logic bypass_in,

    //-------------------Outputs-------------------

    output logic     out_valid, //1 when outputs this tick are valid

    //Outputs for the gate engine; 18-bit signed; Transformed pairs
    output logic signed [DATA_WIDTH-1:0] o0_real, o0_imag,
    output logic signed [DATA_WIDTH-1:0] o1_real, o1_imag,

    output logic signed [TAG_WIDTH-1:0] tag_out, //label that went in with this pair, now arriving with its result
    output logic sat, // 1 if the any of the four outputs were clamped
);
//-------------------Stage 0: Input Register Stage-------------------

    localparam int ENGINE_LAT = 5; // total number of clock cycles it takes for the gate engine to process a pair of inputs

    logic                        s0_valid;
    logic                        s0_bypass;
    logic [TAG_WIDTH-1:0]        s0_tag;
    //Input Amplitude Pairs
    logic signed [DATA_WIDTH-1:0] s0_a0_re, s0_a0_im;
    logic signed [DATA_WIDTH-1:0] s0_a1_re, s0_a1_im;

    // on the rising edge of the clock, if reset is not asserted, capture the inputs into the stage 0 registers
    always @(posedge clk or negedge rst_n) begin
        
        if (!rst_n) begin// reset all stage 0 registers to zero
            s0_valid <= 1'b0;
            s0_bypass <= 1'b0;
            s0_tag <= '0;
            s0_a0_re <= '0;
            s0_a0_im <= '0;
            s0_a1_re <= '0;
            s0_a1_im <= '0;
        end else if (in_valid) begin// if inputs are valid, capture them into the stage 0 registers
            s0_valid <= 1'b1;
            s0_bypass <= bypass_in;
            s0_tag <= tag_in;
            s0_a0_re <= a0_real;
            s0_a0_im <= a0_imag;
            s0_a1_re <= a1_real;
            s0_a1_im <= a1_imag;
        end else begin
            s0_valid <= 1'b0; // No valid input this cycle
        end        
    end

//-------------------Stage 1-------------------


endmodule