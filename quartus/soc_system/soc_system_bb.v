
module soc_system (
	bank_a_im_s2_address,
	bank_a_im_s2_chipselect,
	bank_a_im_s2_clken,
	bank_a_im_s2_write,
	bank_a_im_s2_readdata,
	bank_a_im_s2_writedata,
	bank_a_im_s2_byteenable,
	bank_a_re_s2_address,
	bank_a_re_s2_chipselect,
	bank_a_re_s2_clken,
	bank_a_re_s2_write,
	bank_a_re_s2_readdata,
	bank_a_re_s2_writedata,
	bank_a_re_s2_byteenable,
	bank_b_im_s2_address,
	bank_b_im_s2_chipselect,
	bank_b_im_s2_clken,
	bank_b_im_s2_write,
	bank_b_im_s2_readdata,
	bank_b_im_s2_writedata,
	bank_b_im_s2_byteenable,
	bank_b_re_s2_address,
	bank_b_re_s2_chipselect,
	bank_b_re_s2_clken,
	bank_b_re_s2_write,
	bank_b_re_s2_readdata,
	bank_b_re_s2_writedata,
	bank_b_re_s2_byteenable,
	button_pio_external_connection_export,
	clk_clk,
	csr_bridge_m0_waitrequest,
	csr_bridge_m0_readdata,
	csr_bridge_m0_readdatavalid,
	csr_bridge_m0_burstcount,
	csr_bridge_m0_writedata,
	csr_bridge_m0_address,
	csr_bridge_m0_write,
	csr_bridge_m0_read,
	csr_bridge_m0_byteenable,
	csr_bridge_m0_debugaccess,
	dipsw_pio_external_connection_export,
	hps_0_f2h_cold_reset_req_reset_n,
	hps_0_f2h_debug_reset_req_reset_n,
	hps_0_f2h_stm_hw_events_stm_hwevents,
	hps_0_f2h_warm_reset_req_reset_n,
	hps_0_h2f_reset_reset_n,
	hps_0_hps_io_hps_io_emac1_inst_TX_CLK,
	hps_0_hps_io_hps_io_emac1_inst_TXD0,
	hps_0_hps_io_hps_io_emac1_inst_TXD1,
	hps_0_hps_io_hps_io_emac1_inst_TXD2,
	hps_0_hps_io_hps_io_emac1_inst_TXD3,
	hps_0_hps_io_hps_io_emac1_inst_RXD0,
	hps_0_hps_io_hps_io_emac1_inst_MDIO,
	hps_0_hps_io_hps_io_emac1_inst_MDC,
	hps_0_hps_io_hps_io_emac1_inst_RX_CTL,
	hps_0_hps_io_hps_io_emac1_inst_TX_CTL,
	hps_0_hps_io_hps_io_emac1_inst_RX_CLK,
	hps_0_hps_io_hps_io_emac1_inst_RXD1,
	hps_0_hps_io_hps_io_emac1_inst_RXD2,
	hps_0_hps_io_hps_io_emac1_inst_RXD3,
	hps_0_hps_io_hps_io_qspi_inst_IO0,
	hps_0_hps_io_hps_io_qspi_inst_IO1,
	hps_0_hps_io_hps_io_qspi_inst_IO2,
	hps_0_hps_io_hps_io_qspi_inst_IO3,
	hps_0_hps_io_hps_io_qspi_inst_SS0,
	hps_0_hps_io_hps_io_qspi_inst_CLK,
	hps_0_hps_io_hps_io_sdio_inst_CMD,
	hps_0_hps_io_hps_io_sdio_inst_D0,
	hps_0_hps_io_hps_io_sdio_inst_D1,
	hps_0_hps_io_hps_io_sdio_inst_CLK,
	hps_0_hps_io_hps_io_sdio_inst_D2,
	hps_0_hps_io_hps_io_sdio_inst_D3,
	hps_0_hps_io_hps_io_usb1_inst_D0,
	hps_0_hps_io_hps_io_usb1_inst_D1,
	hps_0_hps_io_hps_io_usb1_inst_D2,
	hps_0_hps_io_hps_io_usb1_inst_D3,
	hps_0_hps_io_hps_io_usb1_inst_D4,
	hps_0_hps_io_hps_io_usb1_inst_D5,
	hps_0_hps_io_hps_io_usb1_inst_D6,
	hps_0_hps_io_hps_io_usb1_inst_D7,
	hps_0_hps_io_hps_io_usb1_inst_CLK,
	hps_0_hps_io_hps_io_usb1_inst_STP,
	hps_0_hps_io_hps_io_usb1_inst_DIR,
	hps_0_hps_io_hps_io_usb1_inst_NXT,
	hps_0_hps_io_hps_io_spim0_inst_CLK,
	hps_0_hps_io_hps_io_spim0_inst_MOSI,
	hps_0_hps_io_hps_io_spim0_inst_MISO,
	hps_0_hps_io_hps_io_spim0_inst_SS0,
	hps_0_hps_io_hps_io_spim1_inst_CLK,
	hps_0_hps_io_hps_io_spim1_inst_MOSI,
	hps_0_hps_io_hps_io_spim1_inst_MISO,
	hps_0_hps_io_hps_io_spim1_inst_SS0,
	hps_0_hps_io_hps_io_uart0_inst_RX,
	hps_0_hps_io_hps_io_uart0_inst_TX,
	hps_0_hps_io_hps_io_i2c0_inst_SDA,
	hps_0_hps_io_hps_io_i2c0_inst_SCL,
	hps_0_hps_io_hps_io_i2c1_inst_SDA,
	hps_0_hps_io_hps_io_i2c1_inst_SCL,
	hps_0_hps_io_hps_io_gpio_inst_GPIO09,
	hps_0_hps_io_hps_io_gpio_inst_GPIO35,
	hps_0_hps_io_hps_io_gpio_inst_GPIO37,
	hps_0_hps_io_hps_io_gpio_inst_GPIO40,
	hps_0_hps_io_hps_io_gpio_inst_GPIO41,
	hps_0_hps_io_hps_io_gpio_inst_GPIO44,
	hps_0_hps_io_hps_io_gpio_inst_GPIO48,
	hps_0_hps_io_hps_io_gpio_inst_GPIO53,
	hps_0_hps_io_hps_io_gpio_inst_GPIO54,
	hps_0_hps_io_hps_io_gpio_inst_GPIO61,
	led_pio_external_connection_export,
	memory_mem_a,
	memory_mem_ba,
	memory_mem_ck,
	memory_mem_ck_n,
	memory_mem_cke,
	memory_mem_cs_n,
	memory_mem_ras_n,
	memory_mem_cas_n,
	memory_mem_we_n,
	memory_mem_reset_n,
	memory_mem_dq,
	memory_mem_dqs,
	memory_mem_dqs_n,
	memory_mem_odt,
	memory_mem_dm,
	memory_oct_rzqin,
	reset_reset_n,
	instr_lo_s2_address,
	instr_lo_s2_chipselect,
	instr_lo_s2_clken,
	instr_lo_s2_write,
	instr_lo_s2_readdata,
	instr_lo_s2_writedata,
	instr_lo_s2_byteenable,
	instr_hi_s2_address,
	instr_hi_s2_chipselect,
	instr_hi_s2_clken,
	instr_hi_s2_write,
	instr_hi_s2_readdata,
	instr_hi_s2_writedata,
	instr_hi_s2_byteenable);	

	input	[10:0]	bank_a_im_s2_address;
	input		bank_a_im_s2_chipselect;
	input		bank_a_im_s2_clken;
	input		bank_a_im_s2_write;
	output	[31:0]	bank_a_im_s2_readdata;
	input	[31:0]	bank_a_im_s2_writedata;
	input	[3:0]	bank_a_im_s2_byteenable;
	input	[10:0]	bank_a_re_s2_address;
	input		bank_a_re_s2_chipselect;
	input		bank_a_re_s2_clken;
	input		bank_a_re_s2_write;
	output	[31:0]	bank_a_re_s2_readdata;
	input	[31:0]	bank_a_re_s2_writedata;
	input	[3:0]	bank_a_re_s2_byteenable;
	input	[10:0]	bank_b_im_s2_address;
	input		bank_b_im_s2_chipselect;
	input		bank_b_im_s2_clken;
	input		bank_b_im_s2_write;
	output	[31:0]	bank_b_im_s2_readdata;
	input	[31:0]	bank_b_im_s2_writedata;
	input	[3:0]	bank_b_im_s2_byteenable;
	input	[10:0]	bank_b_re_s2_address;
	input		bank_b_re_s2_chipselect;
	input		bank_b_re_s2_clken;
	input		bank_b_re_s2_write;
	output	[31:0]	bank_b_re_s2_readdata;
	input	[31:0]	bank_b_re_s2_writedata;
	input	[3:0]	bank_b_re_s2_byteenable;
	input	[3:0]	button_pio_external_connection_export;
	input		clk_clk;
	input		csr_bridge_m0_waitrequest;
	input	[31:0]	csr_bridge_m0_readdata;
	input		csr_bridge_m0_readdatavalid;
	output	[0:0]	csr_bridge_m0_burstcount;
	output	[31:0]	csr_bridge_m0_writedata;
	output	[11:0]	csr_bridge_m0_address;
	output		csr_bridge_m0_write;
	output		csr_bridge_m0_read;
	output	[3:0]	csr_bridge_m0_byteenable;
	output		csr_bridge_m0_debugaccess;
	input	[9:0]	dipsw_pio_external_connection_export;
	input		hps_0_f2h_cold_reset_req_reset_n;
	input		hps_0_f2h_debug_reset_req_reset_n;
	input	[27:0]	hps_0_f2h_stm_hw_events_stm_hwevents;
	input		hps_0_f2h_warm_reset_req_reset_n;
	output		hps_0_h2f_reset_reset_n;
	output		hps_0_hps_io_hps_io_emac1_inst_TX_CLK;
	output		hps_0_hps_io_hps_io_emac1_inst_TXD0;
	output		hps_0_hps_io_hps_io_emac1_inst_TXD1;
	output		hps_0_hps_io_hps_io_emac1_inst_TXD2;
	output		hps_0_hps_io_hps_io_emac1_inst_TXD3;
	input		hps_0_hps_io_hps_io_emac1_inst_RXD0;
	inout		hps_0_hps_io_hps_io_emac1_inst_MDIO;
	output		hps_0_hps_io_hps_io_emac1_inst_MDC;
	input		hps_0_hps_io_hps_io_emac1_inst_RX_CTL;
	output		hps_0_hps_io_hps_io_emac1_inst_TX_CTL;
	input		hps_0_hps_io_hps_io_emac1_inst_RX_CLK;
	input		hps_0_hps_io_hps_io_emac1_inst_RXD1;
	input		hps_0_hps_io_hps_io_emac1_inst_RXD2;
	input		hps_0_hps_io_hps_io_emac1_inst_RXD3;
	inout		hps_0_hps_io_hps_io_qspi_inst_IO0;
	inout		hps_0_hps_io_hps_io_qspi_inst_IO1;
	inout		hps_0_hps_io_hps_io_qspi_inst_IO2;
	inout		hps_0_hps_io_hps_io_qspi_inst_IO3;
	output		hps_0_hps_io_hps_io_qspi_inst_SS0;
	output		hps_0_hps_io_hps_io_qspi_inst_CLK;
	inout		hps_0_hps_io_hps_io_sdio_inst_CMD;
	inout		hps_0_hps_io_hps_io_sdio_inst_D0;
	inout		hps_0_hps_io_hps_io_sdio_inst_D1;
	output		hps_0_hps_io_hps_io_sdio_inst_CLK;
	inout		hps_0_hps_io_hps_io_sdio_inst_D2;
	inout		hps_0_hps_io_hps_io_sdio_inst_D3;
	inout		hps_0_hps_io_hps_io_usb1_inst_D0;
	inout		hps_0_hps_io_hps_io_usb1_inst_D1;
	inout		hps_0_hps_io_hps_io_usb1_inst_D2;
	inout		hps_0_hps_io_hps_io_usb1_inst_D3;
	inout		hps_0_hps_io_hps_io_usb1_inst_D4;
	inout		hps_0_hps_io_hps_io_usb1_inst_D5;
	inout		hps_0_hps_io_hps_io_usb1_inst_D6;
	inout		hps_0_hps_io_hps_io_usb1_inst_D7;
	input		hps_0_hps_io_hps_io_usb1_inst_CLK;
	output		hps_0_hps_io_hps_io_usb1_inst_STP;
	input		hps_0_hps_io_hps_io_usb1_inst_DIR;
	input		hps_0_hps_io_hps_io_usb1_inst_NXT;
	output		hps_0_hps_io_hps_io_spim0_inst_CLK;
	output		hps_0_hps_io_hps_io_spim0_inst_MOSI;
	input		hps_0_hps_io_hps_io_spim0_inst_MISO;
	output		hps_0_hps_io_hps_io_spim0_inst_SS0;
	output		hps_0_hps_io_hps_io_spim1_inst_CLK;
	output		hps_0_hps_io_hps_io_spim1_inst_MOSI;
	input		hps_0_hps_io_hps_io_spim1_inst_MISO;
	output		hps_0_hps_io_hps_io_spim1_inst_SS0;
	input		hps_0_hps_io_hps_io_uart0_inst_RX;
	output		hps_0_hps_io_hps_io_uart0_inst_TX;
	inout		hps_0_hps_io_hps_io_i2c0_inst_SDA;
	inout		hps_0_hps_io_hps_io_i2c0_inst_SCL;
	inout		hps_0_hps_io_hps_io_i2c1_inst_SDA;
	inout		hps_0_hps_io_hps_io_i2c1_inst_SCL;
	inout		hps_0_hps_io_hps_io_gpio_inst_GPIO09;
	inout		hps_0_hps_io_hps_io_gpio_inst_GPIO35;
	inout		hps_0_hps_io_hps_io_gpio_inst_GPIO37;
	inout		hps_0_hps_io_hps_io_gpio_inst_GPIO40;
	inout		hps_0_hps_io_hps_io_gpio_inst_GPIO41;
	inout		hps_0_hps_io_hps_io_gpio_inst_GPIO44;
	inout		hps_0_hps_io_hps_io_gpio_inst_GPIO48;
	inout		hps_0_hps_io_hps_io_gpio_inst_GPIO53;
	inout		hps_0_hps_io_hps_io_gpio_inst_GPIO54;
	inout		hps_0_hps_io_hps_io_gpio_inst_GPIO61;
	output	[9:0]	led_pio_external_connection_export;
	output	[14:0]	memory_mem_a;
	output	[2:0]	memory_mem_ba;
	output		memory_mem_ck;
	output		memory_mem_ck_n;
	output		memory_mem_cke;
	output		memory_mem_cs_n;
	output		memory_mem_ras_n;
	output		memory_mem_cas_n;
	output		memory_mem_we_n;
	output		memory_mem_reset_n;
	inout	[31:0]	memory_mem_dq;
	inout	[3:0]	memory_mem_dqs;
	inout	[3:0]	memory_mem_dqs_n;
	output		memory_mem_odt;
	output	[3:0]	memory_mem_dm;
	input		memory_oct_rzqin;
	input		reset_reset_n;
	input	[9:0]	instr_lo_s2_address;
	input		instr_lo_s2_chipselect;
	input		instr_lo_s2_clken;
	input		instr_lo_s2_write;
	output	[31:0]	instr_lo_s2_readdata;
	input	[31:0]	instr_lo_s2_writedata;
	input	[3:0]	instr_lo_s2_byteenable;
	input	[9:0]	instr_hi_s2_address;
	input		instr_hi_s2_chipselect;
	input		instr_hi_s2_clken;
	input		instr_hi_s2_write;
	output	[31:0]	instr_hi_s2_readdata;
	input	[31:0]	instr_hi_s2_writedata;
	input	[3:0]	instr_hi_s2_byteenable;
endmodule
