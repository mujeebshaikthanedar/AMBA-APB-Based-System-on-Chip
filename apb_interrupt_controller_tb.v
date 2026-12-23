`timescale 1ns/1ps

module apb_interrupt_controller_tb;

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

    reg [3:0] IRQ_INPUT;
    wire CPU_IRQ;

    integer pass_count = 0;
    integer fail_count = 0;

    apb_interrupt_controller DUT (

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

        .IRQ_INPUT(IRQ_INPUT),
        .CPU_IRQ(CPU_IRQ)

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

        $dumpfile("simulation/apb_interrupt_controller.vcd");
        $dumpvars(0, apb_interrupt_controller_tb);

        PCLK = 0;
        PRESETn = 0;

        PADDR = 0;
        PSEL = 0;
        PENABLE = 0;
        PWRITE = 0;
        PWDATA = 0;

        IRQ_INPUT = 0;

        #20;

        PRESETn = 1;

        $display("--------------------------------");
        $display(" APB INTERRUPT CONTROLLER TEST");
        $display("--------------------------------");

        // TEST 1: RESET

        check(CPU_IRQ == 0,
              "Interrupt reset");

        // TEST 2: ENABLE ALL INTERRUPTS

        apb_write(32'h00, 32'h0F);

        check(DUT.irq_enable == 4'hF,
              "All interrupts enabled");

        // TEST 3: GPIO INTERRUPT

        IRQ_INPUT = 4'b0001;

        @(negedge PCLK);
        #1;

        check(DUT.irq_pending[0],
              "GPIO interrupt pending");

        check(CPU_IRQ,
              "CPU interrupt generated");

        // TEST 4: TIMER INTERRUPT

        IRQ_INPUT = 4'b0010;

        @(negedge PCLK);
        #1;

        check(DUT.irq_pending[1],
              "Timer interrupt pending");

        // TEST 5: UART INTERRUPT

        IRQ_INPUT = 4'b0100;

        @(negedge PCLK);
        #1;

        check(DUT.irq_pending[2],
              "UART interrupt pending");

        // TEST 6: SPI INTERRUPT

        IRQ_INPUT = 4'b1000;

        @(negedge PCLK);
        #1;

        check(DUT.irq_pending[3],
              "SPI interrupt pending");

        // TEST 7: CLEAR INTERRUPTS

        IRQ_INPUT = 0;

        apb_write(32'h08, 32'h0F);

        check(DUT.irq_pending == 0,
              "All pending interrupts cleared");

        check(CPU_IRQ == 0,
              "CPU interrupt cleared");

        // TEST 8: DISABLE INTERRUPTS

        apb_write(32'h00, 32'h00);

        IRQ_INPUT = 4'b0001;

        @(negedge PCLK);
        #1;

        check(CPU_IRQ == 0,
              "Disabled interrupt not forwarded");

        // TEST 9: RAW INTERRUPT STATUS

        check(DUT.irq_pending[0],
              "Disabled interrupt still captured");

        // TEST 10: RE-ENABLE INTERRUPTS

        IRQ_INPUT = 0;

        apb_write(32'h00, 32'h01);

        check(CPU_IRQ == 1,
              "Pending interrupt forwarded after enabling");

        $display("--------------------------------");
        $display("TOTAL PASSED: %0d", pass_count);
        $display("TOTAL FAILED: %0d", fail_count);
        $display("--------------------------------");

        $finish;

    end

endmodule
