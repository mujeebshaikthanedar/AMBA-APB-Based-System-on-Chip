module apb_uart (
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

    // UART INTERFACE
    input wire UART_RX,
    output reg UART_TX,

    // INTERRUPT
    output wire UART_IRQ
);

    localparam REG_CTRL   = 8'h00;
    localparam REG_BAUD   = 8'h04;
    localparam REG_TXDATA = 8'h08;
    localparam REG_RXDATA = 8'h0C;
    localparam REG_STATUS = 8'h10;

    reg [31:0] baud_divider;
    reg [31:0] baud_count;

    reg [7:0] tx_data;
    reg [7:0] rx_data;

    reg tx_busy;
    reg rx_busy;

    reg tx_done;
    reg rx_valid;

    reg tx_enable;
    reg rx_enable;

    reg [3:0] tx_bit_count;
    reg [3:0] rx_bit_count;

    reg [3:0] tx_state;
    reg [3:0] rx_state;

    reg [7:0] rx_shift;

    reg [31:0] rx_sample_count;

    reg rx_sync1;
    reg rx_sync2;

    wire apb_access;

    assign PREADY = 1'b1;
    assign apb_access = PSEL && PENABLE && PREADY;

    assign UART_IRQ = tx_done | rx_valid;

    localparam IDLE  = 0;
    localparam START = 1;
    localparam DATA  = 2;
    localparam STOP  = 3;

    // RX INPUT SYNCHRONIZER

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            rx_sync1 <= 1;
            rx_sync2 <= 1;
        end
        else begin
            rx_sync1 <= UART_RX;
            rx_sync2 <= rx_sync1;
        end
    end

    // MAIN REGISTER AND UART LOGIC

    always @(posedge PCLK or negedge PRESETn) begin

        if (!PRESETn) begin

            baud_divider <= 16;
            baud_count <= 0;

            UART_TX <= 1;

            tx_data <= 0;
            rx_data <= 0;

            tx_busy <= 0;
            rx_busy <= 0;

            tx_done <= 0;
            rx_valid <= 0;

            tx_enable <= 1;
            rx_enable <= 1;

            tx_bit_count <= 0;
            rx_bit_count <= 0;

            tx_state <= IDLE;
            rx_state <= IDLE;

            rx_shift <= 0;
            rx_sample_count <= 0;

        end

        else begin

            // APB REGISTER WRITES

            if (apb_access && PWRITE) begin

                case (PADDR[7:0])

                    REG_CTRL: begin
                        tx_enable <= PWDATA[0];
                        rx_enable <= PWDATA[1];
                    end

                    REG_BAUD: begin
                        if (PWDATA != 0)
                            baud_divider <= PWDATA;
                    end

                    REG_TXDATA: begin
                        if (!tx_busy && tx_enable) begin
                            tx_data <= PWDATA[7:0];
                            tx_busy <= 1;
                            tx_done <= 0;
                            tx_state <= START;
                            baud_count <= 0;
                            UART_TX <= 0;
                            tx_bit_count <= 0;
                        end
                    end

                    REG_STATUS: begin
                        if (PWDATA[0])
                            tx_done <= 0;

                        if (PWDATA[1])
                            rx_valid <= 0;
                    end

                    default: begin
                    end

                endcase

            end

            // UART TRANSMITTER

            if (tx_busy) begin

                if (baud_count >= baud_divider - 1) begin

                    baud_count <= 0;

                    case (tx_state)

                        START: begin
                            UART_TX <= tx_data[0];
                            tx_bit_count <= 0;
                            tx_state <= DATA;
                        end

                        DATA: begin

                            if (tx_bit_count < 7) begin
                                UART_TX <= tx_data[tx_bit_count + 1];
                                tx_bit_count <= tx_bit_count + 1;
                            end

                            else begin
                                UART_TX <= 1;
                                tx_state <= STOP;
                            end

                        end

                        STOP: begin
                            UART_TX <= 1;
                            tx_busy <= 0;
                            tx_done <= 1;
                            tx_state <= IDLE;
                        end

                        default: begin
                            tx_busy <= 0;
                            UART_TX <= 1;
                        end

                    endcase

                end

                else begin
                    baud_count <= baud_count + 1;
                end

            end

            // UART RECEIVER

            if (rx_enable && !rx_busy && !rx_sync2) begin

                rx_busy <= 1;
                rx_state <= START;
                rx_sample_count <= 0;
                rx_bit_count <= 0;

            end

            if (rx_busy) begin

                if (rx_sample_count >= baud_divider - 1) begin

                    rx_sample_count <= 0;

                    case (rx_state)

                        START: begin

                            if (!rx_sync2) begin
                                rx_state <= DATA;
                                rx_bit_count <= 0;
                            end
                            else begin
                                rx_busy <= 0;
                                rx_state <= IDLE;
                            end

                        end

                        DATA: begin

                            rx_shift[rx_bit_count] <= rx_sync2;

                            if (rx_bit_count < 7)
                                rx_bit_count <= rx_bit_count + 1;

                            else
                                rx_state <= STOP;

                        end

                        STOP: begin

                            if (rx_sync2) begin
                                rx_data <= rx_shift;
                                rx_valid <= 1;
                            end

                            rx_busy <= 0;
                            rx_state <= IDLE;

                        end

                        default: begin
                            rx_busy <= 0;
                            rx_state <= IDLE;
                        end

                    endcase

                end

                else begin
                    rx_sample_count <= rx_sample_count + 1;
                end

            end

        end

    end

    // APB READ INTERFACE

    always @(*) begin

        PRDATA = 0;
        PSLVERR = 0;

        if (apb_access) begin

            case (PADDR[7:0])

                REG_CTRL:
                    PRDATA = {30'b0, rx_enable, tx_enable};

                REG_BAUD:
                    PRDATA = baud_divider;

                REG_TXDATA:
                    PRDATA = {31'b0, tx_busy};

                REG_RXDATA:
                    PRDATA = {24'b0, rx_data};

                REG_STATUS:
                    PRDATA = {30'b0, rx_valid, tx_done};

                default: begin
                    PRDATA = 0;
                    PSLVERR = 1;
                end

            endcase

            if (PWRITE &&
                PADDR[7:0] != REG_CTRL &&
                PADDR[7:0] != REG_BAUD &&
                PADDR[7:0] != REG_TXDATA &&
                PADDR[7:0] != REG_STATUS)
                PSLVERR = 1;

        end

    end

endmodule
