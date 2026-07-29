`timescale 1ns/1ps

module core_selfcheck_tb;
    reg clk = 1'b0;
    reg rst_n = 1'b0;
    integer errors = 0;

    always #5 clk = ~clk;

    task check;
        input condition;
        input [8*96-1:0] message;
        begin
            if (!condition) begin
                errors = errors + 1;
                $display("FAIL: %0s", message);
            end
        end
    endtask

    // ------------------------------------------------------------------
    // Round-robin/fixed-priority arbiter
    reg        arbiter_type;
    reg  [3:0] arb_accepted;
    reg  [3:0] arb_req;
    wire [3:0] arb_sel;

    rr_fixed_arbiter u_arbiter (
        .clk(clk), .rst_n(rst_n), .arbiter_type(arbiter_type),
        .accepted(arb_accepted), .req(arb_req), .sel(arb_sel)
    );

    // ------------------------------------------------------------------
    // 4-KB protocol guard
    reg  [3:0]  arid, awid;
    reg  [31:0] araddr, awaddr;
    reg  [7:0]  arlen, awlen;
    reg  [2:0]  arsize, awsize;
    reg  [1:0]  arburst, awburst;
    reg         arvalid, awvalid;
    wire        arready, awready;
    wire [3:0]  out_arid, out_awid;
    wire [31:0] out_araddr, out_awaddr;
    wire [7:0]  out_arlen, out_awlen;
    wire [2:0]  out_arsize, out_awsize;
    wire [1:0]  out_arburst, out_awburst;
    wire        out_arvalid, out_awvalid;
    reg         out_arready, out_awready;

    cross_4k_if u_4k_guard (
        .clk(clk), .rst_n(rst_n),
        .m_axi_arid(arid), .m_axi_araddr(araddr), .m_axi_arlen(arlen),
        .m_axi_arsize(arsize), .m_axi_arburst(arburst),
        .m_axi_arvalid(arvalid), .m_axi_arready(arready),
        .m_axi_awid(awid), .m_axi_awaddr(awaddr), .m_axi_awlen(awlen),
        .m_axi_awsize(awsize), .m_axi_awburst(awburst),
        .m_axi_awvalid(awvalid), .m_axi_awready(awready),
        .s_axi_arid(out_arid), .s_axi_araddr(out_araddr),
        .s_axi_arlen(out_arlen), .s_axi_arsize(out_arsize),
        .s_axi_arburst(out_arburst), .s_axi_arvalid(out_arvalid),
        .s_axi_arready(out_arready),
        .s_axi_awid(out_awid), .s_axi_awaddr(out_awaddr),
        .s_axi_awlen(out_awlen), .s_axi_awsize(out_awsize),
        .s_axi_awburst(out_awburst), .s_axi_awvalid(out_awvalid),
        .s_axi_awready(out_awready)
    );

    // ------------------------------------------------------------------
    // SID queue and response eligibility
    reg  [7:0] s0_axid, s1_axid, s2_axid;
    reg        s0_axid_vld, s1_axid_vld, s2_axid_vld;
    reg        s0_fifo_rdy, s1_fifo_rdy, s2_fifo_rdy;
    wire       s0_push_rdy, s1_push_rdy, s2_push_rdy;
    reg        last_0, last_1, last_2;
    reg  [7:0] sid_0, sid_1, sid_2;
    reg        sid_0_vld, sid_1_vld, sid_2_vld;
    wire       sid_0_clr_rdy, sid_1_clr_rdy, sid_2_clr_rdy;
    wire [7:0] sid_entries [0:3];
    wire [3:0] sid_valid;
    wire [2:0] order_grant;

    sid_buffer u_sid_buffer (
        .clk(clk), .rstn(rst_n),
        .s0_axid(s0_axid), .s0_axid_vld(s0_axid_vld),
        .s0_fifo_rdy(s0_fifo_rdy), .s0_push_rdy(s0_push_rdy),
        .s1_axid(s1_axid), .s1_axid_vld(s1_axid_vld),
        .s1_fifo_rdy(s1_fifo_rdy), .s1_push_rdy(s1_push_rdy),
        .s2_axid(s2_axid), .s2_axid_vld(s2_axid_vld),
        .s2_fifo_rdy(s2_fifo_rdy), .s2_push_rdy(s2_push_rdy),
        .last_0(last_0), .sid_0(sid_0), .sid_0_vld(sid_0_vld),
        .sid_0_clr_rdy(sid_0_clr_rdy),
        .last_1(last_1), .sid_1(sid_1), .sid_1_vld(sid_1_vld),
        .sid_1_clr_rdy(sid_1_clr_rdy),
        .last_2(last_2), .sid_2(sid_2), .sid_2_vld(sid_2_vld),
        .sid_2_clr_rdy(sid_2_clr_rdy),
        .sid_buffer(sid_entries), .sid_valid(sid_valid)
    );

    reorder u_reorder (
        .clk(clk), .rstn(rst_n),
        .sid_0(sid_0), .sid_0_vld(sid_0_vld),
        .sid_1(sid_1), .sid_1_vld(sid_1_vld),
        .sid_2(sid_2), .sid_2_vld(sid_2_vld),
        .rob_buffer(sid_entries), .rob_valid(sid_valid),
        .order_grant(order_grant)
    );

    // ------------------------------------------------------------------
    // APB configuration/status registers
    reg         pwrite, psel, penable;
    reg  [31:0] paddr, pwdata;
    wire [31:0] prdata;
    wire        cfg_arbiter_type;
    wire        slaver2_en, slaver1_en, slaver0_en;

    apb_regs_cfg u_apb (
        .clk(clk), .rst_n(rst_n), .pwrite(pwrite), .psel(psel),
        .penable(penable), .paddr(paddr), .pwdata(pwdata), .prdata(prdata),
        .aw_decode_err_reg(1'b1), .ar_decode_err_reg(1'b0),
        .aw_sid_buffer3(8'h44), .aw_sid_buffer2(8'h33),
        .aw_sid_buffer1(8'h22), .aw_sid_buffer0(8'h11),
        .ar_sid_buffer3(8'h88), .ar_sid_buffer2(8'h77),
        .ar_sid_buffer1(8'h66), .ar_sid_buffer0(8'h55),
        .aw_transation_count(32'd4), .ar_transation_count(32'd3),
        .arbiter_type(cfg_arbiter_type),
        .slaver2_en(slaver2_en), .slaver1_en(slaver1_en),
        .slaver0_en(slaver0_en)
    );

    task sid_push;
        input [7:0] value;
        begin
            @(negedge clk);
            s0_axid = value;
            s0_axid_vld = 1'b1;
            @(posedge clk); #1;
            s0_axid_vld = 1'b0;
        end
    endtask

    task apb_write;
        input [31:0] address;
        input [31:0] data;
        begin
            @(negedge clk);
            paddr = address; pwdata = data;
            pwrite = 1'b1; psel = 1'b1; penable = 1'b1;
            @(posedge clk); #1;
            psel = 1'b0; penable = 1'b0; pwrite = 1'b0;
        end
    endtask

    task apb_read_check;
        input [31:0] address;
        input [31:0] expected;
        begin
            @(negedge clk);
            paddr = address; pwrite = 1'b0; psel = 1'b1; penable = 1'b1;
            @(posedge clk); #1;
            check(prdata === expected, "APB readback mismatch");
            psel = 1'b0; penable = 1'b0;
        end
    endtask

    initial begin
        arbiter_type = 0; arb_accepted = 0; arb_req = 0;
        arid = 0; awid = 0; araddr = 0; awaddr = 0;
        arlen = 0; awlen = 0; arsize = 0; awsize = 0;
        arburst = 0; awburst = 0; arvalid = 0; awvalid = 0;
        out_arready = 1; out_awready = 1;
        s0_axid = 0; s1_axid = 0; s2_axid = 0;
        s0_axid_vld = 0; s1_axid_vld = 0; s2_axid_vld = 0;
        s0_fifo_rdy = 1; s1_fifo_rdy = 1; s2_fifo_rdy = 1;
        last_0 = 0; last_1 = 0; last_2 = 0;
        sid_0 = 0; sid_1 = 0; sid_2 = 0;
        sid_0_vld = 0; sid_1_vld = 0; sid_2_vld = 0;
        pwrite = 0; psel = 0; penable = 0; paddr = 0; pwdata = 0;

        repeat (2) @(posedge clk);
        rst_n = 1'b1;
        @(posedge clk); #1;

        // Grant history must not move while the selected transfer is stalled.
        arb_req = 4'b0011;
        #1; check(arb_sel == 4'b0001, "round-robin initial winner");
        repeat (2) @(posedge clk);
        #1; check(arb_sel == 4'b0001, "round-robin advanced without handshake");
        @(negedge clk); arb_accepted = 4'b0001;
        @(posedge clk); #1; arb_accepted = 4'b0000;
        check(arb_sel == 4'b0010, "round-robin did not advance after handshake");
        arbiter_type = 1'b1;
        #1; check(arb_sel == 4'b0001, "fixed priority winner");

        // Four 4-byte beats at 0x1ff0 end exactly at 0x1fff.
        araddr = 32'h0000_1ff0; arlen = 8'd3; arsize = 3'd2;
        arburst = 2'b01; arvalid = 1'b1;
        #1; check(out_araddr == 32'h0000_1ff0, "legal INCR burst rejected");
        arlen = 8'd4;
        #1; check(out_araddr == 32'h0000_0000, "crossing INCR burst not redirected");
        araddr = 32'h0000_1ff0; arlen = 8'd3; arsize = 3'd2;
        arburst = 2'b10;
        #1; check(out_araddr == 32'h0000_1ff0, "legal WRAP burst rejected");
        awaddr = 32'h0000_1ff8; awlen = 8'd1; awsize = 3'd3;
        awburst = 2'b01; awvalid = 1'b1;
        #1; check(out_awaddr == 32'h0000_0000, "AxSIZE-aware crossing not detected");
        check(arready && awready, "4-KB guard broke ready propagation");
        arvalid = 0; awvalid = 0;

        // SID zero is a valid transaction, not an empty marker.
        sid_push(8'h00);
        check(sid_valid == 4'b0001 && sid_entries[0] == 8'h00,
              "SID zero was not stored with a valid bit");
        sid_push(8'h21); sid_push(8'h42); sid_push(8'h63);
        check(sid_valid == 4'b1111, "SID queue did not reach depth four");
        check(!s0_push_rdy, "full SID queue accepted a fifth request");

        sid_1 = 8'h42; sid_1_vld = 1'b1; last_1 = 1'b1;
        #1; check(order_grant[1] && sid_1_clr_rdy,
                  "out-of-order outstanding SID was not eligible");
        @(posedge clk); #1;
        sid_1_vld = 0; last_1 = 0;
        check(sid_valid == 4'b0111 && sid_entries[2] == 8'h63,
              "SID retirement did not compact the queue");

        // Retire SID zero and append a new SID in the same cycle.
        @(negedge clk);
        sid_0 = 8'h00; sid_0_vld = 1'b1; last_0 = 1'b1;
        s0_axid = 8'ha5; s0_axid_vld = 1'b1;
        @(posedge clk); #1;
        sid_0_vld = 0; last_0 = 0; s0_axid_vld = 0;
        check(sid_valid == 4'b0111 && sid_entries[2] == 8'ha5,
              "simultaneous SID retire/push failed");

        // APB writes occur in the access phase and live configuration reads back.
        apb_write(32'h5000_0014, 32'h1);
        apb_write(32'h5000_0018, 32'h5);
        check(cfg_arbiter_type == 1'b1, "APB arbiter mode write failed");
        check({slaver2_en, slaver1_en, slaver0_en} == 3'b101,
              "APB slave enable write failed");
        apb_read_check(32'h5000_0014, 32'h1);
        apb_read_check(32'h5000_0018, 32'h5);
        apb_read_check(32'h5000_0004, 32'h4433_2211);
        apb_read_check(32'h5000_000c, 32'd4);

        if (errors == 0) begin
            $display("PASS: core self-check suite");
            $finish(0);
        end else begin
            $fatal(1, "core self-check suite failed with %0d errors", errors);
        end
    end

    initial begin
        #5000;
        $fatal(1, "core self-check timeout");
    end
endmodule
