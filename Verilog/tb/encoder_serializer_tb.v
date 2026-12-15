// encoder_serializer_tb.v - Testbench for the combined encoder and serializer

`timescale 1ns/1ps

module encoder_serializer_tb;

    reg        clk;
    reg        reset;
    reg        valid;
    reg [7:0]  data;
    reg        k28_5;

    wire       serial_out;
    wire       serial_valid;
    wire       rd_pos;

    integer passed;
    integer failed;
    integer i;
    integer j;
    integer current_bit;
    integer run_length;

    reg last_bit;
    reg have_last_bit;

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

    // Check the serialized stream continuously across symbol boundaries.
    task check_serial_bit;
        input [8*24:1] test_name;

        begin
            current_bit = serial_out;

            if (!have_last_bit) begin
                last_bit = current_bit;
                run_length = 1;
                have_last_bit = 1'b1;
            end
            else if (current_bit == last_bit) begin
                run_length = run_length + 1;
            end
            else begin
                last_bit = current_bit;
                run_length = 1;
            end

            if (run_length > 5) begin
                $display("FAIL: %0s: serialized run length exceeded five",
                         test_name);
                failed = failed + 1;
            end
        end
    endtask

    // Check a known encoded symbol.
    task send_and_check;
        input [7:0] byte_value;
        input       control_value;
        input [9:0] expected_symbol;
        input [8*24:1] test_name;

        begin
            // Present the byte before the rising edge.
            @(negedge clk);

            data  = byte_value;
            k28_5 = control_value;
            valid = 1'b1;

            @(posedge clk);
            #1;

            valid = 1'b0;
            k28_5 = 1'b0;

            // The encoder output is registered, so the serializer
            // loads it on the next rising edge.
            @(posedge clk);
            #1;

            // Verify all ten serial bits in transmission order.
            for (j = 9; j >= 0; j = j - 1) begin

                if (!serial_valid) begin
                    $display("FAIL: %0s: serial_valid dropped at bit %0d",
                             test_name, 9 - j);
                    failed = failed + 1;
                end

                if (serial_out !== expected_symbol[j]) begin
                    $display("FAIL: %0s: bit %0d expected %b, got %b",
                             test_name, 9 - j,
                             expected_symbol[j], serial_out);
                    failed = failed + 1;
                end
                else begin
                    passed = passed + 1;
                end

                check_serial_bit(test_name);

                @(posedge clk);
                #1;
            end

            if (serial_valid !== 1'b0) begin
                $display("FAIL: %0s: serial_valid remained high",
                         test_name);
                failed = failed + 1;
            end
            else begin
                $display("PASS: %0s: complete symbol = %b",
                         test_name, expected_symbol);
                passed = passed + 1;
            end
        end
    endtask

    // Send a byte through the complete path and check the serial stream.
    task send_random_byte;
        input [7:0] byte_value;
        input [8*24:1] test_name;

        begin
            @(negedge clk);

            data  = byte_value;
            k28_5 = 1'b0;
            valid = 1'b1;

            @(posedge clk);
            #1;

            valid = 1'b0;

            // Wait for the encoder's registered symbol to load.
            @(posedge clk);
            #1;

            for (j = 9; j >= 0; j = j - 1) begin

                if (!serial_valid) begin
                    $display("FAIL: %0s: serial_valid dropped at bit %0d",
                             test_name, 9 - j);
                    failed = failed + 1;
                end

                check_serial_bit(test_name);

                @(posedge clk);
                #1;
            end

            if (serial_valid !== 1'b0) begin
                $display("FAIL: %0s: serial_valid remained high after symbol",
                         test_name);
                failed = failed + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("encoder_serializer_tb.vcd");
        $dumpvars(0, encoder_serializer_tb);

        clk            = 1'b0;
        reset          = 1'b1;
        valid          = 1'b0;
        data           = 8'b0;
        k28_5          = 1'b0;
        passed         = 0;
        failed         = 0;
        run_length     = 0;
        last_bit       = 1'b0;
        have_last_bit  = 1'b0;

        #12;
        reset = 1'b0;

        // D.00.0 at RD = -1.
        send_and_check(
            8'h00,
            1'b0,
            10'b1001110100,
            "data 0x00"
        );

        // K.28.5 at RD = -1.
        send_and_check(
            8'hBC,
            1'b1,
            10'b0011111010,
            "K.28.5"
        );

        // Required 10,000-byte serialized-stream stress test.
        for (i = 0; i < 10000; i = i + 1)
            send_random_byte($random, "random stream");

        $display("");
        $display("Combined test complete: %0d checks passed, %0d checks failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL COMBINED TESTS PASSED");
        else
            $display("COMBINED TESTS FAILED");

        $finish;
    end

endmodule
