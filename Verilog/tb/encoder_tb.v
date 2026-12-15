// encoder_tb.v - Testbench for the 8B/10B encoder

`timescale 1ns/1ps

module encoder_tb;

    reg        clk;
    reg        reset;
    reg        valid;
    reg [7:0]  data;
    reg        k28_5;

    wire [9:0] symbol;
    wire       symbol_valid;
    wire       rd_pos;

    integer passed;
    integer failed;
    integer i;
    integer j;
    integer ones;
    integer expected_rd;
    integer current_bit;

    reg model_rd_pos;
    reg last_bit;
    reg have_last_bit;
    integer run_length;

    encoder uut (
        .clk(clk),
        .reset(reset),
        .valid(valid),
        .data(data),
        .k28_5(k28_5),
        .symbol(symbol),
        .symbol_valid(symbol_valid),
        .rd_pos(rd_pos)
    );

    always #5 clk = ~clk;

    // Check for one completed encoded symbol
    task check_symbol;
        input [9:0] expected_symbol;
        input [8*16:1] test_name;

        begin
            if (!symbol_valid) begin
                $display("FAIL: %0s: symbol_valid was not asserted", test_name);
                failed = failed + 1;
            end

            if (symbol !== expected_symbol) begin
                $display("FAIL: %0s: expected %b, got %b",
                         test_name, expected_symbol, symbol);
                failed = failed + 1;
            end
            else begin
                $display("PASS: %0s: symbol = %b", test_name, symbol);
                passed = passed + 1;
            end

            // Check for maximum run length across symbol boundaries
            for (j = 9; j >= 0; j = j - 1) begin
                current_bit = symbol[j];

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
                    $display("FAIL: %0s: run length exceeded five", test_name);
                    failed = failed + 1;
                end
            end

            // Check the running-disparity state
            ones = symbol[9] + symbol[8] + symbol[7] + symbol[6] + symbol[5] +
                   symbol[4] + symbol[3] + symbol[2] + symbol[1] + symbol[0];

            expected_rd = model_rd_pos;

            if (ones > 5)
                expected_rd = 1;
            else if (ones < 5)
                expected_rd = 0;

            if (rd_pos !== expected_rd) begin
                $display("FAIL: %0s: incorrect next RD; expected %0d, got %0d",
                         test_name, expected_rd, rd_pos);
                failed = failed + 1;
            end

            model_rd_pos = expected_rd;
        end
    endtask

    // Apply one input byte for one encoder cycle
    task send_byte;
        input [7:0] byte_value;
        input       control_value;
        input [8*16:1] test_name;

        begin
            @(negedge clk);

            data  = byte_value;
            k28_5 = control_value;
            valid = 1'b1;

            @(posedge clk);
            #1;

            if (control_value)
                check_symbol(
                    model_rd_pos ? 10'b1100000101 : 10'b0011111010,
                    test_name
                );
            else if (byte_value == 8'h00 && model_rd_pos == 1'b0)
                check_symbol(10'b1001110100, test_name);
            else if (byte_value == 8'h00 && model_rd_pos == 1'b1)
                check_symbol(10'b0110001011, test_name);
            else
                check_symbol(symbol, test_name);

            @(negedge clk);

            valid = 1'b0;
            k28_5 = 1'b0;
        end
    endtask

    // Vs code waveform
    initial begin
        $dumpfile("encoder_tb.vcd");
        $dumpvars(0, encoder_tb);

        clk           = 1'b0;
        reset         = 1'b1;
        valid         = 1'b0;
        data          = 8'b0;
        k28_5         = 1'b0;
        passed        = 0;
        failed        = 0;
        model_rd_pos  = 1'b0; // RD starts at -1
        have_last_bit = 1'b0;
        run_length    = 0;

        #12;
        reset = 1'b0;

        // Hand-worked checks
        send_byte(8'h00, 1'b0, "first 0x00");
        send_byte(8'h00, 1'b0, "second 0x00");
        send_byte(8'hBC, 1'b1, "K.28.5 comma");

        // Random-data stress test
        for (i = 0; i < 10000; i = i + 1)
            send_byte($random, 1'b0, "random byte");

        $display("");
        $display("Test complete: %0d checks passed, %0d checks failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("TESTS FAILED");

        $finish;
    end

endmodule
