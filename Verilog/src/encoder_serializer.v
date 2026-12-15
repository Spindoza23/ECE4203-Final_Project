// encoder_serializer.v - Combined 8B/10B encoder and 10:1 serializer
// The encoder registers the symbol first, then the serializer loads it on the following clock edge

module encoder_serializer (
    input  wire       clk,
    input  wire       reset,
    input  wire       valid,
    input  wire [7:0] data,
    input  wire       k28_5,
    output wire       serial_out,
    output wire       serial_valid,
    output wire       rd_pos
);

    wire [9:0] symbol;
    wire       symbol_valid;

    encoder encoder_inst (
        .clk(clk),
        .reset(reset),
        .valid(valid),
        .data(data),
        .k28_5(k28_5),
        .symbol(symbol),
        .symbol_valid(symbol_valid),
        .rd_pos(rd_pos)
    );

    serializer serializer_inst (
        .clk(clk),
        .reset(reset),
        .load(symbol_valid),
        .symbol_in(symbol),
        .serial_out(serial_out),
        .serial_valid(serial_valid)
    );

endmodule
