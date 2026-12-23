module apb_soc (

    input wire PCLK,
    input wire PRESETn,

    // EXTERNAL APB MASTER INTERFACE

    input wire [31:0] PADDR,
    input wire PSEL,
    input wire PENABLE,
    input wire PWRITE,
    input wire [31:0] PWDATA,

    output reg [31:0] PRDATA,
    output reg PREADY,
    output reg PSLVERR,

    // GPIO INTERFACE

    input wire [31:0] GPIO_IN,
    output wire [31:0] GPIO_OUT,
    output wire [31:0] GPIO_OE,

    // UART INTERFACE

    input wire UART_RX,
    output wire UART_TX,

    // SPI INTERFACE

    input wire SPI_MISO,
    output wire SPI_MOSI,
    output wire SPI_SCLK,
    output wire SPI_CS,

    // SYSTEM INTERRUPT

    output wire CPU_IRQ

);

    // ADDRESS DECODING

    wire valid_address;

    wire peripheral_select;
    wire interrupt_select;

    assign valid_address =
        (PADDR[31:16] == 16'h0000) &&
        (PADDR[15:12] <= 4'h4);

    assign peripheral_select =
        PSEL &&
        (PADDR[31:16] == 16'h0000) &&
        (PADDR[15:12] <= 4'h3);

    assign interrupt_select =
        PSEL &&
        (PADDR[31:16] == 16'h0000) &&
        (PADDR[15:12] == 4'h4);

    // APB INTERCONNECT SIGNALS

    wire [31:0] S_PADDR;
    wire S_PENABLE;
    wire S_PWRITE;
    wire [31:0] S_PWDATA;

    wire S_PSEL_GPIO;
    wire S_PSEL_TIMER;
    wire S_PSEL_UART;
    wire S_PSEL_SPI;

    wire [31:0] GPIO_PRDATA;
    wire GPIO_PREADY;
    wire GPIO_PSLVERR;

    wire [31:0] TIMER_PRDATA;
    wire TIMER_PREADY;
    wire TIMER_PSLVERR;

    wire [31:0] UART_PRDATA;
    wire UART_PREADY;
    wire UART_PSLVERR;

    wire [31:0] SPI_PRDATA;
    wire SPI_PREADY;
    wire SPI_PSLVERR;

    wire [31:0] BUS_PRDATA;
    wire BUS_PREADY;
    wire BUS_PSLVERR;

    // APB INTERCONNECT

    apb_interconnect INTERCONNECT (

        .PCLK(PCLK),
        .PRESETn(PRESETn),

        .M_PADDR(PADDR),
        .M_PSEL(peripheral_select),
        .M_PENABLE(PENABLE),
        .M_PWRITE(PWRITE),
        .M_PWDATA(PWDATA),

        .M_PRDATA(BUS_PRDATA),
        .M_PREADY(BUS_PREADY),
        .M_PSLVERR(BUS_PSLVERR),

        .S_PADDR(S_PADDR),
        .S_PENABLE(S_PENABLE),
        .S_PWRITE(S_PWRITE),
        .S_PWDATA(S_PWDATA),

        .S_PSEL_GPIO(S_PSEL_GPIO),
        .S_PSEL_TIMER(S_PSEL_TIMER),
        .S_PSEL_UART(S_PSEL_UART),
        .S_PSEL_SPI(S_PSEL_SPI),

        .GPIO_PRDATA(GPIO_PRDATA),
        .GPIO_PREADY(GPIO_PREADY),
        .GPIO_PSLVERR(GPIO_PSLVERR),

        .TIMER_PRDATA(TIMER_PRDATA),
        .TIMER_PREADY(TIMER_PREADY),
        .TIMER_PSLVERR(TIMER_PSLVERR),

        .UART_PRDATA(UART_PRDATA),
        .UART_PREADY(UART_PREADY),
        .UART_PSLVERR(UART_PSLVERR),

        .SPI_PRDATA(SPI_PRDATA),
        .SPI_PREADY(SPI_PREADY),
        .SPI_PSLVERR(SPI_PSLVERR)

    );

    // GPIO PERIPHERAL

    apb_gpio GPIO (

        .PCLK(PCLK),
        .PRESETn(PRESETn),

        .PADDR(S_PADDR),
        .PSEL(S_PSEL_GPIO),
        .PENABLE(S_PENABLE),
        .PWRITE(S_PWRITE),
        .PWDATA(S_PWDATA),

        .PRDATA(GPIO_PRDATA),
        .PREADY(GPIO_PREADY),
        .PSLVERR(GPIO_PSLVERR),

        .GPIO_IN(GPIO_IN),
        .GPIO_OUT(GPIO_OUT),
        .GPIO_OE(GPIO_OE)

    );

    // TIMER PERIPHERAL

    wire TIMER_IRQ;

    apb_timer TIMER (

        .PCLK(PCLK),
        .PRESETn(PRESETn),

        .PADDR(S_PADDR),
        .PSEL(S_PSEL_TIMER),
        .PENABLE(S_PENABLE),
        .PWRITE(S_PWRITE),
        .PWDATA(S_PWDATA),

        .PRDATA(TIMER_PRDATA),
        .PREADY(TIMER_PREADY),
        .PSLVERR(TIMER_PSLVERR),

        .TIMER_IRQ(TIMER_IRQ)

    );

    // UART PERIPHERAL

    wire UART_IRQ;

    apb_uart UART (

        .PCLK(PCLK),
        .PRESETn(PRESETn),

        .PADDR(S_PADDR),
        .PSEL(S_PSEL_UART),
        .PENABLE(S_PENABLE),
        .PWRITE(S_PWRITE),
        .PWDATA(S_PWDATA),

        .PRDATA(UART_PRDATA),
        .PREADY(UART_PREADY),
        .PSLVERR(UART_PSLVERR),

        .UART_RX(UART_RX),
        .UART_TX(UART_TX),

        .UART_IRQ(UART_IRQ)

    );

    // SPI PERIPHERAL

    wire SPI_IRQ;

    apb_spi SPI (

        .PCLK(PCLK),
        .PRESETn(PRESETn),

        .PADDR(S_PADDR),
        .PSEL(S_PSEL_SPI),
        .PENABLE(S_PENABLE),
        .PWRITE(S_PWRITE),
        .PWDATA(S_PWDATA),

        .PRDATA(SPI_PRDATA),
        .PREADY(SPI_PREADY),
        .PSLVERR(SPI_PSLVERR),

        .SPI_SCLK(SPI_SCLK),
        .SPI_MOSI(SPI_MOSI),
        .SPI_MISO(SPI_MISO),
        .SPI_CS(SPI_CS),

        .SPI_IRQ(SPI_IRQ)

    );

    // INTERRUPT CONTROLLER

    wire [3:0] IRQ_INPUT;

    wire [31:0] IRQ_PRDATA;
    wire IRQ_PREADY;
    wire IRQ_PSLVERR;

    assign IRQ_INPUT = {
        SPI_IRQ,
        UART_IRQ,
        TIMER_IRQ,
        1'b0
    };

    apb_interrupt_controller INTERRUPT_CONTROLLER (

        .PCLK(PCLK),
        .PRESETn(PRESETn),

        .PADDR(PADDR),
        .PSEL(interrupt_select),
        .PENABLE(PENABLE),
        .PWRITE(PWRITE),
        .PWDATA(PWDATA),

        .PRDATA(IRQ_PRDATA),
        .PREADY(IRQ_PREADY),
        .PSLVERR(IRQ_PSLVERR),

        .IRQ_INPUT(IRQ_INPUT),
        .CPU_IRQ(CPU_IRQ)

    );

    // FINAL APB RESPONSE MULTIPLEXER

    always @(*) begin

        PRDATA = 0;
        PREADY = 1;
        PSLVERR = 0;

        if (interrupt_select) begin

            PRDATA = IRQ_PRDATA;
            PREADY = IRQ_PREADY;
            PSLVERR = IRQ_PSLVERR;

        end

        else if (peripheral_select) begin

            PRDATA = BUS_PRDATA;
            PREADY = BUS_PREADY;
            PSLVERR = BUS_PSLVERR;

        end

        else if (PSEL && PENABLE && !valid_address) begin

            PSLVERR = 1;

        end

    end

endmodule
