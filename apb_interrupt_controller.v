module apb_interrupt_controller (

    input wire PCLK,
    input wire PRESETn,

    // APB INTERFACE
    input wire [31:0] PADDR,
    input wire PSEL,
    input wire PENABLE,
    input wire PWRITE,
    input wire [31:0] PWDATA,

    output reg [31:0] PRDATA,
    output wire PREADY,
    output reg PSLVERR,

    // INTERRUPT INPUTS
    input wire [3:0] IRQ_INPUT,

    // INTERRUPT OUTPUT
    output wire CPU_IRQ

);

    // REGISTER MAP

    localparam REG_ENABLE  = 8'h00;
    localparam REG_PENDING = 8'h04;
    localparam REG_CLEAR   = 8'h08;
    localparam REG_RAW     = 8'h0C;

    reg [3:0] irq_enable;
    reg [3:0] irq_pending;

    wire apb_access;

    assign PREADY = 1'b1;

    assign apb_access = PSEL && PENABLE && PREADY;

    // COMBINED INTERRUPT OUTPUT

    assign CPU_IRQ = |(irq_pending & irq_enable);

    // INTERRUPT REGISTER LOGIC

    always @(posedge PCLK or negedge PRESETn) begin

        if (!PRESETn) begin

            irq_enable <= 4'b0000;
            irq_pending <= 4'b0000;

        end

        else begin

            // Capture incoming interrupts

            irq_pending <= irq_pending | IRQ_INPUT;

            // APB WRITE OPERATIONS

            if (apb_access && PWRITE) begin

                case (PADDR[7:0])

                    REG_ENABLE: begin

                        irq_enable <= PWDATA[3:0];

                    end

                    REG_CLEAR: begin

                        irq_pending <=
                            irq_pending & ~PWDATA[3:0];

                    end

                    default: begin
                    end

                endcase

            end

        end

    end

    // APB READ INTERFACE

    always @(*) begin

        PRDATA = 0;
        PSLVERR = 0;

        if (apb_access) begin

            if (!PWRITE) begin

                case (PADDR[7:0])

                    REG_ENABLE:
                        PRDATA = {28'b0, irq_enable};

                    REG_PENDING:
                        PRDATA = {28'b0, irq_pending};

                    REG_CLEAR:
                        PRDATA = 0;

                    REG_RAW:
                        PRDATA = {28'b0, IRQ_INPUT};

                    default: begin

                        PRDATA = 0;
                        PSLVERR = 1;

                    end

                endcase

            end

            else begin

                if (PADDR[7:0] != REG_ENABLE &&
                    PADDR[7:0] != REG_CLEAR)
                    PSLVERR = 1;

            end

        end

    end

endmodule
