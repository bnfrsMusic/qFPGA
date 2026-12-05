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
    output logic sat // 1 if the any of the four outputs were clamped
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
    always_ff @(posedge clk or negedge rst_n) begin
        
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

//-------------------Stage 1: 18-bit Signed Multiplications-------------------
    localparam int PROD_WIDTH = 2 * DATA_WIDTH; // Width of the product of two DATA_WIDTH numbers (18-bit x 18-bit = 36-bit)

    logic s1_valid;              // Is the data in Stage 1 valid data
    logic s1_bypass;             // Should this pair bypass the gate math
    logic [TAG_WIDTH-1:0] s1_tag;// Destination/pair tag riding with the data

    logic signed [DATA_WIDTH-1:0] s1_a0_re, s1_a0_im; // Delayed input amplitude 0 (for bypass path)
    logic signed [DATA_WIDTH-1:0] s1_a1_re, s1_a1_im; // Delayed input amplitude 1 (for bypass path)

    // 16 registered 36-bit signed products:
    //   o0 = u00 * a0 + u01 * a1
    //   o1 = u10 * a0 + u11 * a1
    logic signed [PROD_WIDTH-1:0] prod_u00r_a0r, prod_u00i_a0i, prod_u00r_a0i, prod_u00i_a0r;
    logic signed [PROD_WIDTH-1:0] prod_u01r_a1r, prod_u01i_a1i, prod_u01r_a1i, prod_u01i_a1r;

    logic signed [PROD_WIDTH-1:0] prod_u10r_a0r, prod_u10i_a0i, prod_u10r_a0i, prod_u10i_a0r;
    logic signed [PROD_WIDTH-1:0] prod_u11r_a1r, prod_u11i_a1i, prod_u11r_a1i, prod_u11i_a1r;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // Reset registers
            s1_valid  <= 1'b0;
            s1_bypass <= 1'b0;
            s1_tag    <= '0;
            s1_a0_re  <= '0;
            s1_a0_im  <= '0;
            s1_a1_re  <= '0;
            s1_a1_im  <= '0;

            // Reset all 16 product registers
            prod_u00r_a0r <= '0;
            prod_u00i_a0i <= '0;
            prod_u00r_a0i <= '0;
            prod_u00i_a0r <= '0;

            prod_u01r_a1r <= '0;
            prod_u01i_a1i <= '0;
            prod_u01r_a1i <= '0;
            prod_u01i_a1r <= '0;

            prod_u10r_a0r <= '0;
            prod_u10i_a0i <= '0;
            prod_u10r_a0i <= '0;
            prod_u10i_a0r <= '0;

            prod_u11r_a1r <= '0;
            prod_u11i_a1i <= '0;
            prod_u11r_a1i <= '0;
            prod_u11i_a1r <= '0;
        end else begin
            // forward over the valid,bypass,and tag
            s1_valid  <= s0_valid;
            s1_bypass <= s0_bypass;
            s1_tag    <= s0_tag;
            s1_a0_re  <= s0_a0_re;
            s1_a0_im  <= s0_a0_im;
            s1_a1_re  <= s0_a1_re;
            s1_a1_im  <= s0_a1_im;

            // ------------ Output 0: u00 * a0 + u01 * a1 ------------
            // u00 * a0
            prod_u00r_a0r <= u00_real * s0_a0_re;
            prod_u00i_a0i <= u00_imag * s0_a0_im;
            prod_u00r_a0i <= u00_real * s0_a0_im;
            prod_u00i_a0r <= u00_imag * s0_a0_re;

            // u01 * a1
            prod_u01r_a1r <= u01_real * s0_a1_re;
            prod_u01i_a1i <= u01_imag * s0_a1_im;
            prod_u01r_a1i <= u01_real * s0_a1_im;
            prod_u01i_a1r <= u01_imag * s0_a1_re;

            // ------------ Output 1: u10 * a0 + u11 * a1 ------------
            // u10 * a0
            prod_u10r_a0r <= u10_real * s0_a0_re;
            prod_u10i_a0i <= u10_imag * s0_a0_im;
            prod_u10r_a0i <= u10_real * s0_a0_im;
            prod_u10i_a0r <= u10_imag * s0_a0_re;

            // u11 * a1
            prod_u11r_a1r <= u11_real * s0_a1_re;
            prod_u11i_a1i <= u11_imag * s0_a1_im;
            prod_u11r_a1i <= u11_real * s0_a1_im;
            prod_u11i_a1r <= u11_imag * s0_a1_re;
        end
    end

//-------------------Stage 2: Signed Addition-------------------
    localparam int SUMWIDTH = PROD_WIDTH + 1; // width of sum
    logic s2_valid;
    logic s2_bypass;
    logic [TAG_WIDTH-1:0] s2_tag;

    logic signed [PROD_WIDTH-1:0] s2_o0_re, s2_o0_im;
    logic signed [PROD_WIDTH-1:0] s2_o1_re, s2_o1_im;

    //pairwise addition of the products to form the final outputs
    logic signed [SUM_WIDTH-1:0]  s2_o0_re_p0, s2_o0_re_p1;
    logic signed [SUM_WIDTH-1:0]  s2_o0_im_p0, s2_o0_im_p1;
    logic signed [SUM_WIDTH-1:0]  s2_o1_re_p0, s2_o1_re_p1;
    logic signed [SUM_WIDTH-1:0]  s2_o1_im_p0, s2_o1_im_p1;


    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // Reset registers
            s2_valid <= 1'b0;
            s2_bypass <= 1'b0;
            s2_tag <= '0;

            // reset the outputs to zero
            s2_o0_re <= '0;
            s2_o0_im <= '0;
            s2_o1_re <= '0;
            s2_o1_im <= '0;
            
        end else begin
            s2_valid <= s1_valid;
            s2_bypass <= s1_bypass;
            s2_tag <= s1_tag;
            
            //Pairwise addition of the products from stage 1

            // ------------ Output 0: u00 * a0 + u01 * a1 ------------
            s2_o0_re_p0 <= prod_u00r_a0r - prod_u00i_a0i; // u00_re * a0_re - u00_im * a0_im
            s2_o0_re_p1 <= prod_u01r_a1r - prod_u01i_a1i; // u01_re * a1_re - u01_im * a1_im
            s2_o0_im_p0 <= prod_u00r_a0i + prod_u00i_a0r; // u00_re * a0_im + u00_im * a0_re
            s2_o0_im_p1 <= prod_u01r_a1i + prod_u01i_a1r; // u01_re * a1_im + u01_im * a1_re


            // ------------ Output 1: u10 * a0 + u11 * a1 ------------
            s2_o1_re_p0 <= prod_u10r_a0r - prod_u10i_a0i; // u10_re * a0_re - u10_im * a0_im
            s2_o1_re_p1 <= prod_u11r_a1r - prod_u11i_a1i; // u11_re * a1_re - u11_im * a1_im
            s2_o1_im_p0 <= prod_u10r_a0i + prod_u10i_a0r; // u10_re * a0_im + u10_im * a0_re
            s2_o1_im_p1 <= prod_u11r_a1i + prod_u11i_a1r; // u11_re * a1_im + u11_im * a1_re

        end
    end

//-------------------Stage 3: Accumulate and Round-------------------
    localparam int signed ACCWIDTH = SUM_WIDTH + 3; // width of accumulator, the 3 is just to give some headroom for the rounding and saturation logic
    localparam int signed ROUNDING_BIAS = 1 << (FRAC_BITS - 1); // rounding bias for fixed-point rounding, in our case it is gonna be 32768
    logic s3_valid;
    logic s3_bypass;
    logic [TAG_WIDTH-1:0] s3_tag;

    logic signed [SUM_WIDTH-1:0] s3_o0_re, s3_o0_im;
    logic signed [SUM_WIDTH-1:0] s3_o1_re, s3_o1_im;

    always_ff @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            // Reset registers
            s3_valid <= 1'b0;
            s3_bypass <= 1'b0;
            s3_tag <= '0;

            // reset the outputs to zero
            s3_o0_re <= '0;
            s3_o0_im <= '0;
            s3_o1_re <= '0;
            s3_o1_im <= '0;
        end else begin
            s3_valid <= s2_valid;
            s3_bypass <= s2_bypass;
            s3_tag <= s2_tag;

            // Accumulate the pairwise sums from stage 2
            s3_o0_re <= s2_o0_re_p0 + s2_o0_re_p1;
            s3_o0_im <= s2_o0_im_p0 + s2_o0_im_p1;
            s3_o1_re <= s2_o1_re_p0 + s2_o1_re_p1;
            s3_o1_im <= s2_o1_im_p0 + s2_o1_im_p1;
            
            //Round the outputs to the nearest fixed-point representation
            s3_o0_re <= s3_o0_re + ROUNDING_BIAS;
            s3_o0_im <= s3_o0_im + ROUNDING_BIAS;
            s3_o1_re <= s3_o1_re + ROUNDING_BIAS;
            s3_o1_im <= s3_o1_im + ROUNDING_BIAS;
        end
    

//-------------------Stage 4:Shifting back to Q2.16-------------------
    logic s4_valid;
    logic s4_bypass;
    logic [TAG_WIDTH-1:0] s4_tag;

    logic signed [DATA_WIDTH-1:0] s4_o0_re, s4_o0_im;
    logic signed [DATA_WIDTH-1:0] s4_o1_re, s4_o1_im;



    end

    




endmodule