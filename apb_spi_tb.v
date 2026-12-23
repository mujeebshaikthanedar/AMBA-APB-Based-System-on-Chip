`timescale 1ns/1ps

module apb_spi_tb;

    reg PCLK;
    reg PRESETn;

    reg [31:0] PADDR;
    reg PSEL;
    reg PENABLE;
    reg PWRITE;
    reg [31:0] PWDATA;

    wire [31:0] PRDATA;
    wire PREADY;
    wire PSLVERR;

    wire SPI_SCLK;
    wire SPI_MOSI;
    wire SPI_CS;
    wire SPI_IRQ;

    wire SPI_MISO;

    integer pass_count = 0;
    integer fail_count = 0;

    assign SPI_MISO = SPI_MOSI;

    apb_spi DUT (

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

        .SPI_SCLK(SPI_SCLK),
        .SPI_MOSI(SPI_MOSI),
        .SPI_MISO(SPI_MISO),
        .SPI_CS(SPI_CS),

        .SPI_IRQ(SPI_IRQ)

    );

    always #5 PCLK = ~PCLK;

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

            @(negedge PCLK);

            PSEL = 0;
            PENABLE = 0;
            PWRITE = 0;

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

    initial begin

        $dumpfile("simulation/apb_spi.vcd");
        $dumpvars(0, apb_spi_tb);

        PCLK = 0;
        PRESETn = 0;

        PADDR = 0;
        PSEL = 0;
        PENABLE = 0;
        PWRITE = 0;
        PWDATA = 0;

        #20;

        PRESETn = 1;

        $display("--------------------------------");
        $display(" APB SPI CONTROLLER TEST");
        $display("--------------------------------");

        // TEST 1: RESET

        check(SPI_CS == 1,
              "SPI chip select reset");

        check(SPI_SCLK == 0,
              "SPI clock reset");

        // TEST 2: ENABLE SPI

        apb_write(32'h00, 32'h01);

        check(DUT.spi_enable == 1,
              "SPI enabled");

        // TEST 3: PROGRAM CLOCK DIVIDER

        apb_write(32'h04, 32'd2);

        check(DUT.clock_divider == 2,
              "Clock divider configured");

        // TEST 4: TRANSMIT DATA

        apb_write(32'h08, 32'hA5);

        check(DUT.busy == 1,
              "SPI transmission started");

        check(SPI_CS == 0,
              "Chip select activated");

        // TEST 5: WAIT FOR TRANSFER

        wait(SPI_IRQ == 1);

        check(DUT.busy == 0,
              "SPI transmission completed");

        check(SPI_CS == 1,
              "Chip select deactivated");

        // TEST 6: LOOPBACK DATA

        check(DUT.rx_data == 8'hA5,
              "SPI loopback received correct data");

        // TEST 7: INTERRUPT

        check(SPI_IRQ == 1,
              "SPI interrupt generated");

        // TEST 8: CLEAR INTERRUPT

        apb_write(32'h10, 32'h01);

        check(SPI_IRQ == 0,
              "SPI interrupt cleared");

        // TEST 9: SECOND TRANSFER

        apb_write(32'h08, 32'h5A);

        wait(SPI_IRQ == 1);

        check(DUT.rx_data == 8'h5A,
              "Second SPI transfer successful");

        $display("--------------------------------");
        $display("TOTAL PASSED: %0d", pass_count);
        $display("TOTAL FAILED: %0d", fail_count);
        $display("--------------------------------");

        $finish;

    end

endmodule
