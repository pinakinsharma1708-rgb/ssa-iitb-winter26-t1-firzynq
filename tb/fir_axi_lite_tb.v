
`timescale 1ns/1ps

module fir_axi_lite_tb;

    reg aclk = 0;
    reg aresetn = 0;

    always #5 aclk = ~aclk;

    reg [11:0] s_axi_awaddr = 0;
    reg s_axi_awvalid = 0;
    wire s_axi_awready;

    reg [31:0] s_axi_wdata = 0;
    reg [3:0] s_axi_wstrb = 4'b1111;
    reg s_axi_wvalid = 0;
    wire s_axi_wready;

    wire [1:0] s_axi_bresp;
    wire s_axi_bvalid;
    reg s_axi_bready = 0;

    reg [11:0] s_axi_araddr = 0;
    reg s_axi_arvalid = 0;
    wire s_axi_arready;

    wire [31:0] s_axi_rdata;
    wire [1:0] s_axi_rresp;
    wire s_axi_rvalid;
    reg s_axi_rready = 0;

    integer errors = 0;
    integer i;
    integer timeout_count;
    reg [31:0] read_data;

    fir_axi_lite dut (
        .aclk(aclk),
        .aresetn(aresetn),

        .s_axi_awaddr(s_axi_awaddr),
        .s_axi_awvalid(s_axi_awvalid),
        .s_axi_awready(s_axi_awready),

        .s_axi_wdata(s_axi_wdata),
        .s_axi_wstrb(s_axi_wstrb),
        .s_axi_wvalid(s_axi_wvalid),
        .s_axi_wready(s_axi_wready),

        .s_axi_bresp(s_axi_bresp),
        .s_axi_bvalid(s_axi_bvalid),
        .s_axi_bready(s_axi_bready),

        .s_axi_araddr(s_axi_araddr),
        .s_axi_arvalid(s_axi_arvalid),
        .s_axi_arready(s_axi_arready),

        .s_axi_rdata(s_axi_rdata),
        .s_axi_rresp(s_axi_rresp),
        .s_axi_rvalid(s_axi_rvalid),
        .s_axi_rready(s_axi_rready)
    );

    // ------------------------------------------------
    // AXI WRITE TASK: ALL BYTE LANES
    // ------------------------------------------------
    task axi_write;
        input [11:0] address;
        input [31:0] data;
        begin
            @(negedge aclk);
            s_axi_awaddr = address;
            s_axi_wdata = data;
            s_axi_wstrb = 4'b1111;
            s_axi_awvalid = 1;
            s_axi_wvalid = 1;

            while (!(s_axi_awready && s_axi_wready))
                @(negedge aclk);

            @(posedge aclk);
            @(negedge aclk);
            s_axi_awvalid = 0;
            s_axi_wvalid = 0;
            s_axi_bready = 1;

            while (!s_axi_bvalid)
                @(negedge aclk);

            if (s_axi_bresp !== 2'b00) begin
                $display("ERROR: BRESP=%b for write %03h",
                         s_axi_bresp, address);
                errors = errors + 1;
            end

            @(posedge aclk);
            @(negedge aclk);
            s_axi_bready = 0;
        end
    endtask

    // ------------------------------------------------
    // AXI WRITE TASK: SELECTED BYTE LANES
    // ------------------------------------------------
    task axi_write_strb;
        input [11:0] address;
        input [31:0] data;
        input [3:0] strb;
        begin
            @(negedge aclk);
            s_axi_awaddr = address;
            s_axi_wdata = data;
            s_axi_wstrb = strb;
            s_axi_awvalid = 1;
            s_axi_wvalid = 1;

            while (!(s_axi_awready && s_axi_wready))
                @(negedge aclk);

            @(posedge aclk);
            @(negedge aclk);
            s_axi_awvalid = 0;
            s_axi_wvalid = 0;
            s_axi_bready = 1;

            while (!s_axi_bvalid)
                @(negedge aclk);

            if (s_axi_bresp !== 2'b00) begin
                $display("ERROR: BRESP=%b for partial write %03h",
                         s_axi_bresp, address);
                errors = errors + 1;
            end

            @(posedge aclk);
            @(negedge aclk);
            s_axi_bready = 0;
            s_axi_wstrb = 4'b1111;
        end
    endtask

    // ------------------------------------------------
    // AXI READ TASK
    // ------------------------------------------------
    task axi_read;
        input [11:0] address;
        output [31:0] data;
        begin
            @(negedge aclk);
            s_axi_araddr = address;
            s_axi_arvalid = 1;

            while (!s_axi_arready)
                @(negedge aclk);

            @(posedge aclk);
            @(negedge aclk);
            s_axi_arvalid = 0;
            s_axi_rready = 1;

            while (!s_axi_rvalid)
                @(negedge aclk);

            if (s_axi_rresp !== 2'b00) begin
                $display("ERROR: RRESP=%b for read %03h",
                         s_axi_rresp, address);
                errors = errors + 1;
            end

            @(posedge aclk);
            data = s_axi_rdata;

            @(negedge aclk);
            s_axi_rready = 0;
        end
    endtask

    // ------------------------------------------------
    // CHECK READ TASK
    // ------------------------------------------------
    task check_read;
        input [11:0] address;
        input [31:0] expected;
        begin
            axi_read(address, read_data);

            if (read_data !== expected) begin
                $display("ERROR: read %03h got %08h expected %08h",
                         address, read_data, expected);
                errors = errors + 1;
            end
            else begin
                $display("PASS: read %03h = %08h",
                         address, read_data);
            end
        end
    endtask

    // ------------------------------------------------
    // MAIN TEST SEQUENCE
    // ------------------------------------------------
    initial begin

        $display("========================================");
        $display(" FIR AXI4-Lite COMPLETE TEST");
        $display("========================================");

        // Reset
        repeat (5) @(negedge aclk);
        aresetn = 1;
        repeat (3) @(negedge aclk);

        // --------------------------------------------
        // TEST 1: HARDWARE ID
        // --------------------------------------------
        $display("----------------------------------------");
        $display(" TEST 1: HARDWARE ID");

        check_read(12'h00C, 32'h46495201);

        // --------------------------------------------
        // TEST 2: COEFFICIENT CONFIGURATION
        // --------------------------------------------
        $display("----------------------------------------");
        $display(" TEST 2: COEFFICIENT CONFIGURATION");

        axi_write(12'h010, 32'h00004000);
        axi_write(12'h014, 32'h00002000);
        axi_write(12'h018, 32'hFFFFE000);

        check_read(12'h010, 32'h00004000);
        check_read(12'h014, 32'h00002000);
        check_read(12'h018, 32'hFFFFE000);

        // --------------------------------------------
        // TEST 3: INVALID N_SAMPLES VALUES
        // --------------------------------------------
        $display("----------------------------------------");
        $display(" TEST 3: INVALID N_SAMPLES");

        axi_write(12'h008, 32'd4);
        check_read(12'h008, 32'd4);

        // Zero must be rejected.
        axi_write(12'h008, 32'd0);
        check_read(12'h008, 32'd4);

        // 257 must be rejected.
        axi_write(12'h008, 32'd257);
        check_read(12'h008, 32'd4);

        $display("PASS: invalid sample counts rejected");

        // --------------------------------------------
        // TEST 4: PARTIAL BYTE STROBES
        // --------------------------------------------
        $display("----------------------------------------");
        $display(" TEST 4: PARTIAL BYTE STROBES");

        // Change only the low coefficient byte:
        // 0x4000 -> 0x4034.
        axi_write_strb(12'h010, 32'h00000034, 4'b0001);
        check_read(12'h010, 32'h00004034);

        // Change only the high coefficient byte:
        // 0x4034 -> 0x1234.
        axi_write_strb(12'h010, 32'h00001200, 4'b0010);
        check_read(12'h010, 32'h00001234);

        // Upper byte strobes must not alter the 16-bit coefficient.
        axi_write_strb(12'h010, 32'hA5A50000, 4'b1100);
        check_read(12'h010, 32'h00001234);

        // Restore original coefficient.
        axi_write(12'h010, 32'h00004000);
        check_read(12'h010, 32'h00004000);

        // Change only low byte of N_SAMPLES: 4 -> 5.
        axi_write_strb(12'h008, 32'd5, 4'b0001);
        check_read(12'h008, 32'd5);

        // Restore N_SAMPLES = 4 using low byte only.
        axi_write_strb(12'h008, 32'd4, 4'b0001);
        check_read(12'h008, 32'd4);

        // --------------------------------------------
        // TEST 5: N=4 FIR OPERATION
        // --------------------------------------------
        $display("----------------------------------------");
        $display(" TEST 5: N=4 FIR OPERATION");

        // h0=0.5, h1=0.25, h2=-0.25.
        // Input samples: 10000, 0, 0, 0.
        axi_write(12'h400, 32'd10000);
        axi_write(12'h404, 32'd0);
        axi_write(12'h408, 32'd0);
        axi_write(12'h40C, 32'd0);

        axi_write(12'h008, 32'd4);
        check_read(12'h008, 32'd4);

        // Start processing.
        axi_write(12'h000, 32'h00000001);

        // Wait for DONE.
        timeout_count = 0;
        read_data = 0;

        while ((read_data[1] !== 1'b1) &&
               (timeout_count < 100)) begin
            axi_read(12'h004, read_data);
            timeout_count = timeout_count + 1;
        end

        if (read_data[1] !== 1'b1) begin
            $display("ERROR: timeout waiting for DONE; STATUS=%08h",
                     read_data);
            errors = errors + 1;
        end
        else begin
            $display("PASS: DONE asserted; STATUS=%08h", read_data);
        end

        if (read_data[0] !== 1'b0) begin
            $display("ERROR: BUSY still asserted after DONE");
            errors = errors + 1;
        end

        if (read_data[2] !== 1'b0) begin
            $display("ERROR: ERROR flag unexpectedly asserted");
            errors = errors + 1;
        end

        // Expected outputs: 5000, 2500, -2500, 0.
        check_read(12'h800, 32'd5000);
        check_read(12'h804, 32'd2500);
        check_read(12'h808, 32'hFFFFF63C);
        check_read(12'h80C, 32'd0);

        // Check measured cycle count.
        axi_read(12'h050, read_data);
        $display("Measured CYCLES for N=4: %0d", read_data);

        if (read_data !== 32'd11) begin
            $display("ERROR: expected 11 cycles, got %0d", read_data);
            errors = errors + 1;
        end
        else begin
            $display("PASS: N=4 cycle count");
        end

        // --------------------------------------------
        // TEST 6: SOFTWARE RESET
        // --------------------------------------------
        $display("----------------------------------------");
        $display(" TEST 6: SOFTWARE RESET");

        axi_write(12'h000, 32'h00000002);

        check_read(12'h004, 32'd0);
        check_read(12'h008, 32'd256);
        check_read(12'h050, 32'd0);

        // --------------------------------------------
        // TEST 7: INITIALIZE N=256 INPUT BUFFER
        // --------------------------------------------
        $display("----------------------------------------");
        $display(" TEST 7: INITIALIZE N=256 INPUT BUFFER");

        // Sample zero remains 10000.
        // Initialize samples 1..255 to zero.
        for (i = 1; i < 256; i = i + 1)
            axi_write(12'h400 + (i * 4), 32'd0);

        $display("PASS: initialized all 256 input samples");

        // --------------------------------------------
        // TEST 8: WRITE PROTECTION WHILE BUSY
        // --------------------------------------------
        $display("----------------------------------------");
        $display(" TEST 8: WRITE PROTECTION WHILE BUSY");

        // Start default N=256 operation.
        axi_write(12'h000, 32'h00000001);

        // Wait until BUSY is observed.
        timeout_count = 0;
        read_data = 0;

        while ((read_data[0] !== 1'b1) &&
               (timeout_count < 20)) begin
            axi_read(12'h004, read_data);
            timeout_count = timeout_count + 1;
        end

        if (read_data[0] !== 1'b1) begin
            $display("ERROR: engine did not enter BUSY");
            errors = errors + 1;
        end
        else begin
            $display("PASS: engine entered BUSY");
        end

        // Attempt coefficient write while BUSY.
        axi_write(12'h010, 32'h00002000);

        // Attempt N_SAMPLES write while BUSY.
        axi_write(12'h008, 32'd4);

        // Attempt input-buffer write while BUSY.
        axi_write(12'h400, 32'd0);

        $display("Completed all three write attempts while BUSY");

        // Attempt a second START while BUSY.
        axi_write(12'h000, 32'h00000001);

        axi_read(12'h004, read_data);

        if ((read_data[0] !== 1'b1) ||
            (read_data[2] !== 1'b1)) begin
            $display("ERROR: START while BUSY: STATUS=%08h",
                     read_data);
            errors = errors + 1;
        end
        else begin
            $display("PASS: BUSY retained and ERROR asserted");
        end

        // --------------------------------------------
        // TEST 9: N=256 OPERATION COMPLETION
        // --------------------------------------------
        $display("----------------------------------------");
        $display(" TEST 9: N=256 OPERATION COMPLETION");

        timeout_count = 0;
        read_data = 0;

        while ((read_data[1] !== 1'b1) &&
               (timeout_count < 400)) begin
            axi_read(12'h004, read_data);
            timeout_count = timeout_count + 1;
        end

        if (read_data[1] !== 1'b1) begin
            $display("ERROR: timeout waiting for N=256 DONE; STATUS=%08h",
                     read_data);
            errors = errors + 1;
        end
        else begin
            $display("PASS: original N=256 operation completed");
        end

        if ((read_data[0] !== 1'b0) ||
            (read_data[1] !== 1'b1) ||
            (read_data[2] !== 1'b1)) begin
            $display("ERROR: final BUSY/DONE/ERROR status = %08h",
                     read_data);
            errors = errors + 1;
        end
        else begin
            $display("PASS: final BUSY/DONE/ERROR status");
        end

        // --------------------------------------------
        // TEST 10: VERIFY BUSY WRITE PROTECTION
        // --------------------------------------------
        $display("----------------------------------------");
        $display(" TEST 10: VERIFY BUSY WRITE PROTECTION");

        // N_SAMPLES write must have been ignored.
        check_read(12'h008, 32'd256);

        // Coefficient write must have been ignored.
        check_read(12'h010, 32'h00004000);

        // Input-buffer write must have been ignored.
        // Original input[0]=10000, h0=0.5, output[0]=5000.
        check_read(12'h800, 32'd5000);

        // --------------------------------------------
        // TEST 11: FINAL SOFTWARE RESET
        // --------------------------------------------
        $display("----------------------------------------");
        $display(" TEST 11: FINAL SOFTWARE RESET");

        axi_write(12'h000, 32'h00000002);

        check_read(12'h004, 32'd0);
        check_read(12'h008, 32'd256);
        check_read(12'h050, 32'd0);

        // --------------------------------------------
        // FINAL REPORT
        // --------------------------------------------
        $display("========================================");

        if (errors == 0)
            $display("PASS: ALL AXI TESTS");
        else
            $display("FAIL: %0d error(s)", errors);

        $display("========================================");

        $finish;
    end

    // Global timeout.
    initial begin
        #200000;
        $display("FATAL: global testbench timeout");
        $finish;
    end

endmodule
