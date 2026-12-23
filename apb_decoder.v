module apb_decoder (
    input wire [31:0] PADDR,
    input wire PSEL,
    input wire PENABLE,

    output reg PSEL_GPIO,
    output reg PSEL_TIMER,
    output reg PSEL_UART,
    output reg PSEL_SPI,

    input wire [31:0] PRDATA_GPIO,
    input wire [31:0] PRDATA_TIMER,
    input wire [31:0] PRDATA_UART,
    input wire [31:0] PRDATA_SPI,

    input wire PREADY_GPIO,
    input wire PREADY_TIMER,
    input wire PREADY_UART,
    input wire PREADY_SPI,

    input wire PSLVERR_GPIO,
    input wire PSLVERR_TIMER,
    input wire PSLVERR_UART,
    input wire PSLVERR_SPI,

    output reg [31:0] PRDATA,
    output reg PREADY,
    output reg PSLVERR
);

    always @(*) begin

        PSEL_GPIO  = 0;
        PSEL_TIMER = 0;
        PSEL_UART  = 0;
        PSEL_SPI   = 0;

        PRDATA  = 0;
        PREADY  = 1;
        PSLVERR = 0;

        if (PSEL) begin

            if (PADDR[31:16] == 16'h0000) begin

                case (PADDR[15:12])

                    4'h0: begin
                        PSEL_GPIO = 1;
                        PRDATA = PRDATA_GPIO;
                        PREADY = PREADY_GPIO;
                        PSLVERR = PSLVERR_GPIO;
                    end

                    4'h1: begin
                        PSEL_TIMER = 1;
                        PRDATA = PRDATA_TIMER;
                        PREADY = PREADY_TIMER;
                        PSLVERR = PSLVERR_TIMER;
                    end

                    4'h2: begin
                        PSEL_UART = 1;
                        PRDATA = PRDATA_UART;
                        PREADY = PREADY_UART;
                        PSLVERR = PSLVERR_UART;
                    end

                    4'h3: begin
                        PSEL_SPI = 1;
                        PRDATA = PRDATA_SPI;
                        PREADY = PREADY_SPI;
                        PSLVERR = PSLVERR_SPI;
                    end

                    default: begin
                        PSLVERR = PENABLE;
                    end

                endcase

            end
            else begin
                PSLVERR = PENABLE;
            end

        end

    end

endmodule