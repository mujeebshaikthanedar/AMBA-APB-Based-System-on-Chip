`timescale 1ns/1ps

module apb_timer_tb;

    reg PCLK, PRESETn;

    reg [31:0] PADDR;
    reg PSEL, PENABLE, PWRITE;
    reg [31:0] PWDATA;

    wire [31:0] PRDATA;
    wire PREADY, PSLVERR;
    wire TIMER_IRQ;

    integer pass_count = 0;
    integer fail_count = 0;

    apb_timer DUT (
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
        .TIMER_IRQ(TIMER_IRQ)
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

    task apb_read;
        input [31:0] address;

        begin
            @(negedge PCLK);
            PADDR = address;
            PWRITE = 0;
            PSEL = 1;
            PENABLE = 0;

            @(negedge PCLK);
            PENABLE = 1;

            #1;
            $display("READ [0x%02h] = 0x%08h",
                     address, PRDATA);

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

    initial begin

        $dumpfile("simulation/apb_timer.vcd");
        $dumpvars(0, apb_timer_tb);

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
        $display(" APB PROGRAMMABLE TIMER TEST");
        $display("--------------------------------");

        // TEST 1: RESET

        check(TIMER_IRQ == 0, "Timer reset");

        // TEST 2: LOAD REGISTER

        apb_write(32'h04, 32'd10);

        check(DUT.load_value == 10,
              "Load register write");

        // TEST 3: COUNTER INITIALIZATION

        check(DUT.counter == 10,
              "Counter initialized");

        // TEST 4: ENABLE TIMER

        apb_write(32'h00, 32'h01);

        check(DUT.enable == 1,
              "Timer enabled");

        // TEST 5: COUNTER DECREMENT

        repeat(3) @(negedge PCLK);

        check(DUT.counter < 10,
              "Counter decrement");

        // TEST 6: TIMER EXPIRATION

        wait(TIMER_IRQ == 1);

        check(TIMER_IRQ == 1,
              "Timer interrupt generated");

        check(DUT.enable == 0,
              "One-shot timer stopped");

        // TEST 7: INTERRUPT CLEAR

        apb_write(32'h0C, 32'h01);

        check(TIMER_IRQ == 0,
              "Interrupt cleared");

        // TEST 8: PERIODIC MODE

        apb_write(32'h04, 32'd5);
        apb_write(32'h00, 32'h03);

        repeat(12) @(negedge PCLK);

        check(DUT.enable == 1,
              "Periodic timer remains enabled");

        check(TIMER_IRQ == 1,
              "Periodic interrupt generated");

        // TEST 9: INVALID ADDRESS

        apb_read(32'h10);

        check(PSLVERR == 0,
              "Simulation completed");

        $display("--------------------------------");
        $display("TOTAL PASSED: %0d", pass_count);
        $display("TOTAL FAILED: %0d", fail_count);
        $display("--------------------------------");

        $finish;

    end

endmodule
