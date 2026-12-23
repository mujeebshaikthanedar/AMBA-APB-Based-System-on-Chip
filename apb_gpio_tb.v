`timescale 1ns/1ps

module apb_gpio_tb;

    reg PCLK;
    reg PRESETn;

    reg [31:0] PADDR;
    reg PSEL;
    reg PENABLE;
    reg PWRITE;
    reg [31:0] PWDATA;

    reg [31:0] GPIO_IN;

    wire [31:0] PRDATA;
    wire PREADY;
    wire PSLVERR;

    wire [31:0] GPIO_OUT;
    wire [31:0] GPIO_OE;

    integer passed = 0;
    integer failed = 0;

    apb_gpio dut (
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
        .GPIO_OE(GPIO_OE)
    );

    always #5 PCLK = ~PCLK;

    // APB write task
    task apb_write;
        input [31:0] address;
        input [31:0] data;
        begin
            @(negedge PCLK);
            PSEL = 1;
            PENABLE = 0;
            PWRITE = 1;
            PADDR = address;
            PWDATA = data;

            @(negedge PCLK);
            PENABLE = 1;

            @(negedge PCLK);
            PSEL = 0;
            PENABLE = 0;
            PWRITE = 0;
        end
    endtask

    // APB read task
    task apb_read;
        input [31:0] address;
        output [31:0] data;
        begin
            @(negedge PCLK);
            PSEL = 1;
            PENABLE = 0;
            PWRITE = 0;
            PADDR = address;

            @(negedge PCLK);
            PENABLE = 1;

            #1 data = PRDATA;

            @(negedge PCLK);
            PSEL = 0;
            PENABLE = 0;
        end
    endtask

    reg [31:0] read_value;

    initial begin

        $dumpfile("apb_gpio.vcd");
        $dumpvars(0, apb_gpio_tb);

        PCLK = 0;
        PRESETn = 0;

        PADDR = 0;
        PSEL = 0;
        PENABLE = 0;
        PWRITE = 0;
        PWDATA = 0;
        GPIO_IN = 0;

        $display("==============================");
        $display(" APB GPIO VERIFICATION");
        $display("==============================");

        repeat(3) @(negedge PCLK);
        PRESETn = 1;

        // TEST 1: Reset
        if (GPIO_OUT == 0 && GPIO_OE == 0) begin
            $display("TEST 1 PASS: Reset");
            passed = passed + 1;
        end
        else begin
            $display("TEST 1 FAIL: Reset");
            failed = failed + 1;
        end

        // TEST 2: Write output data
        apb_write(32'h00, 32'hA5A5A5A5);

        if (GPIO_OUT == 32'hA5A5A5A5) begin
            $display("TEST 2 PASS: GPIO data write");
            passed = passed + 1;
        end
        else begin
            $display("TEST 2 FAIL: GPIO data write");
            failed = failed + 1;
        end

        // TEST 3: Configure direction
        apb_write(32'h04, 32'hFFFFFFFF);

        if (GPIO_OE == 32'hFFFFFFFF) begin
            $display("TEST 3 PASS: Direction configuration");
            passed = passed + 1;
        end
        else begin
            $display("TEST 3 FAIL: Direction configuration");
            failed = failed + 1;
        end

        // TEST 4: Read output data
        apb_read(32'h00, read_value);

        if (read_value == 32'hA5A5A5A5) begin
            $display("TEST 4 PASS: Output register read");
            passed = passed + 1;
        end
        else begin
            $display("TEST 4 FAIL: Output register read");
            failed = failed + 1;
        end

        // TEST 5: Read external GPIO inputs
        GPIO_IN = 32'h12345678;

        apb_read(32'h08, read_value);

        if (read_value == 32'h12345678) begin
            $display("TEST 5 PASS: Input register read");
            passed = passed + 1;
        end
        else begin
            $display("TEST 5 FAIL: Input register read");
            failed = failed + 1;
        end

        // TEST 6: Invalid address
        @(negedge PCLK);
        PSEL = 1;
        PENABLE = 0;
        PWRITE = 0;
        PADDR = 32'h0C;

        @(negedge PCLK);
        PENABLE = 1;

        #1;

        if (PSLVERR) begin
            $display("TEST 6 PASS: Invalid address detected");
            passed = passed + 1;
        end
        else begin
            $display("TEST 6 FAIL: Invalid address");
            failed = failed + 1;
        end

        @(negedge PCLK);
        PSEL = 0;
        PENABLE = 0;

        $display("==============================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("==============================");

        $finish;

    end

endmodule
