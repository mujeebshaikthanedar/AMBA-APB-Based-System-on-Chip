module apb_spi (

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

    // SPI INTERFACE
    output reg SPI_SCLK,
    output reg SPI_MOSI,
    input wire SPI_MISO,
    output reg SPI_CS,

    // INTERRUPT
    output wire SPI_IRQ

);

    // REGISTER MAP

    localparam REG_CTRL   = 8'h00;
    localparam REG_DIV    = 8'h04;
    localparam REG_TXDATA = 8'h08;
    localparam REG_RXDATA = 8'h0C;
    localparam REG_STATUS = 8'h10;

    reg spi_enable;

    reg [31:0] clock_divider;
    reg [31:0] clock_count;

    reg [7:0] tx_shift;
    reg [7:0] rx_shift;

    reg [7:0] rx_data;

    reg [3:0] bit_count;

    reg busy;
    reg transfer_done;

    reg clock_phase;

    wire apb_access;

    assign PREADY = 1'b1;

    assign apb_access = PSEL && PENABLE && PREADY;

    assign SPI_IRQ = transfer_done;

    // SPI MASTER LOGIC

    always @(posedge PCLK or negedge PRESETn) begin

        if (!PRESETn) begin

            spi_enable <= 0;

            clock_divider <= 4;
            clock_count <= 0;

            tx_shift <= 0;
            rx_shift <= 0;
            rx_data <= 0;

            bit_count <= 0;

            busy <= 0;
            transfer_done <= 0;

            clock_phase <= 0;

            SPI_SCLK <= 0;
            SPI_MOSI <= 0;
            SPI_CS <= 1;

        end

        else begin

            // APB WRITE OPERATIONS

            if (apb_access && PWRITE) begin

                case (PADDR[7:0])

                    REG_CTRL: begin
                        spi_enable <= PWDATA[0];
                    end

                    REG_DIV: begin
                        if (PWDATA != 0)
                            clock_divider <= PWDATA;
                    end

                    REG_TXDATA: begin

                        if (spi_enable && !busy) begin

                            tx_shift <= PWDATA[7:0];

                            rx_shift <= 0;

                            bit_count <= 0;

                            busy <= 1;

                            transfer_done <= 0;

                            clock_count <= 0;

                            clock_phase <= 0;

                            SPI_SCLK <= 0;
                            SPI_CS <= 0;

                            SPI_MOSI <= PWDATA[7];

                        end

                    end

                    REG_STATUS: begin

                        if (PWDATA[0])
                            transfer_done <= 0;

                    end

                    default: begin
                    end

                endcase

            end

            // SPI TRANSMISSION AND RECEPTION

            if (busy) begin

                if (clock_count >= clock_divider - 1) begin

                    clock_count <= 0;

                    if (!clock_phase) begin

                        // RISING EDGE: SAMPLE MISO

                        SPI_SCLK <= 1;

                        rx_shift <= {
                            rx_shift[6:0],
                            SPI_MISO
                        };

                        clock_phase <= 1;

                    end

                    else begin

                        // FALLING EDGE

                        SPI_SCLK <= 0;

                        clock_phase <= 0;

                        if (bit_count == 7) begin

                            rx_data <= rx_shift;

                            busy <= 0;

                            transfer_done <= 1;

                            SPI_CS <= 1;

                            SPI_MOSI <= 0;

                        end

                        else begin

                            bit_count <= bit_count + 1;

                            tx_shift <= {
                                tx_shift[6:0],
                                1'b0
                            };

                            SPI_MOSI <= tx_shift[6];

                        end

                    end

                end

                else begin

                    clock_count <= clock_count + 1;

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
                    PRDATA = {31'b0, spi_enable};

                REG_DIV:
                    PRDATA = clock_divider;

                REG_TXDATA:
                    PRDATA = {31'b0, busy};

                REG_RXDATA:
                    PRDATA = {24'b0, rx_data};

                REG_STATUS:
                    PRDATA = {
                        30'b0,
                        transfer_done,
                        busy
                    };

                default: begin

                    PRDATA = 0;
                    PSLVERR = 1;

                end

            endcase

            if (PWRITE &&
                PADDR[7:0] != REG_CTRL &&
                PADDR[7:0] != REG_DIV &&
                PADDR[7:0] != REG_TXDATA &&
                PADDR[7:0] != REG_STATUS)
                PSLVERR = 1;

        end

    end

endmodule
