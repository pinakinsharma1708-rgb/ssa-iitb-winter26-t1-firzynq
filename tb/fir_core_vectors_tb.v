
`timescale 1ns / 1ps

module fir_core_vectors_tb;

    reg clk = 0;
    reg rst = 1;
    reg clear_state = 0;

    reg coef_we = 0;
    reg [3:0] coef_addr = 0;
    reg signed [15:0] coef_data = 0;

    reg in_valid = 0;
    reg signed [15:0] in_sample = 0;

    wire out_valid;
    wire signed [15:0] out_sample;

    reg [15:0] n_mem [0:99];
    reg [15:0] coef_mem [0:1599];
    reg [15:0] in_mem [0:25599];
    reg [15:0] exp_mem [0:25599];

    integer block_base;
    integer output_count;
    integer errors = 0;

    fir_core dut (
        .clk(clk),
        .rst(rst),
        .clear_state(clear_state),
        .coef_we(coef_we),
        .coef_addr(coef_addr),
        .coef_data(coef_data),
        .in_valid(in_valid),
        .in_sample(in_sample),
        .out_valid(out_valid),
        .out_sample(out_sample)
    );

    always #5 clk = ~clk;

    task set_coef;
        input [3:0] address;
        input signed [15:0] value;
        begin
            @(negedge clk);
            coef_we = 1;
            coef_addr = address;
            coef_data = value;

            @(negedge clk);
            coef_we = 0;
        end
    endtask

    task check_output;
        begin
            if (out_valid) begin
                if (out_sample !== exp_mem[block_base + output_count]) begin
                    $display(
                        "FAIL: block output %0d: got %0d expected %0d",
                        output_count,
                        out_sample,
                        $signed(exp_mem[block_base + output_count])
                    );
                    errors = errors + 1;
                    $finish;
                end

                output_count = output_count + 1;
            end
        end
    endtask

    task run_set;
        input integer block_count;

        integer b;
        integer k;
        integer n;
        integer timeout_count;

        begin
            for (b = 0; b < block_count; b = b + 1) begin

                n = n_mem[b];
                block_base = b * 256;
                output_count = 0;

                // Program coefficients
                for (k = 0; k < 16; k = k + 1)
                    set_coef(k, $signed(coef_mem[b*16 + k]));

                // Clear delay line
                @(negedge clk);
                clear_state = 1;

                @(negedge clk);
                clear_state = 0;

                // Feed input samples and check outputs concurrently
                for (k = 0; k < n; k = k + 1) begin
                    @(negedge clk);
                    check_output;

                    in_valid = 1;
                    in_sample = $signed(in_mem[block_base + k]);
                end

                @(negedge clk);
                in_valid = 0;
                check_output;

                // Drain remaining pipeline outputs
                timeout_count = 0;

                while (output_count < n && timeout_count < 20) begin
                    @(negedge clk);
                    check_output;
                    timeout_count = timeout_count + 1;
                end

                if (output_count != n) begin
                    $display(
                        "FAIL: received %0d of %0d outputs",
                        output_count, n
                    );
                    errors = errors + 1;
                    $finish;
                end
            end

            $display("PASS: dataset completed (%0d blocks)", block_count);
        end
    endtask

    initial begin

        repeat (3) @(negedge clk);
        rst = 0;

        // zeros: 1 block
        $readmemh("vectors/zeros_n.hex", n_mem);
        $readmemh("vectors/zeros_coef.hex", coef_mem);
        $readmemh("vectors/zeros_in.hex", in_mem);
        $readmemh("vectors/zeros_out.hex", exp_mem);
        run_set(1);

        // impulse: 1 block
        $readmemh("vectors/impulse_n.hex", n_mem);
        $readmemh("vectors/impulse_coef.hex", coef_mem);
        $readmemh("vectors/impulse_in.hex", in_mem);
        $readmemh("vectors/impulse_out.hex", exp_mem);
        run_set(1);

        // maxconst: 3 blocks
        $readmemh("vectors/maxconst_n.hex", n_mem);
        $readmemh("vectors/maxconst_coef.hex", coef_mem);
        $readmemh("vectors/maxconst_in.hex", in_mem);
        $readmemh("vectors/maxconst_out.hex", exp_mem);
        run_set(3);

        // altmax: 3 blocks
        $readmemh("vectors/altmax_n.hex", n_mem);
        $readmemh("vectors/altmax_coef.hex", coef_mem);
        $readmemh("vectors/altmax_in.hex", in_mem);
        $readmemh("vectors/altmax_out.hex", exp_mem);
        run_set(3);

        // random_sim: 100 blocks
        $readmemh("vectors/random_sim_n.hex", n_mem);
        $readmemh("vectors/random_sim_coef.hex", coef_mem);
        $readmemh("vectors/random_sim_in.hex", in_mem);
        $readmemh("vectors/random_sim_out.hex", exp_mem);
        run_set(100);

        // short_n: 7 blocks
        $readmemh("vectors/short_n_n.hex", n_mem);
        $readmemh("vectors/short_n_coef.hex", coef_mem);
        $readmemh("vectors/short_n_in.hex", in_mem);
        $readmemh("vectors/short_n_out.hex", exp_mem);
        run_set(7);

        $display("--------------------------------");
        $display("RTL VECTOR TESTS COMPLETED");
        $display("Total blocks tested: 115");
        $display("Errors: %0d", errors);
        $display("--------------------------------");

        if (errors == 0)
            $display("PASS: ALL RTL VECTOR TESTS");

        $finish;
    end

endmodule

