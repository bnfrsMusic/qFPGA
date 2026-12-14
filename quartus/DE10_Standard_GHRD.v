// ============================================================================
// Copyright (c) 2016 by Terasic Technologies Inc.
// ============================================================================
//
// Permission:
//
//   Terasic grants permission to use and modify this code for use
//   in synthesis for all Terasic Development Boards and Altera Development 
//   Kits made by Terasic.  Other use of this code, including the selling 
//   ,duplication, or modification of any portion is strictly prohibited.
//
// Disclaimer:
//
//   This VHDL/Verilog or C/C++ source code is intended as a design reference
//   which illustrates how these types of functions can be implemented.
//   It is the user's responsibility to verify their design for
//   consistency and functionality through the use of formal
//   verification methods.  Terasic provides no warranty regarding the use 
//   or functionality of this code.
//
// ============================================================================
//           
//  Terasic Technologies Inc
//  9F., No.176, Sec.2, Gongdao 5th Rd, East Dist, Hsinchu City, 30070. Taiwan
//  
//  
//                     web: http://www.terasic.com/  
//                     email: support@terasic.com
//
// ============================================================================
//Date:  Tue Sep 27 10:46:00 2016
// ============================================================================

`define ENABLE_HPS
//`define ENABLE_HSMC

module DE10_Standard_GHRD(


      ///////// CLOCK /////////
      input              CLOCK2_50,
      input              CLOCK3_50,
      input              CLOCK4_50,
      input              CLOCK_50,

      ///////// KEY /////////
      input    [ 3: 0]   KEY,

      ///////// SW /////////
      input    [ 9: 0]   SW,

      ///////// LED /////////
      output   [ 9: 0]   LEDR,

      ///////// Seg7 /////////
      output   [ 6: 0]   HEX0,
      output   [ 6: 0]   HEX1,
      output   [ 6: 0]   HEX2,
      output   [ 6: 0]   HEX3,
      output   [ 6: 0]   HEX4,
      output   [ 6: 0]   HEX5,

      ///////// SDRAM /////////
      output             DRAM_CLK,
      output             DRAM_CKE,
      output   [12: 0]   DRAM_ADDR,
      output   [ 1: 0]   DRAM_BA,
      inout    [15: 0]   DRAM_DQ,
      output             DRAM_LDQM,
      output             DRAM_UDQM,
      output             DRAM_CS_N,
      output             DRAM_WE_N,
      output             DRAM_CAS_N,
      output             DRAM_RAS_N,

      ///////// Video-In /////////
      input              TD_CLK27,
      input              TD_HS,
      input              TD_VS,
      input    [ 7: 0]   TD_DATA,
      output             TD_RESET_N,

      ///////// VGA /////////
      output             VGA_CLK,
      output             VGA_HS,
      output             VGA_VS,
      output   [ 7: 0]   VGA_R,
      output   [ 7: 0]   VGA_G,
      output   [ 7: 0]   VGA_B,
      output             VGA_BLANK_N,
      output             VGA_SYNC_N,

      ///////// Audio /////////
      inout              AUD_BCLK,
      output             AUD_XCK,
      inout              AUD_ADCLRCK,
      input              AUD_ADCDAT,
      inout              AUD_DACLRCK,
      output             AUD_DACDAT,

      ///////// PS2 /////////
      inout              PS2_CLK,
      inout              PS2_CLK2,
      inout              PS2_DAT,
      inout              PS2_DAT2,

      ///////// ADC /////////
      output             ADC_SCLK,
      input              ADC_DOUT,
      output             ADC_DIN,
      output             ADC_CONVST,

      ///////// I2C for Audio and Video-In /////////
      output             FPGA_I2C_SCLK,
      inout              FPGA_I2C_SDAT,

      ///////// GPIO /////////
      inout    [35: 0]   GPIO,

`ifdef ENABLE_HSMC
      ///////// HSMC /////////
      input              HSMC_CLKIN_P1,
      input              HSMC_CLKIN_N1,
      input              HSMC_CLKIN_P2,
      input              HSMC_CLKIN_N2,
      output             HSMC_CLKOUT_P1,
      output             HSMC_CLKOUT_N1,
      output             HSMC_CLKOUT_P2,
      output             HSMC_CLKOUT_N2,
      inout    [16: 0]   HSMC_TX_D_P,
      inout    [16: 0]   HSMC_TX_D_N,
      inout    [16: 0]   HSMC_RX_D_P,
      inout    [16: 0]   HSMC_RX_D_N,
      input              HSMC_CLKIN0,
      output             HSMC_CLKOUT0,
      inout    [ 3: 0]   HSMC_D,
      output             HSMC_SCL,
      inout              HSMC_SDA,
`endif /*ENABLE_HSMC*/

`ifdef ENABLE_HPS
      ///////// HPS /////////
      inout              HPS_CONV_USB_N,
      output      [14:0] HPS_DDR3_ADDR,
      output      [2:0]  HPS_DDR3_BA,
      output             HPS_DDR3_CAS_N,
      output             HPS_DDR3_CKE,
      output             HPS_DDR3_CK_N,
      output             HPS_DDR3_CK_P,
      output             HPS_DDR3_CS_N,
      output      [3:0]  HPS_DDR3_DM,
      inout       [31:0] HPS_DDR3_DQ,
      inout       [3:0]  HPS_DDR3_DQS_N,
      inout       [3:0]  HPS_DDR3_DQS_P,
      output             HPS_DDR3_ODT,
      output             HPS_DDR3_RAS_N,
      output             HPS_DDR3_RESET_N,
      input              HPS_DDR3_RZQ,
      output             HPS_DDR3_WE_N,
      output             HPS_ENET_GTX_CLK,
      inout              HPS_ENET_INT_N,
      output             HPS_ENET_MDC,
      inout              HPS_ENET_MDIO,
      input              HPS_ENET_RX_CLK,
      input       [3:0]  HPS_ENET_RX_DATA,
      input              HPS_ENET_RX_DV,
      output      [3:0]  HPS_ENET_TX_DATA,
      output             HPS_ENET_TX_EN,
      inout       [3:0]  HPS_FLASH_DATA,
      output             HPS_FLASH_DCLK,
      output             HPS_FLASH_NCSO,
      inout              HPS_GSENSOR_INT,
      inout              HPS_I2C1_SCLK,
      inout              HPS_I2C1_SDAT,
      inout              HPS_I2C2_SCLK,
      inout              HPS_I2C2_SDAT,
      inout              HPS_I2C_CONTROL,
      inout              HPS_KEY,
      inout              HPS_LCM_BK,
      inout              HPS_LCM_D_C,
      inout              HPS_LCM_RST_N,
      output             HPS_LCM_SPIM_CLK,
      output             HPS_LCM_SPIM_MOSI,
      output             HPS_LCM_SPIM_SS,
		input 				 HPS_LCM_SPIM_MISO,
      inout              HPS_LED,
      inout              HPS_LTC_GPIO,
      output             HPS_SD_CLK,
      inout              HPS_SD_CMD,
      inout       [3:0]  HPS_SD_DATA,
      output             HPS_SPIM_CLK,
      input              HPS_SPIM_MISO,
      output             HPS_SPIM_MOSI,
      inout              HPS_SPIM_SS,
      input              HPS_UART_RX,
      output             HPS_UART_TX,
      input              HPS_USB_CLKOUT,
      inout       [7:0]  HPS_USB_DATA,
      input              HPS_USB_DIR,
      input              HPS_USB_NXT,
      output             HPS_USB_STP,
`endif /*ENABLE_HPS*/
      ///////// IR /////////
      output             IRDA_TXD,
      input              IRDA_RXD
);


//=======================================================
//  REG/WIRE declarations
//=======================================================
//=======================================================
//  REG/WIRE declarations
//=======================================================
  wire  hps_fpga_reset_n;
  wire [3:0] fpga_debounced_buttons;
  wire [8:0]  fpga_led_internal;
  wire [2:0]  hps_reset_req;
  wire        hps_cold_reset;
  wire        hps_warm_reset;
  wire        hps_debug_reset;
  wire [27:0] stm_hw_events;
  wire        fpga_clk_50;
// connection of internal logics
  assign LEDR[9:1] = fpga_led_internal;
  assign stm_hw_events    = {{4{1'b0}}, SW, fpga_led_internal, fpga_debounced_buttons};
  assign fpga_clk_50=CLOCK_50;
  // CSR bus (from the exported csr_bridge master)
  wire [11:0] csr_address;
  wire        csr_read, csr_write, csr_readdatavalid, csr_waitrequest;
  wire [31:0] csr_writedata, csr_readdata;
  wire [3:0]  csr_byteenable;
  // csr <-> sequencer
  wire        cs_start, cs_soft_reset, csr_status_done, gate_pulse;
  wire [3:0]  cs_n;
  wire [10:0] cs_prog_len;
  wire [3:0]  mat_sel;
  wire [143:0] sw_mat;
  wire        seq_busy, seq_done, seq_err;
  wire [2:0]  seq_err_code;
  wire [10:0] seq_err_pc;
  // sequencer <-> sweeper
  wire        sw_start, sw_busy, sw_done, sw_err, sw_src_bank, sw_sat_pulse;
  wire [3:0]  sw_n, sw_target;
  wire [10:0] sw_mask, sw_val;
  wire [2:0]  sw_err_code;
  // sequencer <-> bank_ports (INIT_BASIS writes)
  wire        init_en;
  wire [10:0] init_addr;
  wire signed [17:0] init_re, init_im;
  // sequencer <-> instruction RAMs (port s2 of instr_lo / instr_hi)
  wire [9:0]  instr_addr;
  wire [31:0] instr_lo_rd, instr_hi_rd;
  // sweeper <-> banks
  wire [10:0] src_rd_addr, dst_wr_addr;
  wire        dst_wr_en;
  wire signed [17:0] src_rd_re, src_rd_im, dst_wr_re, dst_wr_im;
  wire [10:0] a_addr, b_addr;
  wire        a_we, b_we;
  wire [31:0] a_wdata_re, a_wdata_im, b_wdata_re, b_wdata_im;
  wire [31:0] a_rdata_re, a_rdata_im, b_rdata_re, b_rdata_im;
  // sweeper <-> gateEngine
  wire        ge_in_valid, ge_bypass_in, ge_out_valid, ge_sat;
  wire [15:0] ge_tag_in, ge_tag_out;
  wire signed [17:0] ge_a0_re, ge_a0_im, ge_a1_re, ge_a1_im;
  wire signed [17:0] ge_u00_re, ge_u00_im, ge_u01_re, ge_u01_im;
  wire signed [17:0] ge_u10_re, ge_u10_im, ge_u11_re, ge_u11_im;
  wire signed [17:0] ge_o0_re, ge_o0_im, ge_o1_re, ge_o1_im;
//=======================================================
//  Structural coding
//=======================================================
soc_system u0 (      
		  .clk_clk                               (CLOCK_50),                             //                clk.clk
		  .reset_reset_n                         (1'b1),                                 //                reset.reset_n
		  //HPS ddr3
		  .memory_mem_a                          ( HPS_DDR3_ADDR),                       //                memory.mem_a
        .memory_mem_ba                         ( HPS_DDR3_BA),                         //                .mem_ba
        .memory_mem_ck                         ( HPS_DDR3_CK_P),                       //                .mem_ck
        .memory_mem_ck_n                       ( HPS_DDR3_CK_N),                       //                .mem_ck_n
        .memory_mem_cke                        ( HPS_DDR3_CKE),                        //                .mem_cke
        .memory_mem_cs_n                       ( HPS_DDR3_CS_N),                       //                .mem_cs_n
        .memory_mem_ras_n                      ( HPS_DDR3_RAS_N),                      //                .mem_ras_n
        .memory_mem_cas_n                      ( HPS_DDR3_CAS_N),                      //                .mem_cas_n
        .memory_mem_we_n                       ( HPS_DDR3_WE_N),                       //                .mem_we_n
        .memory_mem_reset_n                    ( HPS_DDR3_RESET_N),                    //                .mem_reset_n
        .memory_mem_dq                         ( HPS_DDR3_DQ),                         //                .mem_dq
        .memory_mem_dqs                        ( HPS_DDR3_DQS_P),                      //                .mem_dqs
        .memory_mem_dqs_n                      ( HPS_DDR3_DQS_N),                      //                .mem_dqs_n
        .memory_mem_odt                        ( HPS_DDR3_ODT),                        //                .mem_odt
        .memory_mem_dm                         ( HPS_DDR3_DM),                         //                .mem_dm
        .memory_oct_rzqin                      ( HPS_DDR3_RZQ),                        //                .oct_rzqin
       //HPS ethernet		
	     .hps_0_hps_io_hps_io_emac1_inst_TX_CLK ( HPS_ENET_GTX_CLK),       //                             hps_0_hps_io.hps_io_emac1_inst_TX_CLK
        .hps_0_hps_io_hps_io_emac1_inst_TXD0   ( HPS_ENET_TX_DATA[0] ),   //                             .hps_io_emac1_inst_TXD0
        .hps_0_hps_io_hps_io_emac1_inst_TXD1   ( HPS_ENET_TX_DATA[1] ),   //                             .hps_io_emac1_inst_TXD1
        .hps_0_hps_io_hps_io_emac1_inst_TXD2   ( HPS_ENET_TX_DATA[2] ),   //                             .hps_io_emac1_inst_TXD2
        .hps_0_hps_io_hps_io_emac1_inst_TXD3   ( HPS_ENET_TX_DATA[3] ),   //                             .hps_io_emac1_inst_TXD3
        .hps_0_hps_io_hps_io_emac1_inst_RXD0   ( HPS_ENET_RX_DATA[0] ),   //                             .hps_io_emac1_inst_RXD0
        .hps_0_hps_io_hps_io_emac1_inst_MDIO   ( HPS_ENET_MDIO ),         //                             .hps_io_emac1_inst_MDIO
        .hps_0_hps_io_hps_io_emac1_inst_MDC    ( HPS_ENET_MDC  ),         //                             .hps_io_emac1_inst_MDC
        .hps_0_hps_io_hps_io_emac1_inst_RX_CTL ( HPS_ENET_RX_DV),         //                             .hps_io_emac1_inst_RX_CTL
        .hps_0_hps_io_hps_io_emac1_inst_TX_CTL ( HPS_ENET_TX_EN),         //                             .hps_io_emac1_inst_TX_CTL
        .hps_0_hps_io_hps_io_emac1_inst_RX_CLK ( HPS_ENET_RX_CLK),        //                             .hps_io_emac1_inst_RX_CLK
        .hps_0_hps_io_hps_io_emac1_inst_RXD1   ( HPS_ENET_RX_DATA[1] ),   //                             .hps_io_emac1_inst_RXD1
        .hps_0_hps_io_hps_io_emac1_inst_RXD2   ( HPS_ENET_RX_DATA[2] ),   //                             .hps_io_emac1_inst_RXD2
        .hps_0_hps_io_hps_io_emac1_inst_RXD3   ( HPS_ENET_RX_DATA[3] ),   //                             .hps_io_emac1_inst_RXD3
       //HPS QSPI  
		  .hps_0_hps_io_hps_io_qspi_inst_IO0     ( HPS_FLASH_DATA[0]    ),     //                               .hps_io_qspi_inst_IO0
        .hps_0_hps_io_hps_io_qspi_inst_IO1     ( HPS_FLASH_DATA[1]    ),     //                               .hps_io_qspi_inst_IO1
        .hps_0_hps_io_hps_io_qspi_inst_IO2     ( HPS_FLASH_DATA[2]    ),     //                               .hps_io_qspi_inst_IO2
        .hps_0_hps_io_hps_io_qspi_inst_IO3     ( HPS_FLASH_DATA[3]    ),     //                               .hps_io_qspi_inst_IO3
        .hps_0_hps_io_hps_io_qspi_inst_SS0     ( HPS_FLASH_NCSO    ),        //                               .hps_io_qspi_inst_SS0
        .hps_0_hps_io_hps_io_qspi_inst_CLK     ( HPS_FLASH_DCLK    ),        //                               .hps_io_qspi_inst_CLK
       //HPS SD card 
		  .hps_0_hps_io_hps_io_sdio_inst_CMD     ( HPS_SD_CMD    ),           //                               .hps_io_sdio_inst_CMD
        .hps_0_hps_io_hps_io_sdio_inst_D0      ( HPS_SD_DATA[0]     ),      //                               .hps_io_sdio_inst_D0
        .hps_0_hps_io_hps_io_sdio_inst_D1      ( HPS_SD_DATA[1]     ),      //                               .hps_io_sdio_inst_D1
        .hps_0_hps_io_hps_io_sdio_inst_CLK     ( HPS_SD_CLK   ),            //                               .hps_io_sdio_inst_CLK
        .hps_0_hps_io_hps_io_sdio_inst_D2      ( HPS_SD_DATA[2]     ),      //                               .hps_io_sdio_inst_D2
        .hps_0_hps_io_hps_io_sdio_inst_D3      ( HPS_SD_DATA[3]     ),      //                               .hps_io_sdio_inst_D3
       //HPS USB 		  
		  .hps_0_hps_io_hps_io_usb1_inst_D0      ( HPS_USB_DATA[0]    ),      //                               .hps_io_usb1_inst_D0
        .hps_0_hps_io_hps_io_usb1_inst_D1      ( HPS_USB_DATA[1]    ),      //                               .hps_io_usb1_inst_D1
        .hps_0_hps_io_hps_io_usb1_inst_D2      ( HPS_USB_DATA[2]    ),      //                               .hps_io_usb1_inst_D2
        .hps_0_hps_io_hps_io_usb1_inst_D3      ( HPS_USB_DATA[3]    ),      //                               .hps_io_usb1_inst_D3
        .hps_0_hps_io_hps_io_usb1_inst_D4      ( HPS_USB_DATA[4]    ),      //                               .hps_io_usb1_inst_D4
        .hps_0_hps_io_hps_io_usb1_inst_D5      ( HPS_USB_DATA[5]    ),      //                               .hps_io_usb1_inst_D5
        .hps_0_hps_io_hps_io_usb1_inst_D6      ( HPS_USB_DATA[6]    ),      //                               .hps_io_usb1_inst_D6
        .hps_0_hps_io_hps_io_usb1_inst_D7      ( HPS_USB_DATA[7]    ),      //                               .hps_io_usb1_inst_D7
        .hps_0_hps_io_hps_io_usb1_inst_CLK     ( HPS_USB_CLKOUT    ),       //                               .hps_io_usb1_inst_CLK
        .hps_0_hps_io_hps_io_usb1_inst_STP     ( HPS_USB_STP    ),          //                               .hps_io_usb1_inst_STP
        .hps_0_hps_io_hps_io_usb1_inst_DIR     ( HPS_USB_DIR    ),          //                               .hps_io_usb1_inst_DIR
        .hps_0_hps_io_hps_io_usb1_inst_NXT     ( HPS_USB_NXT    ),          //                               .hps_io_usb1_inst_NXT
		  
		  //HPS SPI0->LCDM 	
        .hps_0_hps_io_hps_io_spim0_inst_CLK    ( HPS_LCM_SPIM_CLK),    //                               .hps_io_spim0_inst_CLK
        .hps_0_hps_io_hps_io_spim0_inst_MOSI   ( HPS_LCM_SPIM_MOSI),   //                               .hps_io_spim0_inst_MOSI
        .hps_0_hps_io_hps_io_spim0_inst_MISO   ( HPS_LCM_SPIM_MISO),   //                               .hps_io_spim0_inst_MISO
        .hps_0_hps_io_hps_io_spim0_inst_SS0    ( HPS_LCM_SPIM_SS),    //                               .hps_io_spim0_inst_SS0
       //HPS SPI1 		  
		  .hps_0_hps_io_hps_io_spim1_inst_CLK    ( HPS_SPIM_CLK  ),           //                               .hps_io_spim1_inst_CLK
        .hps_0_hps_io_hps_io_spim1_inst_MOSI   ( HPS_SPIM_MOSI ),           //                               .hps_io_spim1_inst_MOSI
        .hps_0_hps_io_hps_io_spim1_inst_MISO   ( HPS_SPIM_MISO ),           //                               .hps_io_spim1_inst_MISO
        .hps_0_hps_io_hps_io_spim1_inst_SS0    ( HPS_SPIM_SS ),             //                               .hps_io_spim1_inst_SS0
      //HPS UART		
		  .hps_0_hps_io_hps_io_uart0_inst_RX     ( HPS_UART_RX    ),          //                               .hps_io_uart0_inst_RX
        .hps_0_hps_io_hps_io_uart0_inst_TX     ( HPS_UART_TX    ),          //                               .hps_io_uart0_inst_TX
		//HPS I2C1
		  .hps_0_hps_io_hps_io_i2c0_inst_SDA     ( HPS_I2C1_SDAT    ),        //                               .hps_io_i2c0_inst_SDA
        .hps_0_hps_io_hps_io_i2c0_inst_SCL     ( HPS_I2C1_SCLK    ),        //                               .hps_io_i2c0_inst_SCL
		//HPS I2C2
		  .hps_0_hps_io_hps_io_i2c1_inst_SDA     ( HPS_I2C2_SDAT    ),        //                               .hps_io_i2c1_inst_SDA
        .hps_0_hps_io_hps_io_i2c1_inst_SCL     ( HPS_I2C2_SCLK    ),        //                               .hps_io_i2c1_inst_SCL
      //HPS GPIO  
		  .hps_0_hps_io_hps_io_gpio_inst_GPIO09  ( HPS_CONV_USB_N),           //                               .hps_io_gpio_inst_GPIO09
        .hps_0_hps_io_hps_io_gpio_inst_GPIO35  ( HPS_ENET_INT_N),           //                               .hps_io_gpio_inst_GPIO35
        .hps_0_hps_io_hps_io_gpio_inst_GPIO37  ( HPS_LCM_BK ),  //                               .hps_io_gpio_inst_GPIO37
		  .hps_0_hps_io_hps_io_gpio_inst_GPIO40  ( HPS_LTC_GPIO ),              //                               .hps_io_gpio_inst_GPIO40
        .hps_0_hps_io_hps_io_gpio_inst_GPIO41  ( HPS_LCM_D_C ),              //                               .hps_io_gpio_inst_GPIO41
        .hps_0_hps_io_hps_io_gpio_inst_GPIO44  ( HPS_LCM_RST_N  ),  //                               .hps_io_gpio_inst_GPIO44
		  .hps_0_hps_io_hps_io_gpio_inst_GPIO48  ( HPS_I2C_CONTROL),          //                               .hps_io_gpio_inst_GPIO48
        .hps_0_hps_io_hps_io_gpio_inst_GPIO53  ( HPS_LED),                  //                               .hps_io_gpio_inst_GPIO53
        .hps_0_hps_io_hps_io_gpio_inst_GPIO54  ( HPS_KEY),                  //                               .hps_io_gpio_inst_GPIO54
    	  .hps_0_hps_io_hps_io_gpio_inst_GPIO61  ( HPS_GSENSOR_INT),  //                               .hps_io_gpio_inst_GPIO61

			
		  .led_pio_external_connection_export    ( fpga_led_internal ),               //                               led_pio_external_connection.export                     
        .dipsw_pio_external_connection_export  ( SW ),                 //                               dipsw_pio_external_connection.export
        .button_pio_external_connection_export ( fpga_debounced_buttons ),              //                               button_pio_external_connection.export 
		  .hps_0_h2f_reset_reset_n               ( hps_fpga_reset_n ),                //                hps_0_h2f_reset.reset_n
		  .hps_0_f2h_cold_reset_req_reset_n      (~hps_cold_reset ),      //       hps_0_f2h_cold_reset_req.reset_n
		  .hps_0_f2h_debug_reset_req_reset_n     (~hps_debug_reset ),     //      hps_0_f2h_debug_reset_req.reset_n
		  .hps_0_f2h_stm_hw_events_stm_hwevents  (stm_hw_events ),  //        hps_0_f2h_stm_hw_events.stm_hwevents
		  .hps_0_f2h_warm_reset_req_reset_n      (~hps_warm_reset ),      //       hps_0_f2h_warm_reset_req.reset_n

		  // ----CSR bridge (exported Avalon-MM master, byte addresses) ----
		  .csr_bridge_m0_address       ( csr_address ),
		  .csr_bridge_m0_read          ( csr_read ),
		  .csr_bridge_m0_write         ( csr_write ),
		  .csr_bridge_m0_writedata     ( csr_writedata ),
		  .csr_bridge_m0_byteenable    ( csr_byteenable ),
		  .csr_bridge_m0_readdata      ( csr_readdata ),
		  .csr_bridge_m0_readdatavalid ( csr_readdatavalid ),
		  .csr_bridge_m0_waitrequest   ( csr_waitrequest ),

		  // ---- state RAMs, port s2 (used by the sweeper through bankPorts) ----
		  .bank_a_re_s2_address    ( a_addr ),
		  .bank_a_re_s2_chipselect ( 1'b1 ),
		  .bank_a_re_s2_clken      ( 1'b1 ),
		  .bank_a_re_s2_write      ( a_we ),
		  .bank_a_re_s2_readdata   ( a_rdata_re ),
		  .bank_a_re_s2_writedata  ( a_wdata_re ),
		  .bank_a_re_s2_byteenable ( 4'b1111 ),
		  .bank_a_im_s2_address    ( a_addr ),
		  .bank_a_im_s2_chipselect ( 1'b1 ),
		  .bank_a_im_s2_clken      ( 1'b1 ),
		  .bank_a_im_s2_write      ( a_we ),
		  .bank_a_im_s2_readdata   ( a_rdata_im ),
		  .bank_a_im_s2_writedata  ( a_wdata_im ),
		  .bank_a_im_s2_byteenable ( 4'b1111 ),
		  .bank_b_re_s2_address    ( b_addr ),
		  .bank_b_re_s2_chipselect ( 1'b1 ),
		  .bank_b_re_s2_clken      ( 1'b1 ),
		  .bank_b_re_s2_write      ( b_we ),
		  .bank_b_re_s2_readdata   ( b_rdata_re ),
		  .bank_b_re_s2_writedata  ( b_wdata_re ),
		  .bank_b_re_s2_byteenable ( 4'b1111 ),
		  .bank_b_im_s2_address    ( b_addr ),
		  .bank_b_im_s2_chipselect ( 1'b1 ),
		  .bank_b_im_s2_clken      ( 1'b1 ),
		  .bank_b_im_s2_write      ( b_we ),
		  .bank_b_im_s2_readdata   ( b_rdata_im ),
		  .bank_b_im_s2_writedata  ( b_wdata_im ),
		  .bank_b_im_s2_byteenable ( 4'b1111 ),

		  // ---- Step 5: instruction memory, port s2 (read by the sequencer) ----
		  .instr_lo_s2_address    ( instr_addr ),
		  .instr_lo_s2_chipselect ( 1'b1 ),
		  .instr_lo_s2_clken      ( 1'b1 ),
		  .instr_lo_s2_write      ( 1'b0 ),
		  .instr_lo_s2_readdata   ( instr_lo_rd ),
		  .instr_lo_s2_writedata  ( 32'd0 ),
		  .instr_lo_s2_byteenable ( 4'b1111 ),
		  .instr_hi_s2_address    ( instr_addr ),
		  .instr_hi_s2_chipselect ( 1'b1 ),
		  .instr_hi_s2_clken      ( 1'b1 ),
		  .instr_hi_s2_write      ( 1'b0 ),
		  .instr_hi_s2_readdata   ( instr_hi_rd ),
		  .instr_hi_s2_writedata  ( 32'd0 ),
		  .instr_hi_s2_byteenable ( 4'b1111 )
    );

//===================CSR + sequencer + sweeper + gate engine===================
  csr #(.N_MAX(11), .DATA_WIDTH(18)) csr_inst (
    .clk(fpga_clk_50), .rst_n(hps_fpga_reset_n),
    .address(csr_address), .read(csr_read), .write(csr_write),
    .writedata(csr_writedata), .byteenable(csr_byteenable),
    .readdata(csr_readdata), .readdatavalid(csr_readdatavalid), .waitrequest(csr_waitrequest),
    .start(cs_start), .soft_reset(cs_soft_reset),
    .n_qubits(cs_n), .prog_len(cs_prog_len),
    .mat_sel(mat_sel), .mat_flat(sw_mat),
    .busy(seq_busy), .done(seq_done), .err(seq_err), .err_code(seq_err_code), .err_pc(seq_err_pc),
    .gate_pulse(gate_pulse), .sat_pulse(sw_sat_pulse),
    .src_bank(sw_src_bank), .status_done(csr_status_done)
  );

  sequencer #(.N_MAX(11), .DATA_WIDTH(18)) sequencer_inst (
    .clk(fpga_clk_50), .rst_n(hps_fpga_reset_n),
    .start(cs_start), .n_qubits(cs_n), .prog_len(cs_prog_len),
    .instr_addr(instr_addr), .instr_lo(instr_lo_rd), .instr_hi(instr_hi_rd),
    .mat_sel(mat_sel),
    .sw_start(sw_start), .sw_n(sw_n), .sw_target(sw_target), .sw_mask(sw_mask), .sw_val(sw_val),
    .sw_done(sw_done), .sw_err(sw_err), .sw_err_code(sw_err_code),
    .init_en(init_en), .init_addr(init_addr), .init_re(init_re), .init_im(init_im),
    .busy(seq_busy), .done(seq_done), .err(seq_err), .err_code(seq_err_code), .err_pc(seq_err_pc),
    .gate_pulse(gate_pulse)
  );

  sweeper #(.N_MAX(11), .DATA_WIDTH(18), .TAG_WIDTH(16), .RAM_LAT(1)) sweeper_inst (
    .clk(fpga_clk_50), .rst_n(hps_fpga_reset_n),
    .start(sw_start), .soft_reset(cs_soft_reset),
    .n(sw_n), .target(sw_target), .ctrl_mask(sw_mask), .ctrl_val(sw_val), .mat_flat(sw_mat),
    .busy(sw_busy), .done(sw_done), .err(sw_err), .err_code(sw_err_code),
    .src_bank(sw_src_bank), .sat_pulse(sw_sat_pulse),
    .src_rd_addr(src_rd_addr), .src_rd_re(src_rd_re), .src_rd_im(src_rd_im),
    .dst_wr_en(dst_wr_en), .dst_wr_addr(dst_wr_addr), .dst_wr_re(dst_wr_re), .dst_wr_im(dst_wr_im),
    .ge_in_valid(ge_in_valid),
    .ge_a0_real(ge_a0_re), .ge_a0_imag(ge_a0_im), .ge_a1_real(ge_a1_re), .ge_a1_imag(ge_a1_im),
    .ge_u00_real(ge_u00_re), .ge_u00_imag(ge_u00_im), .ge_u01_real(ge_u01_re), .ge_u01_imag(ge_u01_im),
    .ge_u10_real(ge_u10_re), .ge_u10_imag(ge_u10_im), .ge_u11_real(ge_u11_re), .ge_u11_imag(ge_u11_im),
    .ge_tag_in(ge_tag_in), .ge_bypass_in(ge_bypass_in),
    .ge_out_valid(ge_out_valid),
    .ge_o0_real(ge_o0_re), .ge_o0_imag(ge_o0_im), .ge_o1_real(ge_o1_re), .ge_o1_imag(ge_o1_im),
    .ge_tag_out(ge_tag_out), .ge_sat(ge_sat)
  );

  // ping-pong routing between the sweeper and the four RAMs (port s2)
  bank_ports #(.N_MAX(11), .DATA_WIDTH(18)) bank_ports_inst (
    .src_bank(sw_src_bank),
    .src_rd_addr(src_rd_addr), .dst_wr_en(dst_wr_en), .dst_wr_addr(dst_wr_addr),
    .dst_wr_re(dst_wr_re), .dst_wr_im(dst_wr_im), .src_rd_re(src_rd_re), .src_rd_im(src_rd_im),
    .init_en(init_en), .init_addr(init_addr), .init_re(init_re), .init_im(init_im),
    .a_addr(a_addr), .a_we(a_we), .a_wdata_re(a_wdata_re), .a_wdata_im(a_wdata_im),
    .a_rdata_re(a_rdata_re), .a_rdata_im(a_rdata_im),
    .b_addr(b_addr), .b_we(b_we), .b_wdata_re(b_wdata_re), .b_wdata_im(b_wdata_im),
    .b_rdata_re(b_rdata_re), .b_rdata_im(b_rdata_im)
  );

  gateEngine #(
    .DATA_WIDTH(18),
    .FRAC_BITS(16),
    .TAG_WIDTH(16)
  ) gate_engine_inst (
    .clk(fpga_clk_50),
    .rst_n(hps_fpga_reset_n),
    .in_valid(ge_in_valid),
    .a0_real(ge_a0_re), .a0_imag(ge_a0_im), .a1_real(ge_a1_re), .a1_imag(ge_a1_im),
    .u00_real(ge_u00_re), .u00_imag(ge_u00_im), .u01_real(ge_u01_re), .u01_imag(ge_u01_im),
    .u10_real(ge_u10_re), .u10_imag(ge_u10_im), .u11_real(ge_u11_re), .u11_imag(ge_u11_im),
    .tag_in(ge_tag_in), .bypass_in(ge_bypass_in),
    .out_valid(ge_out_valid),
    .o0_real(ge_o0_re), .o0_imag(ge_o0_im), .o1_real(ge_o1_re), .o1_imag(ge_o1_im),
    .tag_out(ge_tag_out), .sat(ge_sat)
  );

	 // Debounce logic to clean out glitches within 1ms
debounce debounce_inst (
  .clk                                  (fpga_clk_50),
  .reset_n                              (hps_fpga_reset_n),  
  .data_in                              (KEY),
  .data_out                             (fpga_debounced_buttons)
);
  defparam debounce_inst.WIDTH = 4;
  defparam debounce_inst.POLARITY = "LOW";
  defparam debounce_inst.TIMEOUT = 50000;               // at 50Mhz this is a debounce time of 1ms
  defparam debounce_inst.TIMEOUT_WIDTH = 16;            // ceil(log2(TIMEOUT))
  
// Source/Probe megawizard instance
hps_reset hps_reset_inst (
  .source_clk (fpga_clk_50),
  .source     (hps_reset_req)
);

altera_edge_detector pulse_cold_reset (
  .clk       (fpga_clk_50),
  .rst_n     (hps_fpga_reset_n),
  .signal_in (hps_reset_req[0]),
  .pulse_out (hps_cold_reset)
);
  defparam pulse_cold_reset.PULSE_EXT = 6;
  defparam pulse_cold_reset.EDGE_TYPE = 1;
  defparam pulse_cold_reset.IGNORE_RST_WHILE_BUSY = 1;

altera_edge_detector pulse_warm_reset (
  .clk       (fpga_clk_50),
  .rst_n     (hps_fpga_reset_n),
  .signal_in (hps_reset_req[1]),
  .pulse_out (hps_warm_reset)
);
  defparam pulse_warm_reset.PULSE_EXT = 2;
  defparam pulse_warm_reset.EDGE_TYPE = 1;
  defparam pulse_warm_reset.IGNORE_RST_WHILE_BUSY = 1;
  
altera_edge_detector pulse_debug_reset (
  .clk       (fpga_clk_50),
  .rst_n     (hps_fpga_reset_n),
  .signal_in (hps_reset_req[2]),
  .pulse_out (hps_debug_reset)
);
  defparam pulse_debug_reset.PULSE_EXT = 32;
  defparam pulse_debug_reset.EDGE_TYPE = 1;
  defparam pulse_debug_reset.IGNORE_RST_WHILE_BUSY = 1;
  
reg [25:0] counter; 
reg  led_level;
always @(posedge fpga_clk_50 or negedge hps_fpga_reset_n)
begin
if(~hps_fpga_reset_n)
begin
                counter<=0;
                led_level<=0;
end

else if(counter==24999999)
        begin
                counter<=0;
                led_level<=~led_level;
        end
else
                counter<=counter+1'b1;
end

// assign LEDR[0]=led_level;
assign LEDR[0] = led_level ^ csr_status_done;
endmodule