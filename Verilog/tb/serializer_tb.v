// serializer_tb.v - Testbench for the 10:1 serializer

`timescale 1ns/1ps

module serializer_tb;

    reg        clk;
    reg        reset;
    reg        load;
    reg [9:0]  symbol_in;

    wire       serial_out;
    wire       serial_valid;

    integer passed;
    integer failed;
    integer i;

    serializer uut (
        .clk(clk),
        .reset(reset),
        .load(load),
        .symbol_in(symbol_in),
        .serial_out(serial_out),
        .serial_valid(serial_valid)
    );

    always #5 clk = ~clk;

    task check_symbol_bits;
        input [9:0] test_symbol;
        input [8*20:1] test_name;

        begin
            // Load is asserted before rising edge
            @(negedge clk);

            symbol_in = test_symbol;
            load      = 1'b1;

            @(posedge clk);
            #1;

            load = 1'b0;

            // Verifies symbol[9] through symbol[0]
            for (i = 9; i >= 0; i = i - 1) begin

                if (!serial_valid) begin
                    $display("FAIL: %0s: serial_valid dropped at bit %0d",
                             test_name, 9 - i);
                    failed = failed + 1;
                end

                if (serial_out !== test_symbol[i]) begin
                    $display("FAIL: %0s: bit %0d expected %b, got %b",
                             test_name, 9 - i, test_symbol[i], serial_out);
                    failed = failed + 1;
                end
                else begin
                    $display("PASS: %0s: bit %0d = %b",
                             test_name, 9 - i, serial_out);
                    passed = passed + 1;
                end

                // Continues to next serialized bit
                @(posedge clk);
                #1;
            end

            // The serializer should be inactive after 10 bits
            if (serial_valid !== 1'b0) begin
                $display("FAIL: %0s: serial_valid remained high after ten bits",
                         test_name);
                failed = failed + 1;
            end
            else begin
                $display("PASS: %0s: serial_valid cleared after ten bits",
                         test_name);
                passed = passed + 1;
            end
        end
    endtask

    // waveform for VS code
    initial begin
        $dumpfile("serializer_tb.vcd");
        $dumpvars(0, serializer_tb);

        clk       = 1'b0;
        reset     = 1'b1;
        load      = 1'b0;
        symbol_in = 10'b0;
        passed    = 0;
        failed    = 0;

        #12;
        reset = 1'b0;

        // Tests two different 10-bit patterns
        check_symbol_bits(10'b1010010110, "first symbol");
        check_symbol_bits(10'b0101101001, "second symbol");

        $display("");
        $display("Serializer test complete: %0d checks passed, %0d checks failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL SERIALIZER TESTS PASSED");
        else
            $display("SERIALIZER TESTS FAILED");

        $finish;
    end

endmodule
