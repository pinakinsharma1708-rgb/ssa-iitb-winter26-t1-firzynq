
`timescale 1ns / 1ps

module fir_axi_lite (
    input  wire        aclk,
    input  wire        aresetn,

    // AXI4-Lite write address
    input  wire [11:0] s_axi_awaddr,
    input  wire        s_axi_awvalid,
    output wire        s_axi_awready,

    // AXI4-Lite write data
    input  wire [31:0] s_axi_wdata,
    input  wire [3:0]  s_axi_wstrb,
    input  wire        s_axi_wvalid,
    output wire        s_axi_wready,

    // AXI4-Lite write response
    output reg  [1:0]  s_axi_bresp,
    output reg         s_axi_bvalid,
    input  wire        s_axi_bready,

    // AXI4-Lite read address
    input  wire [11:0] s_axi_araddr,
    input  wire        s_axi_arvalid,
    output wire        s_axi_arready,

    // AXI4-Lite read data
    output reg  [31:0] s_axi_rdata,
    output reg  [1:0]  s_axi_rresp,
    output reg         s_axi_rvalid,
    input  wire        s_axi_rready
);

    `include "fir_regs.vh"

    // ------------------------------------------------------------
    // AXI write-channel holding registers
    // ------------------------------------------------------------

    reg [11:0] wr_addr;
    reg [31:0] wr_data;
    reg [3:0]  wr_strb;

    reg aw_full;
    reg w_full;

    assign s_axi_awready = !aw_full && !s_axi_bvalid;
    assign s_axi_wready  = !w_full  && !s_axi_bvalid;

    // ------------------------------------------------------------
    // Control and status registers
    // ------------------------------------------------------------

    reg [8:0] n_samples;
    reg [31:0] cycles;

    reg busy;
    reg done;
    reg error;

    reg start_pulse;
    reg sreset_pulse;

    // ------------------------------------------------------------
    // Coefficient registers
    // ------------------------------------------------------------

    reg [15:0] coef_shadow [0:15];

    reg        coef_we;
    reg [3:0]  coef_addr;
    reg signed [15:0] coef_data;

    reg [15:0] merged_coef;
    reg [8:0] merged_n;

    integer wi;
    integer ci;

    // ------------------------------------------------------------
    // Input and output memories
    // ------------------------------------------------------------

    reg [15:0] in_mem  [0:255];
    reg [15:0] out_mem [0:255];

    reg [15:0] in_read_data;

    reg [8:0] output_count;

    // ------------------------------------------------------------
    // Engine controller
    // ------------------------------------------------------------

    localparam [1:0] ST_IDLE  = 2'd0;
    localparam [1:0] ST_PRIME = 2'd1;
    localparam [1:0] ST_RUN   = 2'd2;
    localparam [1:0] ST_DRAIN = 2'd3;

    reg [1:0] state;

    reg [8:0] issue_count;
    reg read_pending;
    reg clear_state;

    wire engine_read_en;

    assign engine_read_en =
        (state == ST_RUN) && (issue_count < n_samples);

    // ------------------------------------------------------------
    // FIR core
    // ------------------------------------------------------------

    wire core_out_valid;
    wire signed [15:0] core_out_sample;

    fir_core u_fir_core (
        .clk          (aclk),
        .rst          (!aresetn),
        .clear_state  (clear_state),

        .coef_we      (coef_we),
        .coef_addr    (coef_addr),
        .coef_data    (coef_data),

        .in_valid     (read_pending),
        .in_sample    ($signed(in_read_data)),

        .out_valid    (core_out_valid),
        .out_sample   (core_out_sample)
    );

    // ------------------------------------------------------------
    // AXI write channel
    // ------------------------------------------------------------

    always @(posedge aclk) begin
        if (!aresetn) begin
            wr_addr      <= 12'd0;
            wr_data      <= 32'd0;
            wr_strb      <= 4'd0;

            aw_full      <= 1'b0;
            w_full       <= 1'b0;

            s_axi_bvalid <= 1'b0;
            s_axi_bresp  <= 2'b00;

            n_samples    <= 9'd256;

            coef_we      <= 1'b0;
            coef_addr    <= 4'd0;
            coef_data    <= 16'sd0;

            start_pulse  <= 1'b0;
            sreset_pulse <= 1'b0;

            for (ci = 0; ci < 16; ci = ci + 1)
                coef_shadow[ci] <= 16'd0;

        end else begin

            coef_we      <= 1'b0;
            start_pulse  <= 1'b0;
            sreset_pulse <= 1'b0;

            if (s_axi_awvalid && s_axi_awready) begin
                wr_addr <= s_axi_awaddr;
                aw_full <= 1'b1;
            end

            if (s_axi_wvalid && s_axi_wready) begin
                wr_data <= s_axi_wdata;
                wr_strb <= s_axi_wstrb;
                w_full  <= 1'b1;
            end

            if (s_axi_bvalid && s_axi_bready)
                s_axi_bvalid <= 1'b0;

            if (aw_full && w_full && !s_axi_bvalid) begin

                s_axi_bresp  <= 2'b00;
                s_axi_bvalid <= 1'b1;

                aw_full <= 1'b0;
                w_full  <= 1'b0;

                // Control register
                if (wr_addr == FIR_CTRL_OFFSET) begin
                    if (wr_strb[0]) begin
                        if (wr_data[FIR_CTRL_SRESET_BIT]) begin
                            sreset_pulse <= 1'b1;
                            n_samples <= 9'd256;
                        end
                        else if (wr_data[FIR_CTRL_START_BIT]) begin
                            start_pulse <= 1'b1;
                        end
                    end
                end

                // Number of samples
                else if (wr_addr == FIR_N_SAMPLES_OFFSET) begin
                    if (!busy) begin
                        merged_n = n_samples;

                        if (wr_strb[0])
                            merged_n[7:0] = wr_data[7:0];

                        if (wr_strb[1])
                            merged_n[8] = wr_data[8];

                        if ((merged_n >= 1) &&
                            (merged_n <= 256))
                            n_samples <= merged_n;
                    end
                end

                // Coefficient registers
                else if ((wr_addr >= FIR_COEF_OFFSET) &&
                         (wr_addr < FIR_COEF_OFFSET + 64)) begin

                    if (!busy) begin
                        wi = (wr_addr - FIR_COEF_OFFSET) >> 2;

                        merged_coef = coef_shadow[wi];

                        if (wr_strb[0])
                            merged_coef[7:0] = wr_data[7:0];

                        if (wr_strb[1])
                            merged_coef[15:8] = wr_data[15:8];

                        if (wr_strb[1:0] != 2'b00) begin
                            coef_shadow[wi] <= merged_coef;
                            coef_addr <= wi[3:0];
                            coef_data <= $signed(merged_coef);
                            coef_we <= 1'b1;
                        end
                    end
                end

                // Input sample buffer
                else if ((wr_addr >= FIR_IN_BUF_OFFSET) &&
                         (wr_addr < FIR_IN_BUF_OFFSET + 1024)) begin

                    if (!busy) begin
                        wi = (wr_addr - FIR_IN_BUF_OFFSET) >> 2;

                        if (wr_strb[0])
                            in_mem[wi][7:0] <= wr_data[7:0];

                        if (wr_strb[1])
                            in_mem[wi][15:8] <= wr_data[15:8];
                    end
                end
            end
        end
    end

    // ------------------------------------------------------------
    // AXI read channel
    // ------------------------------------------------------------

    reg rd_wait;
    reg [7:0] rd_index;

    integer ri;

    assign s_axi_arready = !s_axi_rvalid && !rd_wait;

    always @(posedge aclk) begin
        if (!aresetn) begin
            s_axi_rdata  <= 32'd0;
            s_axi_rresp  <= 2'b00;
            s_axi_rvalid <= 1'b0;

            rd_wait      <= 1'b0;
            rd_index     <= 8'd0;

        end else begin

            if (s_axi_rvalid && s_axi_rready)
                s_axi_rvalid <= 1'b0;

            if (rd_wait) begin
                s_axi_rdata <= {
                    {16{out_mem[rd_index][15]}},
                    out_mem[rd_index]
                };

                s_axi_rresp  <= 2'b00;
                s_axi_rvalid <= 1'b1;

                rd_wait <= 1'b0;
            end

            else if (s_axi_arvalid && s_axi_arready) begin

                s_axi_rresp <= 2'b00;

                if (s_axi_araddr == FIR_CTRL_OFFSET)
                    s_axi_rdata <= 32'd0;

                else if (s_axi_araddr == FIR_STATUS_OFFSET)
                    s_axi_rdata <= {
                        29'd0, error, done, busy
                    };

                else if (s_axi_araddr == FIR_N_SAMPLES_OFFSET)
                    s_axi_rdata <= {23'd0, n_samples};

                else if (s_axi_araddr == FIR_ID_OFFSET)
                    s_axi_rdata <= FIR_ID_RESET;

                else if ((s_axi_araddr >= FIR_COEF_OFFSET) &&
                         (s_axi_araddr < FIR_COEF_OFFSET + 64)) begin

                    ri = (s_axi_araddr - FIR_COEF_OFFSET) >> 2;

                    s_axi_rdata <= {
                        {16{coef_shadow[ri][15]}},
                        coef_shadow[ri]
                    };
                end

                else if (s_axi_araddr == FIR_CYCLES_OFFSET)
                    s_axi_rdata <= cycles;

                else if ((s_axi_araddr >= FIR_IN_BUF_OFFSET) &&
                         (s_axi_araddr < FIR_IN_BUF_OFFSET + 1024))
                    s_axi_rdata <= 32'd0;

                else if ((s_axi_araddr >= FIR_OUT_BUF_OFFSET) &&
                         (s_axi_araddr < FIR_OUT_BUF_OFFSET + 1024)) begin

                    rd_index <=
                        (s_axi_araddr - FIR_OUT_BUF_OFFSET) >> 2;

                    rd_wait <= 1'b1;
                end

                else
                    s_axi_rdata <= 32'd0;

                if (!((s_axi_araddr >= FIR_OUT_BUF_OFFSET) &&
                      (s_axi_araddr < FIR_OUT_BUF_OFFSET + 1024)))
                    s_axi_rvalid <= 1'b1;
            end
        end
    end

    // ------------------------------------------------------------
    // Engine scheduler and cycle counter
    // ------------------------------------------------------------

    always @(posedge aclk) begin
        if (!aresetn) begin
            state         <= ST_IDLE;

            busy          <= 1'b0;
            done          <= 1'b0;
            error         <= 1'b0;
            cycles        <= 32'd0;

            issue_count   <= 9'd0;
            output_count  <= 9'd0;

            in_read_data  <= 16'd0;
            read_pending  <= 1'b0;
            clear_state   <= 1'b0;

        end else begin

            clear_state  <= 1'b0;
            read_pending <= engine_read_en;

            // Synchronous input BRAM read
            if (engine_read_en)
                in_read_data <= in_mem[issue_count[7:0]];

            if (busy)
                cycles <= cycles + 1'b1;

            // SRESET has priority over START
            if (sreset_pulse) begin
                state        <= ST_IDLE;

                busy         <= 1'b0;
                done         <= 1'b0;
                error        <= 1'b0;
                cycles       <= 32'd0;

                issue_count  <= 9'd0;
                output_count <= 9'd0;

                read_pending <= 1'b0;
                clear_state  <= 1'b1;
            end

            else begin

                // START request
                if (start_pulse) begin
                    if (busy) begin
                        error <= 1'b1;
                    end
                    else begin
                        state        <= ST_RUN;

                        busy         <= 1'b1;
                        done         <= 1'b0;
                        error        <= 1'b0;
                        cycles       <= 32'd0;

                        issue_count  <= 9'd0;
                        output_count <= 9'd0;

                        read_pending <= 1'b0;
                        clear_state  <= 1'b1;
                    end
                end

                // Engine state machine
                case (state)

                    ST_IDLE: begin
                    end

                    ST_PRIME: begin
                        state <= ST_RUN;
                    end

                    ST_RUN: begin
                        if (engine_read_en)
                            issue_count <= issue_count + 1'b1;

                        if (issue_count >= n_samples)
                            state <= ST_DRAIN;
                    end

                    ST_DRAIN: begin
                    end

                    default: begin
                        state <= ST_IDLE;
                    end

                endcase

                // Store completed FIR output
                if (core_out_valid && busy) begin
                    out_mem[output_count[7:0]] <= core_out_sample;

                    output_count <= output_count + 1'b1;

                    if (output_count == (n_samples - 1'b1)) begin
                        busy  <= 1'b0;
                        done  <= 1'b1;
                        state <= ST_IDLE;
                    end
                end
            end
        end
    end

endmodule
