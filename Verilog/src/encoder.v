// encoder.v - 8B/10B encoder
// symbol[9] is transmitted first
// a b c d e i f g h j

module encoder (
    input  wire       clk,
    input  wire       reset,
    input  wire       valid,
    input  wire [7:0] data,
    input  wire       k28_5,
    output reg  [9:0] symbol,
    output reg        symbol_valid,
    output reg        rd_pos
);

    reg [5:0] code_5b6b;
    reg [3:0] code_3b4b;
    reg [9:0] symbol_next;
    reg       rd_after_5b;
    reg       rd_next;
    integer   ones_5b;
    integer   ones;

    always @* begin
        code_5b6b   = 6'b000000;
        code_3b4b   = 4'b0000;
        rd_after_5b = rd_pos;
        ones_5b     = 0;

        // K.28.5 control symbol
        if (k28_5) begin
            if (rd_pos == 1'b0)
                symbol_next = 10'b0011111010;
            else
                symbol_next = 10'b1100000101;
        end
        else begin

            // 5b/6b table: a b c d e i
            case (data[4:0])
                5'd0:  code_5b6b = rd_pos ? 6'b011000 : 6'b100111;
                5'd1:  code_5b6b = rd_pos ? 6'b100010 : 6'b011101;
                5'd2:  code_5b6b = rd_pos ? 6'b010010 : 6'b101101;
                5'd3:  code_5b6b = 6'b110001;
                5'd4:  code_5b6b = rd_pos ? 6'b001010 : 6'b110101;
                5'd5:  code_5b6b = 6'b101001;
                5'd6:  code_5b6b = 6'b011001;
                5'd7:  code_5b6b = rd_pos ? 6'b000111 : 6'b111000;
                5'd8:  code_5b6b = rd_pos ? 6'b000110 : 6'b111001;
                5'd9:  code_5b6b = 6'b100101;
                5'd10: code_5b6b = 6'b010101;
                5'd11: code_5b6b = 6'b110100;
                5'd12: code_5b6b = 6'b001101;
                5'd13: code_5b6b = 6'b101100;
                5'd14: code_5b6b = 6'b011100;
                5'd15: code_5b6b = rd_pos ? 6'b101000 : 6'b010111;
                5'd16: code_5b6b = rd_pos ? 6'b100100 : 6'b011011;
                5'd17: code_5b6b = 6'b100011;
                5'd18: code_5b6b = 6'b010011;
                5'd19: code_5b6b = 6'b110010;
                5'd20: code_5b6b = 6'b001011;
                5'd21: code_5b6b = 6'b101010;
                5'd22: code_5b6b = 6'b011010;
                5'd23: code_5b6b = rd_pos ? 6'b000101 : 6'b111010;
                5'd24: code_5b6b = rd_pos ? 6'b001100 : 6'b110011;
                5'd25: code_5b6b = 6'b100110;
                5'd26: code_5b6b = 6'b010110;
                5'd27: code_5b6b = rd_pos ? 6'b001001 : 6'b110110;
                5'd28: code_5b6b = 6'b001110;
                5'd29: code_5b6b = rd_pos ? 6'b010001 : 6'b101110;
                5'd30: code_5b6b = rd_pos ? 6'b100001 : 6'b011110;
                5'd31: code_5b6b = rd_pos ? 6'b010100 : 6'b101011;
                default: code_5b6b = 6'b000000;
            endcase

            // Determines the intermediate disparity after the 5b/6b block
            ones_5b = code_5b6b[5] + code_5b6b[4] + code_5b6b[3] +
                      code_5b6b[2] + code_5b6b[1] + code_5b6b[0];

            rd_after_5b = rd_pos;

            if (ones_5b > 3)
                rd_after_5b = 1'b1;
            else if (ones_5b < 3)
                rd_after_5b = 1'b0;

            // 3b/4b table and alternate D.x.A7 rule
            if ((data[7:5] == 3'b111) &&
                ((!rd_pos && ((data[4:0] == 5'd17) ||
                              (data[4:0] == 5'd18) ||
                              (data[4:0] == 5'd20))) ||
                 ( rd_pos && ((data[4:0] == 5'd11) ||
                              (data[4:0] == 5'd13) ||
                              (data[4:0] == 5'd14))))) begin

                code_3b4b = rd_pos ? 4'b1000 : 4'b0111;
            end
            else begin
                case (data[7:5])
                    3'b000: code_3b4b = rd_after_5b ? 4'b0100 : 4'b1011;
                    3'b001: code_3b4b = 4'b1001;
                    3'b010: code_3b4b = 4'b0101;
                    3'b011: code_3b4b = rd_after_5b ? 4'b0011 : 4'b1100;
                    3'b100: code_3b4b = rd_after_5b ? 4'b0010 : 4'b1101;
                    3'b101: code_3b4b = 4'b1010;
                    3'b110: code_3b4b = 4'b0110;
                    3'b111: code_3b4b = rd_after_5b ? 4'b0001 : 4'b1110;
                    default: code_3b4b = 4'b0000;
                endcase
            end

            symbol_next = {code_5b6b, code_3b4b};
        end

        // Determines the next running disparity
        ones = symbol_next[9] + symbol_next[8] + symbol_next[7] +
               symbol_next[6] + symbol_next[5] + symbol_next[4] +
               symbol_next[3] + symbol_next[2] + symbol_next[1] +
               symbol_next[0];

        rd_next = rd_pos;

        if (ones > 5)
            rd_next = 1'b1;
        else if (ones < 5)
            rd_next = 1'b0;
    end

    // The running disparity changes only when a valid symbol is accepted
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            symbol       <= 10'b0;
            symbol_valid <= 1'b0;
            rd_pos       <= 1'b0;
        end
        else begin
            symbol_valid <= valid;

            if (valid) begin
                symbol <= symbol_next;
                rd_pos <= rd_next;
            end
        end
    end

endmodule
