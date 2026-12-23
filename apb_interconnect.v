module apb_interconnect (

    input wire PCLK,
    input wire PRESETn,

    // APB MASTER INTERFACE
    input wire [31:0] M_PADDR,
    input wire M_PSEL,
    input wire M_PENABLE,
    input wire M_PWRITE,
    input wire [31:0] M_PWDATA,

    output wire [31:0] M_PRDATA,
    output wire M_PREADY,
    output wire M_PSLVERR,

    // COMMON SLAVE BUS SIGNALS
    output wire [31:0] S_PADDR,
    output wire S_PENABLE,
    output wire S_PWRITE,
    output wire [31:0] S_PWDATA,

    // PERIPHERAL SELECT SIGNALS
    output wire S_PSEL_GPIO,
    output wire S_PSEL_TIMER,
    output wire S_PSEL_UART,
    output wire S_PSEL_SPI,

    // GPIO RESPONSE
    input wire [31:0] GPIO_PRDATA,
    input wire GPIO_PREADY,
    input wire GPIO_PSLVERR,

    // TIMER RESPONSE
    input wire [31:0] TIMER_PRDATA,
    input wire TIMER_PREADY,
    input wire TIMER_PSLVERR,

    // UART RESPONSE
    input wire [31:0] UART_PRDATA,
    input wire UART_PREADY,
    input wire UART_PSLVERR,

    // SPI RESPONSE
    input wire [31:0] SPI_PRDATA,
    input wire SPI_PREADY,
    input wire SPI_PSLVERR

);

    // Distribute master signals to all peripherals

    assign S_PADDR   = M_PADDR;
    assign S_PENABLE = M_PENABLE;
    assign S_PWRITE  = M_PWRITE;
    assign S_PWDATA  = M_PWDATA;

    // Address decoder

    apb_decoder DECODER (

        .PADDR(M_PADDR),
        .PSEL(M_PSEL),
        .PENABLE(M_PENABLE),

        .PSEL_GPIO(S_PSEL_GPIO),
        .PSEL_TIMER(S_PSEL_TIMER),
        .PSEL_UART(S_PSEL_UART),
        .PSEL_SPI(S_PSEL_SPI),

        .PRDATA_GPIO(GPIO_PRDATA),
        .PRDATA_TIMER(TIMER_PRDATA),
        .PRDATA_UART(UART_PRDATA),
        .PRDATA_SPI(SPI_PRDATA),

        .PREADY_GPIO(GPIO_PREADY),
        .PREADY_TIMER(TIMER_PREADY),
        .PREADY_UART(UART_PREADY),
        .PREADY_SPI(SPI_PREADY),

        .PSLVERR_GPIO(GPIO_PSLVERR),
        .PSLVERR_TIMER(TIMER_PSLVERR),
        .PSLVERR_UART(UART_PSLVERR),
        .PSLVERR_SPI(SPI_PSLVERR),

        .PRDATA(M_PRDATA),
        .PREADY(M_PREADY),
        .PSLVERR(M_PSLVERR)

    );

endmodule
