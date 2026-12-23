module apb_gpio #(
    parameter GPIO_WIDTH = 32
)(
    input wire PCLK,
    input wire PRESETn,

    // APB3 Interface
    input wire [31:0] PADDR,
    input wire PSEL,
    input wire PENABLE,
    input wire PWRITE,
    input wire [31:0] PWDATA,

    output reg [31:0] PRDATA,
    output wire PREADY,
    output reg PSLVERR,

    // GPIO Interface
    input wire [GPIO_WIDTH-1:0] GPIO_IN,
    output wire [GPIO_WIDTH-1:0] GPIO_OUT,
    output wire [GPIO_WIDTH-1:0] GPIO_OE
);

    // Register addresses
    localparam REG_DATA = 8'h00;
    localparam REG_DIR  = 8'h04;
    localparam REG_INPUT = 8'h08;

    // Internal registers
    reg [GPIO_WIDTH-1:0] data_reg;
    reg [GPIO_WIDTH-1:0] direction_reg;

    wire apb_access;

    assign PREADY = 1'b1;

    assign apb_access = PSEL && PENABLE && PREADY;

    // GPIO outputs
    assign GPIO_OUT = data_reg;
    assign GPIO_OE  = direction_reg;

    // APB write logic
    always @(posedge PCLK or negedge PRESETn) begin

        if (!PRESETn) begin
            data_reg      <= 0;
            direction_reg <= 0;
        end

        else if (apb_access && PWRITE) begin

            case (PADDR[7:0])

                REG_DATA:
                    data_reg <= PWDATA[GPIO_WIDTH-1:0];

                REG_DIR:
                    direction_reg <= PWDATA[GPIO_WIDTH-1:0];

                default: begin
                    data_reg <= data_reg;
                    direction_reg <= direction_reg;
                end

            endcase

        end

    end

    // APB read logic
    always @(*) begin

        PRDATA = 32'b0;
        PSLVERR = 1'b0;

        if (apb_access) begin

            case (PADDR[7:0])

                REG_DATA:
                    PRDATA = {{(32-GPIO_WIDTH){1'b0}}, data_reg};

                REG_DIR:
                    PRDATA = {{(32-GPIO_WIDTH){1'b0}}, direction_reg};

                REG_INPUT:
                    PRDATA = {{(32-GPIO_WIDTH){1'b0}}, GPIO_IN};

                default: begin
                    PRDATA = 32'b0;
                    PSLVERR = 1'b1;
                end

            endcase

        end

    end

endmodule