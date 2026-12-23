`timescale 1ns/1ps

module apb_soc_tb;

    reg PCLK;
    reg PRESETn;

    // APB MASTER

    reg [31:0] PADDR;
    reg PSEL;
    reg PENABLE;
    reg PWRITE;
    reg [31:0] PWDATA;

    wire [31:0] PRDATA;
    wire PREADY;
    wire PSLVERR;

    // GPIO

    reg [31:0] GPIO_IN;
    wire [31:0] GPIO_OUT;
    wire [31:0] GPIO_OE;

    // UART

    wire UART_TX;
    wire UART_RX;

    // SPI

    wire SPI_MOSI;
    wire SPI_MISO;
    wire SPI_SCLK;
    wire SPI_CS;

    // INTERRUPT

    wire CPU_IRQ;

    integer pass_count = 0;
    integer fail_count = 0;

    assign UART_RX = UART_TX;
    assign SPI_MISO = SPI_MOSI;

    // DUT

    apb_soc DUT (

        .PCLK(PCLK),
        .PRESETn(PRESETn),

        .PADDR(PADDR),
        .PSEL(PSEL),
        .PENABLE(PENABLE),
        .PWRITE(PWRITE),
        .PWDATA(PWDATA),

        .PRDATA(PRDATA),
        .PREADY(PREADY),
        .PSLVERR(PSLVERR),

        .GPIO_IN(GPIO_IN),
        .GPIO_OUT(GPIO_OUT),
        .GPIO_OE(GPIO_OE),

        .UART_RX(UART_RX),
        .UART_TX(UART_TX),

        .SPI_MISO(SPI_MISO),
        .SPI_MOSI(SPI_MOSI),
        .SPI_SCLK(SPI_SCLK),
        .SPI_CS(SPI_CS),

        .CPU_IRQ(CPU_IRQ)

    );

    always #5 PCLK = ~PCLK;

    // APB WRITE TASK

    task apb_write;

        input [31:0] address;
        input [31:0] data;

        begin

            @(negedge PCLK);

            PADDR = address;
            PWDATA = data;
            PWRITE = 1;
            PSEL = 1;
            PENABLE = 0;

            @(negedge PCLK);

            PENABLE = 1;

            @(posedge PCLK);
            #1;

            if (PSLVERR)
                $display("APB WRITE ERROR: %h", address);

            @(negedge PCLK);

            PSEL = 0;
            PENABLE = 0;
            PWRITE = 0;

        end

    endtask

    // APB READ TASK

    task apb_read;

        input [31:0] address;
        output [31:0] data;

        begin

            @(negedge PCLK);

            PADDR = address;
            PWRITE = 0;
            PSEL = 1;
            PENABLE = 0;

            @(negedge PCLK);

            PENABLE = 1;

            @(posedge PCLK);
            #1;

            data = PRDATA;

            if (PSLVERR)
                $display("APB READ ERROR: %h", address);

            @(negedge PCLK);

            PSEL = 0;
            PENABLE = 0;

        end

    endtask

    task check;

        input condition;
        input [255:0] message;

        begin

            if (condition) begin

                $display("PASS: %0s", message);
                pass_count = pass_count + 1;

            end

            else begin

                $display("FAIL: %0s", message);
                fail_count = fail_count + 1;

            end

        end

    endtask

    reg [31:0] read_data;

    initial begin

        $dumpfile("simulation/apb_soc.vcd");
        $dumpvars(0, apb_soc_tb);

        PCLK = 0;
        PRESETn = 0;

        PADDR = 0;
        PSEL = 0;
        PENABLE = 0;
        PWRITE = 0;
        PWDATA = 0;

        GPIO_IN = 0;

        #30;

        PRESETn = 1;

        $display("");
        $display("================================");
        $display(" APB SOC SYSTEM VERIFICATION");
        $display("================================");

        // TEST 1: RESET

        check(GPIO_OUT == 0,
              "GPIO reset");

        check(CPU_IRQ == 0,
              "CPU interrupt reset");

        // TEST 2: GPIO OUTPUT DIRECTION

        apb_write(32'h00000004, 32'h000000FF);

        check(GPIO_OE == 32'h000000FF,
              "GPIO direction configured");

        // TEST 3: GPIO OUTPUT

        apb_write(32'h00000000, 32'h000000A5);

        check(GPIO_OUT == 32'h000000A5,
              "GPIO output written");

        // TEST 4: GPIO READBACK

        apb_read(32'h00000000, read_data);

        check(read_data == 32'h000000A5,
              "GPIO data readback");

        // TEST 5: GPIO INPUT

        GPIO_IN = 32'h12345678;

        apb_read(32'h00000008, read_data);

        check(read_data == 32'h12345678,
              "GPIO input read");

        // TEST 6: TIMER LOAD

        apb_write(32'h00001004, 32'd8);

        check(DUT.TIMER.counter == 8,
              "Timer loaded");

        // TEST 7: ENABLE TIMER INTERRUPT

        apb_write(32'h00004000, 32'h00000002);

        check(DUT.INTERRUPT_CONTROLLER.irq_enable == 2,
              "Timer interrupt enabled");

        // TEST 8: START TIMER

        apb_write(32'h00001000, 32'h00000001);

        check(DUT.TIMER.enable == 1,
              "Timer started");

        // TEST 9: TIMER INTERRUPT

        wait(CPU_IRQ == 1);

        check(CPU_IRQ == 1,
              "Timer interrupt reached CPU");

        // TEST 10: CLEAR TIMER INTERRUPT

        apb_write(32'h00004008, 32'h00000002);

        check(CPU_IRQ == 0,
              "Timer interrupt cleared");

        // TEST 11: SPI ENABLE

        apb_write(32'h00003000, 32'h00000001);

        check(DUT.SPI.spi_enable == 1,
              "SPI enabled");

        // TEST 12: SPI CLOCK DIVIDER

        apb_write(32'h00003004, 32'd2);

        check(DUT.SPI.clock_divider == 2,
              "SPI clock configured");

        // TEST 13: SPI TRANSMISSION

        apb_write(32'h00003008, 32'h000000A5);

        check(DUT.SPI.busy == 1,
              "SPI transfer started");

        wait(DUT.SPI.transfer_done == 1);

        check(DUT.SPI.rx_data == 8'hA5,
              "SPI loopback successful");

        // TEST 14: INVALID ADDRESS

        @(negedge PCLK);

        PADDR = 32'h00005000;
        PSEL = 1;
        PENABLE = 0;
        PWRITE = 0;

        @(negedge PCLK);

        PENABLE = 1;

        #1;

        check(PSLVERR == 1,
              "Invalid address detected");

        @(negedge PCLK);

        PSEL = 0;
        PENABLE = 0;

        // RESULTS

        $display("");
        $display("================================");
        $display(" SYSTEM VERIFICATION RESULTS");
        $display("================================");

        $display("TOTAL PASSED: %0d", pass_count);
        $display("TOTAL FAILED: %0d", fail_count);

        $display("================================");

        $finish;

    end

    // TIMEOUT PROTECTION

    initial begin

        #1000000;

        $display("ERROR: SIMULATION TIMEOUT");

        $finish;

    end

endmodule
