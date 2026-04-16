`timescale 1ns/1ps

module axi_clk_wiz_phase_ctrl_tb;

localparam integer AXI_ADDR_WIDTH = 6;
localparam integer AXI_DATA_WIDTH = 32;
localparam integer NUM_OUTPUTS    = 4;

reg                          s_axi_aclk;
reg                          s_axi_aresetn;
reg  [AXI_ADDR_WIDTH-1:0]    s_axi_awaddr;
reg                          s_axi_awvalid;
wire                         s_axi_awready;
reg  [AXI_DATA_WIDTH-1:0]    s_axi_wdata;
reg  [(AXI_DATA_WIDTH/8)-1:0] s_axi_wstrb;
reg                          s_axi_wvalid;
wire                         s_axi_wready;
wire [1:0]                   s_axi_bresp;
wire                         s_axi_bvalid;
reg                          s_axi_bready;
reg  [AXI_ADDR_WIDTH-1:0]    s_axi_araddr;
reg                          s_axi_arvalid;
wire                         s_axi_arready;
wire [AXI_DATA_WIDTH-1:0]    s_axi_rdata;
wire [1:0]                   s_axi_rresp;
wire                         s_axi_rvalid;
reg                          s_axi_rready;
reg                          clk_wiz_locked;
reg                          psdone;
wire                         psclk;
wire                         psen;
wire                         psincdec;
wire [2:0]                   phase_target_sel;
wire [NUM_OUTPUTS-1:0]       phase_target_onehot;
wire                         irq;

reg [2:0] psdone_pipe;
reg       psen_d1;
integer   pulse_count;
integer   inc_pulse_count;
integer   dec_pulse_count;

axi_clk_wiz_phase_ctrl #(
    .AXI_ADDR_WIDTH(AXI_ADDR_WIDTH),
    .AXI_DATA_WIDTH(AXI_DATA_WIDTH),
    .NUM_OUTPUTS(NUM_OUTPUTS)
) dut (
    .s_axi_aclk(s_axi_aclk),
    .s_axi_aresetn(s_axi_aresetn),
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
    .s_axi_rready(s_axi_rready),
    .clk_wiz_locked(clk_wiz_locked),
    .psdone(psdone),
    .psclk(psclk),
    .psen(psen),
    .psincdec(psincdec),
    .phase_target_sel(phase_target_sel),
    .phase_target_onehot(phase_target_onehot),
    .irq(irq)
);

always #5 s_axi_aclk = ~s_axi_aclk;

always @(posedge s_axi_aclk) begin
    if (!s_axi_aresetn) begin
        psdone_pipe      <= 3'b000;
        psdone           <= 1'b0;
        psen_d1          <= 1'b0;
        pulse_count      <= 0;
        inc_pulse_count  <= 0;
        dec_pulse_count  <= 0;
    end else begin
        psdone_pipe <= {psdone_pipe[1:0], psen};
        psdone      <= psdone_pipe[2];
        psen_d1     <= psen;

        if (psen && !psen_d1) begin
            pulse_count <= pulse_count + 1;
            if (psincdec) begin
                inc_pulse_count <= inc_pulse_count + 1;
            end else begin
                dec_pulse_count <= dec_pulse_count + 1;
            end
        end
    end
end

task automatic axi_write;
    input [AXI_ADDR_WIDTH-1:0] addr;
    input [AXI_DATA_WIDTH-1:0] data;
    begin
        @(posedge s_axi_aclk);
        s_axi_awaddr  = addr;
        s_axi_awvalid = 1'b1;
        s_axi_wdata   = data;
        s_axi_wstrb   = 4'hF;
        s_axi_wvalid  = 1'b1;
        s_axi_bready  = 1'b1;

        while (!(s_axi_awready && s_axi_wready)) begin
            @(posedge s_axi_aclk);
        end

        @(posedge s_axi_aclk);
        s_axi_awvalid = 1'b0;
        s_axi_wvalid  = 1'b0;

        while (!s_axi_bvalid) begin
            @(posedge s_axi_aclk);
        end

        @(posedge s_axi_aclk);
        @(negedge s_axi_aclk);
        s_axi_bready = 1'b0;
    end
endtask

task automatic axi_read;
    input  [AXI_ADDR_WIDTH-1:0] addr;
    output [AXI_DATA_WIDTH-1:0] data;
    begin
        @(posedge s_axi_aclk);
        s_axi_araddr  = addr;
        s_axi_arvalid = 1'b1;
        s_axi_rready  = 1'b1;

        while (!s_axi_arready) begin
            @(posedge s_axi_aclk);
        end

        @(posedge s_axi_aclk);
        s_axi_arvalid = 1'b0;

        while (!s_axi_rvalid) begin
            @(posedge s_axi_aclk);
        end

        data = s_axi_rdata;

        @(posedge s_axi_aclk);
        @(negedge s_axi_aclk);
        s_axi_rready = 1'b0;
    end
endtask

task automatic wait_for_done;
    reg [31:0] status_word;
    begin
        status_word = 32'd0;
        while (status_word[1] == 1'b0) begin
            axi_read(6'h04, status_word);
        end
    end
endtask

task automatic axi_write_split_backpressure;
    input [AXI_ADDR_WIDTH-1:0] addr;
    input [AXI_DATA_WIDTH-1:0] data;
    input integer              wvalid_delay_cycles;
    input integer              bready_delay_cycles;
    integer                    idx;
    begin
        @(posedge s_axi_aclk);
        s_axi_awaddr  = addr;
        s_axi_awvalid = 1'b1;
        s_axi_wdata   = {AXI_DATA_WIDTH{1'b0}};
        s_axi_wstrb   = 4'h0;
        s_axi_wvalid  = 1'b0;
        s_axi_bready  = 1'b0;

        while (!s_axi_awready) begin
            @(posedge s_axi_aclk);
        end

        @(posedge s_axi_aclk);
        s_axi_awvalid = 1'b0;

        for (idx = 0; idx < wvalid_delay_cycles; idx = idx + 1) begin
            @(posedge s_axi_aclk);
        end

        s_axi_wdata  = data;
        s_axi_wstrb  = 4'hF;
        s_axi_wvalid = 1'b1;

        while (!s_axi_wready) begin
            @(posedge s_axi_aclk);
        end

        @(posedge s_axi_aclk);
        s_axi_wvalid = 1'b0;

        while (!s_axi_bvalid) begin
            @(posedge s_axi_aclk);
        end

        for (idx = 0; idx < bready_delay_cycles; idx = idx + 1) begin
            if (!s_axi_bvalid) begin
                $fatal(1, "BVALID dropped during write-response backpressure");
            end
            @(posedge s_axi_aclk);
        end

        s_axi_bready = 1'b1;
        @(posedge s_axi_aclk);
        @(negedge s_axi_aclk);
        s_axi_bready = 1'b0;
    end
endtask

task automatic axi_read_backpressure;
    input  [AXI_ADDR_WIDTH-1:0] addr;
    input  integer              rready_delay_cycles;
    output [AXI_DATA_WIDTH-1:0] data;
    integer                     idx;
    begin
        @(posedge s_axi_aclk);
        s_axi_araddr  = addr;
        s_axi_arvalid = 1'b1;
        s_axi_rready  = 1'b0;

        while (!s_axi_arready) begin
            @(posedge s_axi_aclk);
        end

        @(posedge s_axi_aclk);
        s_axi_arvalid = 1'b0;

        while (!s_axi_rvalid) begin
            @(posedge s_axi_aclk);
        end

        data = s_axi_rdata;
        for (idx = 0; idx < rready_delay_cycles; idx = idx + 1) begin
            if (!s_axi_rvalid) begin
                $fatal(1, "RVALID dropped during read-response backpressure");
            end
            if (s_axi_rdata !== data) begin
                $fatal(1, "RDATA changed during read-response backpressure");
            end
            @(posedge s_axi_aclk);
        end

        s_axi_rready = 1'b1;
        @(posedge s_axi_aclk);
        @(negedge s_axi_aclk);
        s_axi_rready = 1'b0;
    end
endtask

task automatic axi_read_write_same_cycle;
    input  [AXI_ADDR_WIDTH-1:0] read_addr;
    input  [AXI_DATA_WIDTH-1:0] expected_read_data;
    input  [AXI_ADDR_WIDTH-1:0] write_addr;
    input  [AXI_DATA_WIDTH-1:0] write_data;
    reg                         read_seen;
    reg                         write_seen;
    integer                     timeout_cycles;
    integer                     idle_wait_cycles;
    begin
        read_seen  = 1'b0;
        write_seen = 1'b0;
        idle_wait_cycles = 0;

        while (!(s_axi_arready && s_axi_awready && s_axi_wready && !s_axi_rvalid && !s_axi_bvalid)) begin
            @(negedge s_axi_aclk);
            idle_wait_cycles = idle_wait_cycles + 1;
            if (idle_wait_cycles > 32) begin
                $fatal(1, "Timed out waiting for idle before simultaneous transaction: arready=%b awready=%b wready=%b rvalid=%b bvalid=%b",
                    s_axi_arready, s_axi_awready, s_axi_wready, s_axi_rvalid, s_axi_bvalid);
            end
        end

        @(negedge s_axi_aclk);
        if (!(s_axi_arready && s_axi_awready && s_axi_wready)) begin
            $fatal(1, "Slave was not simultaneously ready before concurrent request launch");
        end

        s_axi_araddr  = read_addr;
        s_axi_arvalid = 1'b1;
        s_axi_rready  = 1'b1;
        s_axi_awaddr  = write_addr;
        s_axi_awvalid = 1'b1;
        s_axi_wdata   = write_data;
        s_axi_wstrb   = 4'hF;
        s_axi_wvalid  = 1'b1;
        s_axi_bready  = 1'b1;

        @(posedge s_axi_aclk);
        @(negedge s_axi_aclk);
        s_axi_arvalid = 1'b0;
        s_axi_awvalid = 1'b0;
        s_axi_wvalid  = 1'b0;

        timeout_cycles = 0;
        while (!(read_seen && write_seen)) begin
            if (s_axi_rvalid) begin
                if (s_axi_rdata !== expected_read_data) begin
                    $fatal(1, "Unexpected read data during simultaneous transaction: got=%h exp=%h",
                        s_axi_rdata, expected_read_data);
                end
                read_seen = 1'b1;
            end

            if (s_axi_bvalid) begin
                if (s_axi_bresp !== 2'b00) begin
                    $fatal(1, "Unexpected BRESP during simultaneous transaction: %b", s_axi_bresp);
                end
                write_seen = 1'b1;
            end

            if (!(read_seen && write_seen)) begin
                @(negedge s_axi_aclk);
                timeout_cycles = timeout_cycles + 1;
                if (timeout_cycles > 16) begin
                    $fatal(1, "Timed out waiting for simultaneous read/write responses: read_seen=%0d write_seen=%0d rvalid=%b bvalid=%b arready=%b awready=%b wready=%b awpend=%b wpend=%b",
                        read_seen, write_seen, s_axi_rvalid, s_axi_bvalid, s_axi_arready, s_axi_awready,
                        s_axi_wready, dut.awaddr_pending, dut.wdata_pending);
                end
            end
        end

        @(posedge s_axi_aclk);
        @(negedge s_axi_aclk);
        s_axi_rready = 1'b0;
        s_axi_bready = 1'b0;
    end
endtask

reg [31:0] readback;

initial begin
    s_axi_aclk    = 1'b0;
    s_axi_aresetn = 1'b0;
    s_axi_awaddr  = {AXI_ADDR_WIDTH{1'b0}};
    s_axi_awvalid = 1'b0;
    s_axi_wdata   = {AXI_DATA_WIDTH{1'b0}};
    s_axi_wstrb   = 4'h0;
    s_axi_wvalid  = 1'b0;
    s_axi_bready  = 1'b0;
    s_axi_araddr  = {AXI_ADDR_WIDTH{1'b0}};
    s_axi_arvalid = 1'b0;
    s_axi_rready  = 1'b0;
    clk_wiz_locked = 1'b0;
    psdone        = 1'b0;

    repeat (5) @(posedge s_axi_aclk);
    s_axi_aresetn  = 1'b1;
    clk_wiz_locked = 1'b1;

    axi_read(6'h10, readback);
    if (readback[3:0] != NUM_OUTPUTS[3:0]) begin
        $fatal(1, "Unexpected info register value: %h", readback);
    end

    axi_write_split_backpressure(6'h08, 32'h1234_5678, 3, 4);
    axi_read_backpressure(6'h08, 4, readback);
    if (readback !== 32'h1234_5678) begin
        $fatal(1, "Backpressure write/read mismatch: %h", readback);
    end

    axi_read_write_same_cycle(6'h10, 32'h0001_0004, 6'h08, 32'hA5A5_5A5A);
    axi_read(6'h08, readback);
    if (readback !== 32'hA5A5_5A5A) begin
        $fatal(1, "Simultaneous read/write writeback mismatch: %h", readback);
    end

    axi_write(6'h08, 32'd3);
    axi_write(6'h00, 32'h0001_0201);
    wait_for_done();

    axi_read(6'h04, readback);
    if (readback[0] !== 1'b0 || readback[1] !== 1'b1 || readback[10:8] !== 3'd2) begin
        $fatal(1, "Unexpected status after increment sequence: %h", readback);
    end
    if (phase_target_sel !== 3'd2 || phase_target_onehot !== 4'b0100) begin
        $fatal(1, "Target selection mismatch");
    end
    if (pulse_count != 3 || inc_pulse_count != 3 || dec_pulse_count != 0) begin
        $fatal(1, "Unexpected pulse counts after increment sequence: pulse=%0d inc=%0d dec=%0d status=%h",
            pulse_count, inc_pulse_count, dec_pulse_count, readback);
    end

    axi_write(6'h04, 32'h0000_0002);
    axi_write(6'h08, 32'hFFFF_FFFE);
    axi_write(6'h00, 32'h0001_0101);
    wait_for_done();

    axi_read(6'h0C, readback);
    if (readback !== 32'hFFFF_FFFE) begin
        $fatal(1, "Unexpected last_applied_steps value: %h", readback);
    end
    if (pulse_count != 5 || inc_pulse_count != 3 || dec_pulse_count != 2) begin
        $fatal(1, "Unexpected pulse counts after decrement sequence: pulse=%0d inc=%0d dec=%0d",
            pulse_count, inc_pulse_count, dec_pulse_count);
    end

    axi_write(6'h04, 32'h0000_0002);
    axi_write(6'h08, 32'd1);
    axi_write(6'h00, 32'h0001_0001);
    axi_write(6'h00, 32'h0001_0001);
    wait_for_done();
    axi_read(6'h04, readback);
    if (readback[2] !== 1'b1) begin
        $fatal(1, "Busy-start collision did not set error flag: %h", readback);
    end
    if (!irq) begin
        $fatal(1, "IRQ should assert on sticky error/done");
    end

    $display("axi_clk_wiz_phase_ctrl_tb PASS");
    $finish;
end

endmodule
