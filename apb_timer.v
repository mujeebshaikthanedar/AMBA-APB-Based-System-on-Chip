module apb_timer (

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

    // INTERRUPT
    output reg TIMER_IRQ

);

    // REGISTER ADDRESS MAP

    localparam REG_CTRL   = 8'h00;
    localparam REG_LOAD   = 8'h04;
    localparam REG_COUNT  = 8'h08;
    localparam REG_STATUS = 8'h0C;

    // CONTROL BITS
    // CTRL[0] = ENABLE
    // CTRL[1] = PERIODIC MODE

    reg enable;
    reg periodic;

    reg [31:0] load_value;
    reg [31:0] counter;

    reg interrupt_status;

    wire apb_access;

    assign PREADY = 1'b1;

    assign apb_access = PSEL && PENABLE && PREADY;

    // TIMER LOGIC

    always @(posedge PCLK or negedge PRESETn) begin

        if (!PRESETn) begin

            enable <= 0;
            periodic <= 0;

            load_value <= 0;
            counter <= 0;

            TIMER_IRQ <= 0;
            interrupt_status <= 0;

        end

        else begin

            // TIMER COUNTING

            if (enable) begin

                if (counter > 1) begin

                    counter <= counter - 1;

                end

                else if (counter == 1) begin

                    TIMER_IRQ <= 1;
                    interrupt_status <= 1;

                    if (periodic && load_value != 0)
                        counter <= load_value;

                    else begin
                        counter <= 0;
                        enable <= 0;
                    end

                end

                else begin
                    enable <= 0;
                end

            end

            // APB REGISTER WRITES

            if (apb_access && PWRITE) begin

                case (PADDR[7:0])

                    REG_CTRL: begin

                        enable <= PWDATA[0];
                        periodic <= PWDATA[1];

                    end

                    REG_LOAD: begin

                        load_value <= PWDATA;

                        if (!enable)
                            counter <= PWDATA;

                    end

                    REG_STATUS: begin

                        if (PWDATA[0]) begin
                            TIMER_IRQ <= 0;
                            interrupt_status <= 0;
                        end

                    end

                    default: begin
                    end

                endcase

            end

        end

    end

    // APB READ LOGIC

    always @(*) begin

        PRDATA = 32'b0;
        PSLVERR = 0;

        if (apb_access && !PWRITE) begin

            case (PADDR[7:0])

                REG_CTRL:
                    PRDATA = {30'b0, periodic, enable};

                REG_LOAD:
                    PRDATA = load_value;

                REG_COUNT:
                    PRDATA = counter;

                REG_STATUS:
                    PRDATA = {31'b0, interrupt_status};

                default: begin
                    PRDATA = 0;
                    PSLVERR = 1;
                end

            endcase

        end

        else if (apb_access && PWRITE) begin

            if (PADDR[7:0] != REG_CTRL &&
                PADDR[7:0] != REG_LOAD &&
                PADDR[7:0] != REG_STATUS)
                PSLVERR = 1;

        end

    end

endmodule
