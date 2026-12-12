
`timescale 1ns / 1ps

module fir_core (
    input  wire        clk,
    input  wire        rst,
    input  wire        clear_state,

    input  wire        coef_we,
    input  wire [3:0]  coef_addr,
    input  wire signed [15:0] coef_data,

    input  wire        in_valid,
    input  wire signed [15:0] in_sample,

    output reg         out_valid,
    output reg  signed [15:0] out_sample
);

    // 16 signed Q1.15 coefficients
    reg signed [15:0] coef [0:15];

    // 16-sample delay line
    reg signed [15:0] delay_line [0:15];

    // Pipeline stage 1: 16 registered products
    reg signed [31:0] product [0:15];

    // Pipeline stages 2-5: registered adder tree
    reg signed [35:0] sum8 [0:7];
    reg signed [35:0] sum4 [0:3];
    reg signed [35:0] sum2 [0:1];
    reg signed [35:0] sum1;

    // Pipeline valid signals
    reg v1, v2, v3, v4, v5;

    integer i;

    // Round, shift and saturate to signed 16-bit
    function signed [15:0] saturate_round;
        input signed [35:0] accumulator;
        reg signed [35:0] rounded;
        reg signed [35:0] shifted;
        begin
            rounded = accumulator + 36'sd16384;
            shifted = rounded >>> 15;

            if (shifted > 36'sd32767)
                saturate_round = 16'sh7FFF;
            else if (shifted < -36'sd32768)
                saturate_round = 16'sh8000;
            else
                saturate_round = shifted[15:0];
        end
    endfunction

    always @(posedge clk) begin
        if (rst) begin
            out_valid  <= 1'b0;
            out_sample <= 16'sd0;

            v1 <= 1'b0;
            v2 <= 1'b0;
            v3 <= 1'b0;
            v4 <= 1'b0;
            v5 <= 1'b0;

            sum1 <= 36'sd0;

            for (i = 0; i < 16; i = i + 1) begin
                coef[i]       <= 16'sd0;
                delay_line[i] <= 16'sd0;
                product[i]    <= 32'sd0;
            end

            for (i = 0; i < 8; i = i + 1)
                sum8[i] <= 36'sd0;

            for (i = 0; i < 4; i = i + 1)
                sum4[i] <= 36'sd0;

            for (i = 0; i < 2; i = i + 1)
                sum2[i] <= 36'sd0;

        end else if (clear_state) begin
            // Start of a new independent FIR block
            out_valid <= 1'b0;

            v1 <= 1'b0;
            v2 <= 1'b0;
            v3 <= 1'b0;
            v4 <= 1'b0;
            v5 <= 1'b0;

            for (i = 0; i < 16; i = i + 1)
                delay_line[i] <= 16'sd0;

        end else begin

            // Coefficient programming
            if (coef_we)
                coef[coef_addr] <= coef_data;

            // Stage 1: shift delay line and multiply
            v1 <= in_valid;

            if (in_valid) begin
                for (i = 15; i > 0; i = i - 1)
                    delay_line[i] <= delay_line[i-1];

                delay_line[0] <= in_sample;

                product[0] <= $signed(coef[0]) *
                              $signed(in_sample);

                for (i = 1; i < 16; i = i + 1)
                    product[i] <= $signed(coef[i]) *
                                  $signed(delay_line[i-1]);
            end

            // Stage 2: 16 -> 8
            v2 <= v1;

            if (v1) begin
                for (i = 0; i < 8; i = i + 1)
                    sum8[i] <=
        		$signed({{4{product[2*i][31]}}, product[2*i]}) +
			$signed({{4{product[2*i+1][31]}}, product[2*i+1]});            		    end

            // Stage 3: 8 -> 4
            v3 <= v2;

            if (v2) begin
                for (i = 0; i < 4; i = i + 1)
                    sum4[i] <= sum8[2*i] + sum8[2*i+1];
            end

            // Stage 4: 4 -> 2
            v4 <= v3;

            if (v3) begin
                for (i = 0; i < 2; i = i + 1)
                    sum2[i] <= sum4[2*i] + sum4[2*i+1];
            end

            // Stage 5: 2 -> 1
            v5 <= v4;

            if (v4)
                sum1 <= sum2[0] + sum2[1];

	    // Final stage: rounding, shifting and saturation
            out_valid <= v5;

            if (v5)
                out_sample <= saturate_round(sum1);

        end
    end

endmodule
