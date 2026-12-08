//testbench for runner and gateEngine
`timescale 1ns/1ps
module tb;
  logic clk=0, rst_n=0; always #10 clk=~clk;
  logic start=0; logic [3:0] nq=4;
  wire busy, done;
  wire a_rd_en, b_wr_en; wire [11:0] a_rd_addr, b_wr_addr;
  wire signed [17:0] a_rd_re, a_rd_im, b_wr_re, b_wr_im;
  wire ge_in_valid, ge_bypass_in, ge_out_valid, ge_sat;
  wire [15:0] ge_tag_in, ge_tag_out;
  wire signed [17:0] a0r,a0i,a1r,a1i,u00r,u00i,u01r,u01i,u10r,u10i,u11r,u11i,o0r,o0i,o1r,o1i;
  // RAM models: 32-bit words, 2048 deep, read latency 1, like onchip_memory2 s2
  logic [31:0] Are[0:2047], Aim[0:2047], Bre[0:2047], Bim[0:2047];
  logic [31:0] rd_re_q, rd_im_q;
  always_ff @(posedge clk) begin
    rd_re_q <= Are[a_rd_addr[10:0]];
    rd_im_q <= Aim[a_rd_addr[10:0]];
    if (b_wr_en) begin
      Bre[b_wr_addr[10:0]] <= {{14{b_wr_re[17]}}, b_wr_re};
      Bim[b_wr_addr[10:0]] <= {{14{b_wr_im[17]}}, b_wr_im};
    end
  end
  assign a_rd_re = rd_re_q[17:0];
  assign a_rd_im = rd_im_q[17:0];
  runner #(.DATA_WIDTH(18),.FRAC_BITS(16),.TAG_WIDTH(16),.ADDR_WIDTH(12),.MAX_QUBITS(11),.RAM_LAT(1)) r (
    .clk(clk),.rst_n(rst_n),.start(start),.num_qubits(nq),.busy(busy),.done(done),
    .a_rd_en(a_rd_en),.a_rd_addr(a_rd_addr),.a_rd_re(a_rd_re),.a_rd_im(a_rd_im),
    .b_wr_en(b_wr_en),.b_wr_addr(b_wr_addr),.b_wr_re(b_wr_re),.b_wr_im(b_wr_im),
    .ge_in_valid(ge_in_valid),.ge_a0_real(a0r),.ge_a0_imag(a0i),.ge_a1_real(a1r),.ge_a1_imag(a1i),
    .ge_u00_real(u00r),.ge_u00_imag(u00i),.ge_u01_real(u01r),.ge_u01_imag(u01i),
    .ge_u10_real(u10r),.ge_u10_imag(u10i),.ge_u11_real(u11r),.ge_u11_imag(u11i),
    .ge_tag_in(ge_tag_in),.ge_bypass_in(ge_bypass_in),.ge_out_valid(ge_out_valid),
    .ge_o0_real(o0r),.ge_o0_imag(o0i),.ge_o1_real(o1r),.ge_o1_imag(o1i),.ge_tag_out(ge_tag_out),.ge_sat(ge_sat));
  gateEngine #(.DATA_WIDTH(18),.FRAC_BITS(16),.TAG_WIDTH(16)) g (
    .clk(clk),.rst_n(rst_n),.in_valid(ge_in_valid),
    .a0_real(a0r),.a0_imag(a0i),.a1_real(a1r),.a1_imag(a1i),
    .u00_real(u00r),.u00_imag(u00i),.u01_real(u01r),.u01_imag(u01i),
    .u10_real(u10r),.u10_imag(u10i),.u11_real(u11r),.u11_imag(u11i),
    .tag_in(ge_tag_in),.bypass_in(ge_bypass_in),.out_valid(ge_out_valid),
    .o0_real(o0r),.o0_imag(o0i),.o1_real(o1r),.o1_imag(o1i),.tag_out(ge_tag_out),.sat(ge_sat));

  integer cyc, fd, k, N;
  initial begin
    if (!$value$plusargs("N=%d", N)) N = 4;
    nq = N[3:0];
    for (k=0;k<2048;k++) begin Are[k]=0; Aim[k]=0; Bre[k]=32'hDEAD; Bim[k]=32'hDEAD; end
    $readmemh("a_re.hex", Are); $readmemh("a_im.hex", Aim);
    repeat(5) @(posedge clk); rst_n=1; repeat(3) @(posedge clk);
    start=1; @(posedge clk); start=0;
    cyc=0;
    while (!done && cyc<100000) begin @(posedge clk); cyc++; end
    repeat(3) @(posedge clk);
    $display("done=%0d cycles=%0d", done, cyc);
    fd=$fopen("b_out.txt","w");
    for (k=0;k<(1<<N);k++) $fdisplay(fd,"%05x %05x", Bre[k][17:0], Bim[k][17:0]);
    $fclose(fd); $finish;
  end
endmodule
