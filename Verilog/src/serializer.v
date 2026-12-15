// serializer.v - 10:1 serializer
// symbol[9:0] = a b c d e i f g h j (symbol[9] is transmitted first)

module serializer (
    input  wire       clk,
    input  wire       reset,
    input  wire       load,
    input  wire [9:0] symbol_in,
    output wire       serial_out,
    output wire       serial_valid
);

    reg [9:0] shift_reg;
    reg [3:0] bit_count;

    // Current MSB appears on the serial output
    assign serial_out  = (bit_count != 0) ? shift_reg[9] : 1'b0;
    assign serial_valid = (bit_count != 0);

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            shift_reg <= 10'b0;
            bit_count <= 4'd0;
        end
        else if (load) begin
            // Loads a new symbol
            // symbol[9] is transmitted first
            shift_reg <= symbol_in;
            bit_count <= 4'd10;
        end
        else if (bit_count != 0) begin
            shift_reg <= {shift_reg[8:0], 1'b0};
            bit_count <= bit_count - 1'b1;
        end
    end

endmodule
