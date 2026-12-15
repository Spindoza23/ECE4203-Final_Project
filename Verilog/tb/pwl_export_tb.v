// pwl_export_tb.v - exportx serialized Verilog data for LTspice PWL input

`timescale 1ns/1ps

module pwl_export_tb;

    parameter BIT_TIME_PS = 5714; // 10 ns per bit (175 Mb/s)
    parameter NUM_BYTES   = 1000;

    reg       clk;
    reg       reset;
    reg       valid;
    reg [7:0] data;
    reg       k28_5;

    wire      serial_out;
    wire      serial_valid;
    wire      rd_pos;

    integer file_handle;
    integer byte_index;
    integer bit_index;
    integer bit_number;

    encoder_serializer uut (
        .clk(clk),
        .reset(reset),
        .valid(valid),
        .data(data),
        .k28_5(k28_5),
        .serial_out(serial_out),
        .serial_valid(serial_valid),
        .rd_pos(rd_pos)
    );

    always #5 clk = ~clk;

    // This writes two points, so each bit stays constant for roughly 10 ns
    task write_current_bit;
        begin
            if (serial_out)
                $fwrite(file_handle, "%0dp 1.8\n",
                        bit_index * BIT_TIME_PS);
            else
                $fwrite(file_handle, "%0dp 0\n",
                        bit_index * BIT_TIME_PS);

            if (serial_out)
                $fwrite(file_handle, "%0dp 1.8\n",
                        bit_index * BIT_TIME_PS + BIT_TIME_PS - 1);
            else
                $fwrite(file_handle, "%0dp 0\n",
                        bit_index * BIT_TIME_PS + BIT_TIME_PS - 1);

            bit_index = bit_index + 1;
        end
    endtask

    task export_byte;
        input [7:0] byte_value;

        begin
            @(negedge clk);

            data  = byte_value;
            k28_5 = 1'b0;
            valid = 1'b1;

            @(posedge clk);
            #1;

            valid = 1'b0;

            // Waits for the encoder to load into serializer
            @(posedge clk);
            #1;

            for (bit_number = 0; bit_number < 10; bit_number = bit_number + 1) begin
                if (!serial_valid) begin
                    $display("ERROR: serializer became invalid during export");
                    $finish;
                end

                write_current_bit();

                @(posedge clk);
                #1;
            end
        end
    endtask

    initial begin
        clk       = 1'b0;
        reset     = 1'b1;
        valid     = 1'b0;
        data      = 8'b0;
        k28_5     = 1'b0;
        bit_index = 0;

        file_handle = $fopen("serial_stream.txt", "w");

        if (file_handle == 0) begin
            $display("ERROR: could not open serial_stream.txt");
            $finish;
        end

        #12;
        reset = 1'b0;

        // Generates 1,000 random bytes, which is equal to 10,000 serialized bits
        for (byte_index = 0;
             byte_index < NUM_BYTES;
             byte_index = byte_index + 1)
            export_byte($random);

        $fclose(file_handle);

        $display("Export complete: %0d bytes, %0d serialized bits",
                 NUM_BYTES, bit_index);
        $display("Created serial_stream.txt");

        $finish;
    end

endmodule
