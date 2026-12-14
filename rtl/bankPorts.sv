// routes the sweeper to the four state RAMs (s2 ports) and does ping-pong.
module bank_ports #(
    parameter int N_MAX = 11,
    parameter int DATA_WIDTH = 18
) (
    input  logic                         src_bank,
    // from the sweeper
    input  logic [N_MAX-1:0]             src_rd_addr,
    input  logic                         dst_wr_en,
    input  logic [N_MAX-1:0]             dst_wr_addr,
    input  logic signed [DATA_WIDTH-1:0] dst_wr_re,
    input  logic signed [DATA_WIDTH-1:0] dst_wr_im,
    output logic signed [DATA_WIDTH-1:0] src_rd_re,
    output logic signed [DATA_WIDTH-1:0] src_rd_im,
    // from the sequencer (INIT_BASIS): write into the source bank
    input  logic                         init_en,
    input  logic [N_MAX-1:0]             init_addr,
    input  logic signed [DATA_WIDTH-1:0] init_re,
    input  logic signed [DATA_WIDTH-1:0] init_im,
    // RAM s2 ports
    output logic [N_MAX-1:0]             a_addr,
    output logic                         a_we,
    output logic [31:0]                  a_wdata_re,
    output logic [31:0]                  a_wdata_im,
    input  logic [31:0]                  a_rdata_re,
    input  logic [31:0]                  a_rdata_im,
    output logic [N_MAX-1:0]             b_addr,
    output logic                         b_we,
    output logic [31:0]                  b_wdata_re,
    output logic [31:0]                  b_wdata_im,
    input  logic [31:0]                  b_rdata_re,
    input  logic [31:0]                  b_rdata_im
);
    // data to write: INIT data when initialising, otherwise the sweeper's result
    logic signed [DATA_WIDTH-1:0] wr_re, wr_im;
    assign wr_re = init_en ? init_re : dst_wr_re;
    assign wr_im = init_en ? init_im : dst_wr_im;

    logic [31:0] w_re, w_im;
    assign w_re = {{(32-DATA_WIDTH){wr_re[DATA_WIDTH-1]}}, wr_re};
    assign w_im = {{(32-DATA_WIDTH){wr_im[DATA_WIDTH-1]}}, wr_im};

    // bank A: written as the destination (src_bank=1) or by INIT while it is the source (src_bank=0)
    assign a_addr = src_bank ? dst_wr_addr : (init_en ? init_addr : src_rd_addr);
    assign a_we   = (src_bank & dst_wr_en) | (~src_bank & init_en);
    // bank B: the mirror image
    assign b_addr = src_bank ? (init_en ? init_addr : src_rd_addr) : dst_wr_addr;
    assign b_we   = (~src_bank & dst_wr_en) | (src_bank & init_en);

    assign a_wdata_re = w_re;  assign a_wdata_im = w_im;
    assign b_wdata_re = w_re;  assign b_wdata_im = w_im;
    assign src_rd_re  = src_bank ? b_rdata_re[DATA_WIDTH-1:0] : a_rdata_re[DATA_WIDTH-1:0];
    assign src_rd_im  = src_bank ? b_rdata_im[DATA_WIDTH-1:0] : a_rdata_im[DATA_WIDTH-1:0];
endmodule