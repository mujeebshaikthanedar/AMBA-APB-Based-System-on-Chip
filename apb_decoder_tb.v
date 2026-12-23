`timescale 1ns/1ps

module apb_decoder_tb;

    reg [31:0] PADDR;
    reg PSEL;

    reg [31:0] PRDATA_GPIO;
    reg [31:0] PRDATA_TIMER;
    reg [31:0] PRDATA_UART;
    reg [31:0] PRDATA_SPI;

    reg PREADY_GPIO, PREADY_TIMER;
    reg PREADY_UART, PREADY_SPI;

    reg PSLVERR_GPIO, PSLVERR_TIMER;
    reg PSLVERR_UART, PSLVERR_SPI;

    wire PSEL_GPIO, PSEL_TIMER;
    wire PSEL_UART, PSEL_SPI;

    wire [31:0] PRDATA;
    wire PREADY, PSLVERR;

    integer passed = 0;
    integer failed = 0;

    apb_decoder dut (
        .PADDR(PADDR),
        .PSEL(PSEL),

        .PSEL_GPIO(PSEL_GPIO),
        .PSEL_TIMER(PSEL_TIMER),
        .PSEL_UART(PSEL_UART),
        .PSEL_SPI(PSEL_SPI),

        .PRDATA_GPIO(PRDATA_GPIO),
        .PRDATA_TIMER(PRDATA_TIMER),
        .PRDATA_UART(PRDATA_UART),
        .PRDATA_SPI(PRDATA_SPI),

        .PREADY_GPIO(PREADY_GPIO),
        .PREADY_TIMER(PREADY_TIMER),
        .PREADY_UART(PREADY_UART),
        .PREADY_SPI(PREADY_SPI),

        .PSLVERR_GPIO(PSLVERR_GPIO),
        .PSLVERR_TIMER(PSLVERR_TIMER),
        .PSLVERR_UART(PSLVERR_UART),
        .PSLVERR_SPI(PSLVERR_SPI),

        .PRDATA(PRDATA),
        .PREADY(PREADY),
        .PSLVERR(PSLVERR)
    );

    task check;
        input condition;
        input [255:0] message;
        begin
            if (condition) begin
                $display("PASS: %0s", message);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: %0s", message);
                failed = failed + 1;
            end
        end
    endtask

    initial begin

        $dumpfile("apb_decoder.vcd");
        $dumpvars(0, apb_decoder_tb);

        PSEL = 1;

        PRDATA_GPIO  = 32'h11111111;
        PRDATA_TIMER = 32'h22222222;
        PRDATA_UART  = 32'h33333333;
        PRDATA_SPI   = 32'h44444444;

        PREADY_GPIO  = 1;
        PREADY_TIMER = 1;
        PREADY_UART  = 1;
        PREADY_SPI   = 1;

        PSLVERR_GPIO  = 0;
        PSLVERR_TIMER = 0;
        PSLVERR_UART  = 0;
        PSLVERR_SPI   = 0;

        $display("==============================");
        $display(" APB ADDRESS DECODER TEST");
        $display("==============================");

        // GPIO
        PADDR = 32'h00000000;
        #1;
        check(PSEL_GPIO && PRDATA == 32'h11111111,
              "GPIO address decoding");

        // TIMER
        PADDR = 32'h00001000;
        #1;
        check(PSEL_TIMER && PRDATA == 32'h22222222,
              "TIMER address decoding");

        // UART
        PADDR = 32'h00002000;
        #1;
        check(PSEL_UART && PRDATA == 32'h33333333,
              "UART address decoding");

        // SPI
        PADDR = 32'h00003000;
        #1;
        check(PSEL_SPI && PRDATA == 32'h44444444,
              "SPI address decoding");

        // Invalid address
        PADDR = 32'h00004000;
        #1;
        check(PSLVERR && PREADY && !PSEL_GPIO &&
              !PSEL_TIMER && !PSEL_UART && !PSEL_SPI,
              "Invalid address detection");

        // No peripheral selected
        PSEL = 0;
        PADDR = 32'h00000000;
        #1;
        check(!PSEL_GPIO && !PSEL_TIMER &&
              !PSEL_UART && !PSEL_SPI,
              "Peripheral deselection");

        $display("==============================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("==============================");

        $finish;

    end

endmodule
