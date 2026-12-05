//This is the main Gate Engine for the whole simulator
module gateEngine #(
    parameter integer DATA_WIDTH = 18, //Data width of the inputs and outputs (18 bit signed)
    parameter integer FRAC_BITS = 16, //Fractional bits for the fixed-point representation
    parameter integer TAG_WIDTH = 16, //Width of the tag for identification
    parameter int ENGINE_LAT = 5 // total number of clock cycles it takes for the gate engine to process a pair of inputs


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
    input logic [TAG_WIDTH-1:0] tag_in, //Tag for the inputs
    input logic bypass_in,

    //-------------------Outputs-------------------

    output logic     out_valid, //1 when outputs this tick are valid

    //Outputs for the gate engine; 18-bit signed; Transformed pairs
    output logic signed [DATA_WIDTH-1:0] o0_real, o0_imag,
    output logic signed [DATA_WIDTH-1:0] o1_real, o1_imag,

    output logic [TAG_WIDTH-1:0] tag_out, //label that went in with this pair, now arriving with its result
    output logic sat // 1 if the any of the four outputs were clamped
);

// ENGINE_LAT is only a number the surrounding logic uses, it does not change the pipeline by itself, so this check makes sure it matches the real depth (simulation only)
// synthesis translate_off
    localparam int PIPE_DEPTH = 5; // stage 0, 1, 2, 3 and the output register
    initial begin
        if (ENGINE_LAT != PIPE_DEPTH)
            $error("ENGINE_LAT is %0d but the pipeline is %0d stages deep, update one of them", ENGINE_LAT, PIPE_DEPTH);
    end
// synthesis translate_on

// NOTE on reset style used in every stage below:
// only the valid bits (and sat) get a reset, so the pipeline starts out empty.
// The data registers have no reset, they only matter when valid is 1, and leaving the reset off
// lets Quartus pack them into the DSP blocks and avoids a high fanout reset/enable net on them.

//-------------------Stage 0: Input Register Stage-------------------


    logic                        s0_valid;
    logic                        s0_bypass;
    logic [TAG_WIDTH-1:0]        s0_tag;
    //Input Amplitude Pairs
    logic signed [DATA_WIDTH-1:0] s0_a0_re, s0_a0_im;
    logic signed [DATA_WIDTH-1:0] s0_a1_re, s0_a1_im;
    logic signed [DATA_WIDTH-1:0] s0_u00_re, s0_u00_im;
    logic signed [DATA_WIDTH-1:0] s0_u01_re, s0_u01_im;
    logic signed [DATA_WIDTH-1:0] s0_u10_re, s0_u10_im;
    logic signed [DATA_WIDTH-1:0] s0_u11_re, s0_u11_im;

    // reset only the valid bit to zero, so no stale data is treated as real after a reset
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            s0_valid <= 1'b0;
        end else begin
            s0_valid <= in_valid;
        end
    end

    // on the rising edge of the clock, capture the inputs into the stage 0 registers (no reset needed, see note above)
    always_ff @(posedge clk) begin
        s0_bypass <= bypass_in;
        s0_tag <= tag_in;
        s0_a0_re <= a0_real;
        s0_a0_im <= a0_imag;
        s0_a1_re <= a1_real;
        s0_a1_im <= a1_imag;
        s0_u00_re <= u00_real;
        s0_u00_im <= u00_imag;
        s0_u01_re <= u01_real;
        s0_u01_im <= u01_imag;
        s0_u10_re <= u10_real;
        s0_u10_im <= u10_imag;
        s0_u11_re <= u11_real;
        s0_u11_im <= u11_imag;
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
        end else begin
            // forward over the valid
            s1_valid  <= s0_valid;
        end
    end

    always_ff @(posedge clk) begin
        // forward over the bypass,and tag
        s1_bypass <= s0_bypass;
        s1_tag    <= s0_tag;
        s1_a0_re  <= s0_a0_re;
        s1_a0_im  <= s0_a0_im;
        s1_a1_re  <= s0_a1_re;
        s1_a1_im  <= s0_a1_im;

        // ------------ Output 0: u00 * a0 + u01 * a1 ------------
        // u00 * a0
        prod_u00r_a0r <= s0_u00_re * s0_a0_re;
        prod_u00i_a0i <= s0_u00_im * s0_a0_im;
        prod_u00r_a0i <= s0_u00_re * s0_a0_im;
        prod_u00i_a0r <= s0_u00_im * s0_a0_re;

        // u01 * a1
        prod_u01r_a1r <= s0_u01_re * s0_a1_re;
        prod_u01i_a1i <= s0_u01_im * s0_a1_im;
        prod_u01r_a1i <= s0_u01_re * s0_a1_im;
        prod_u01i_a1r <= s0_u01_im * s0_a1_re;

        // ------------ Output 1: u10 * a0 + u11 * a1 ------------
        // u10 * a0
        prod_u10r_a0r <= s0_u10_re * s0_a0_re;
        prod_u10i_a0i <= s0_u10_im * s0_a0_im;
        prod_u10r_a0i <= s0_u10_re * s0_a0_im;
        prod_u10i_a0r <= s0_u10_im * s0_a0_re;

        // u11 * a1
        prod_u11r_a1r <= s0_u11_re * s0_a1_re;
        prod_u11i_a1i <= s0_u11_im * s0_a1_im;
        prod_u11r_a1i <= s0_u11_re * s0_a1_im;
        prod_u11i_a1r <= s0_u11_im * s0_a1_re;
    end

//-------------------Stage 2: Signed Addition-------------------
    localparam int SUMWIDTH = PROD_WIDTH + 1; // width of sum
    logic s2_valid;
    logic s2_bypass;
    logic [TAG_WIDTH-1:0] s2_tag;

    logic signed [DATA_WIDTH-1:0] s2_a0_re, s2_a0_im;
    logic signed [DATA_WIDTH-1:0] s2_a1_re, s2_a1_im;

    //pairwise addition of the products to form the final outputs
    logic signed [SUMWIDTH-1:0]  s2_o0_re_p0, s2_o0_re_p1;
    logic signed [SUMWIDTH-1:0]  s2_o0_im_p0, s2_o0_im_p1;
    logic signed [SUMWIDTH-1:0]  s2_o1_re_p0, s2_o1_re_p1;
    logic signed [SUMWIDTH-1:0]  s2_o1_im_p0, s2_o1_im_p1;


    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // Reset registers
            s2_valid <= 1'b0;

        end else begin
            s2_valid <= s1_valid;
        end
    end

    always_ff @(posedge clk) begin
        s2_bypass <= s1_bypass;
        s2_tag <= s1_tag;
        s2_a0_re <= s1_a0_re;
        s2_a0_im <= s1_a0_im;
        s2_a1_re <= s1_a1_re;
        s2_a1_im <= s1_a1_im;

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

//-------------------Stage 3: Accumulate and Round-------------------
    localparam int signed ACCWIDTH = SUMWIDTH + 3; // width of accumulator, the 3 is just to give some headroom for the rounding and saturation logic
    localparam int signed ROUNDING_BIAS = 1 << (FRAC_BITS - 1); // rounding bias for fixed-point rounding, in our case it is gonna be 32768
    localparam logic signed [ACCWIDTH-1:0] ROUNDING_BIAS_SCALED = ACCWIDTH'(ROUNDING_BIAS);
    logic s3_valid;
    logic s3_bypass;
    logic [TAG_WIDTH-1:0] s3_tag;

    logic signed [DATA_WIDTH-1:0] s3_a0_re, s3_a0_im;
    logic signed [DATA_WIDTH-1:0] s3_a1_re, s3_a1_im;

    logic signed [ACCWIDTH-1:0] s3_o0_re, s3_o0_im;
    logic signed [ACCWIDTH-1:0] s3_o1_re, s3_o1_im;

    always_ff @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            // Reset registers
            s3_valid <= 1'b0;
        end else begin
            s3_valid <= s2_valid;
        end
    end

    always_ff @(posedge clk) begin
        s3_bypass <= s2_bypass;
        s3_tag <= s2_tag;
        s3_a0_re <= s2_a0_re;
        s3_a0_im <= s2_a0_im;
        s3_a1_re <= s2_a1_re;
        s3_a1_im <= s2_a1_im;

        // Accumulate the pairwise sums from stage 2
        //Round the outputs to the nearest fixed-point representation
        s3_o0_re <= ACCWIDTH'(s2_o0_re_p0) + ACCWIDTH'(s2_o0_re_p1) + ROUNDING_BIAS_SCALED;
        s3_o0_im <= ACCWIDTH'(s2_o0_im_p0) + ACCWIDTH'(s2_o0_im_p1) + ROUNDING_BIAS_SCALED;
        s3_o1_re <= ACCWIDTH'(s2_o1_re_p0) + ACCWIDTH'(s2_o1_re_p1) + ROUNDING_BIAS_SCALED;
        s3_o1_im <= ACCWIDTH'(s2_o1_im_p0) + ACCWIDTH'(s2_o1_im_p1) + ROUNDING_BIAS_SCALED;
    end

//-------------------Stage 4:Shifting back to Q2.16-------------------
    //signed 18-bit limits for q2.16 fixed-point representation
    localparam logic signed [ACCWIDTH-1:0] SATURATION_MAX = (1 << (DATA_WIDTH - 1)) - 1; // 131071
    localparam logic signed [ACCWIDTH-1:0] SATURATION_MIN = -(1 << (DATA_WIDTH - 1)); // -131072

    //the shifted outputs from stage 3, before saturation
    logic signed [ACCWIDTH-1:0] shifted_o0_re, shifted_o0_im;
    logic signed [ACCWIDTH-1:0] shifted_o1_re, shifted_o1_im;

    //clamped outputs after saturation
    logic signed [DATA_WIDTH-1:0] clamped_o0_re, clamped_o0_im;
    logic signed [DATA_WIDTH-1:0] clamped_o1_re, clamped_o1_im;

    logic sat_o0_re, sat_o0_im, sat_o1_re, sat_o1_im; // flags for saturation on each output

    //combinational block for shifting and saturation logic
    always_comb begin
        //Arithmetic shift right by FRAC_BITS to drop the extra 16 fractional bits of the product (Q4.32 -> Q4.16) before clamping to Q2.16
        shifted_o0_re = s3_o0_re >>> FRAC_BITS;
        shifted_o0_im = s3_o0_im >>> FRAC_BITS;
        shifted_o1_re = s3_o1_re >>> FRAC_BITS;
        shifted_o1_im = s3_o1_im >>> FRAC_BITS;

        //Saturation logic (the DATA_WIDTH'() cast just narrows the already-clamped value back down to 18 bits)
        clamped_o0_re = DATA_WIDTH'((shifted_o0_re > SATURATION_MAX) ? SATURATION_MAX :
                        (shifted_o0_re < SATURATION_MIN) ? SATURATION_MIN : shifted_o0_re);
        clamped_o0_im = DATA_WIDTH'((shifted_o0_im > SATURATION_MAX) ? SATURATION_MAX :
                        (shifted_o0_im < SATURATION_MIN) ? SATURATION_MIN : shifted_o0_im);
        clamped_o1_re = DATA_WIDTH'((shifted_o1_re > SATURATION_MAX) ? SATURATION_MAX :
                        (shifted_o1_re < SATURATION_MIN) ? SATURATION_MIN : shifted_o1_re);
        clamped_o1_im = DATA_WIDTH'((shifted_o1_im > SATURATION_MAX) ? SATURATION_MAX :
                        (shifted_o1_im < SATURATION_MIN) ? SATURATION_MIN : shifted_o1_im);

        //Set saturation flags
        sat_o0_re = (shifted_o0_re > SATURATION_MAX) || (shifted_o0_re < SATURATION_MIN);
        sat_o0_im = (shifted_o0_im > SATURATION_MAX) || (shifted_o0_im < SATURATION_MIN);
        sat_o1_re = (shifted_o1_re > SATURATION_MAX) || (shifted_o1_re < SATURATION_MIN);
        sat_o1_im = (shifted_o1_im > SATURATION_MAX) || (shifted_o1_im < SATURATION_MIN);

    end

    //Same as previous stages, just forwarding the valid signal (and sat, which gets a reset so it is never unknown) to the output
    always_ff @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            out_valid <= 1'b0;
            sat <= 1'b0;
        end else begin
            out_valid <= s3_valid;
            // a bypassed pair is never clamped; otherwise sat is 1 if any output saturated
            sat <= !s3_bypass && s3_valid && (sat_o0_re || sat_o0_im || sat_o1_re || sat_o1_im);
        end
    end

    // forward the tag and the data (no reset needed, see note above)
    always_ff @(posedge clk) begin
        tag_out <= s3_tag;
        // If bypass is asserted, forward the original inputs to the outputs; otherwise, forward the clamped outputs
        if (s3_bypass) begin
            o0_real <= s3_a0_re;
            o0_imag <= s3_a0_im;
            o1_real <= s3_a1_re;
            o1_imag <= s3_a1_im;
        end else begin
            o0_real <= clamped_o0_re;
            o0_imag <= clamped_o0_im;
            o1_real <= clamped_o1_re;
            o1_imag <= clamped_o1_im;
        end
    end


endmodule