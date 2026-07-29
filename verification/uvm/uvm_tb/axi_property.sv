module axi_property #(
    int WIDTH = 32,
    int SIZE  = 3
) (
    input logic ACLK,
    input logic ARESET,

    input logic                   MST_AWREADY [0:2],
    input logic                   MST_AWVALID [0:2],
    input logic [SIZE-2:0]        MST_AWBURST [0:2],
    input logic [SIZE-1:0]        MST_AWSIZE  [0:2],
    input logic [7:0]             MST_AWLEN   [0:2],
    input logic [WIDTH-1:0]       MST_AWADDR  [0:2],
    input logic [(WIDTH/8)-1:0]   MST_AWID    [0:2],

    input logic                   MST_WREADY  [0:2],
    input logic                   MST_WVALID  [0:2],
    input logic                   MST_WLAST   [0:2],
    input logic [(WIDTH/8)-1:0]   MST_WSTRB   [0:2],
    input logic [WIDTH-1:0]       MST_WDATA   [0:2],
    input logic [(WIDTH/8)-1:0]   MST_WID     [0:2],

    input logic [(WIDTH/8)-1:0]   MST_BID     [0:2],
    input logic [SIZE-2:0]        MST_BRESP   [0:2],
    input logic                   MST_BVALID  [0:2],
    input logic                   MST_BREADY  [0:2],

    input logic                   MST_ARREADY [0:2],
    input logic                   MST_ARVALID [0:2],
    input logic [(WIDTH/8)-1:0]   MST_ARID    [0:2],
    input logic [WIDTH-1:0]       MST_ARADDR  [0:2],
    input logic [(WIDTH/4)-1:0]   MST_ARLEN   [0:2],
    input logic [SIZE-1:0]        MST_ARSIZE  [0:2],
    input logic [SIZE-2:0]        MST_ARBURST [0:2],

    input logic [(WIDTH/8)-1:0]   MST_RID     [0:2],
    input logic [WIDTH-1:0]       MST_RDATA   [0:2],
    input logic [SIZE-2:0]        MST_RRESP   [0:2],
    input logic                   MST_RLAST   [0:2],
    input logic                   MST_RVALID  [0:2],
    input logic                   MST_RREADY  [0:2],

    input logic                   SLV_AWREADY [0:2],
    input logic                   SLV_AWVALID [0:2],
    input logic [SIZE-2:0]        SLV_AWBURST [0:2],
    input logic [SIZE-1:0]        SLV_AWSIZE  [0:2],
    input logic [7:0]             SLV_AWLEN   [0:2],
    input logic [WIDTH-1:0]       SLV_AWADDR  [0:2],
    input logic [(WIDTH/4)-1:0]   SLV_AWID    [0:2],

    input logic                   SLV_WREADY  [0:2],
    input logic                   SLV_WVALID  [0:2],
    input logic                   SLV_WLAST   [0:2],
    input logic [(WIDTH/8)-1:0]   SLV_WSTRB   [0:2],
    input logic [WIDTH-1:0]       SLV_WDATA   [0:2],
    input logic [(WIDTH/4)-1:0]   SLV_WID     [0:2],

    input logic [(WIDTH/4)-1:0]   SLV_BID     [0:2],
    input logic [SIZE-2:0]        SLV_BRESP   [0:2],
    input logic                   SLV_BVALID  [0:2],
    input logic                   SLV_BREADY  [0:2],

    input logic                   SLV_ARREADY [0:2],
    input logic                   SLV_ARVALID [0:2],
    input logic [(WIDTH/4)-1:0]   SLV_ARID    [0:2],
    input logic [WIDTH-1:0]       SLV_ARADDR  [0:2],
    input logic [(WIDTH/4)-1:0]   SLV_ARLEN   [0:2],
    input logic [SIZE-1:0]        SLV_ARSIZE  [0:2],
    input logic [SIZE-2:0]        SLV_ARBURST [0:2],

    input logic [(WIDTH/4)-1:0]   SLV_RID     [0:2],
    input logic [WIDTH-1:0]       SLV_RDATA   [0:2],
    input logic [SIZE-2:0]        SLV_RRESP   [0:2],
    input logic                   SLV_RLAST   [0:2],
    input logic                   SLV_RVALID  [0:2],
    input logic                   SLV_RREADY  [0:2]
);

// AXI permits back-to-back transfers with VALID continuously asserted.  The
// protocol requirement is payload stability only while VALID is waiting for
// READY, not that VALID must fall after every handshake.
genvar i;
generate
    for (i = 0; i < 3; i++) begin : g_axi_stability
        property mst_aw_stable;
            @(posedge ACLK) disable iff (!ARESET)
            MST_AWVALID[i] && !MST_AWREADY[i] |=>
                MST_AWVALID[i] &&
                $stable({MST_AWID[i], MST_AWADDR[i], MST_AWLEN[i],
                         MST_AWSIZE[i], MST_AWBURST[i]});
        endproperty
        assert property (mst_aw_stable)
            else `uvm_error("AXI_ASSERT", "Master AW payload changed under backpressure")

        property mst_w_stable;
            @(posedge ACLK) disable iff (!ARESET)
            MST_WVALID[i] && !MST_WREADY[i] |=>
                MST_WVALID[i] &&
                $stable({MST_WID[i], MST_WDATA[i], MST_WSTRB[i], MST_WLAST[i]});
        endproperty
        assert property (mst_w_stable)
            else `uvm_error("AXI_ASSERT", "Master W payload changed under backpressure")

        property mst_ar_stable;
            @(posedge ACLK) disable iff (!ARESET)
            MST_ARVALID[i] && !MST_ARREADY[i] |=>
                MST_ARVALID[i] &&
                $stable({MST_ARID[i], MST_ARADDR[i], MST_ARLEN[i],
                         MST_ARSIZE[i], MST_ARBURST[i]});
        endproperty
        assert property (mst_ar_stable)
            else `uvm_error("AXI_ASSERT", "Master AR payload changed under backpressure")

        property mst_b_stable;
            @(posedge ACLK) disable iff (!ARESET)
            MST_BVALID[i] && !MST_BREADY[i] |=>
                MST_BVALID[i] && $stable({MST_BID[i], MST_BRESP[i]});
        endproperty
        assert property (mst_b_stable)
            else `uvm_error("AXI_ASSERT", "Master B payload changed under backpressure")

        property mst_r_stable;
            @(posedge ACLK) disable iff (!ARESET)
            MST_RVALID[i] && !MST_RREADY[i] |=>
                MST_RVALID[i] &&
                $stable({MST_RID[i], MST_RDATA[i], MST_RRESP[i], MST_RLAST[i]});
        endproperty
        assert property (mst_r_stable)
            else `uvm_error("AXI_ASSERT", "Master R payload changed under backpressure")

        property slv_aw_stable;
            @(posedge ACLK) disable iff (!ARESET)
            SLV_AWVALID[i] && !SLV_AWREADY[i] |=>
                SLV_AWVALID[i] &&
                $stable({SLV_AWID[i], SLV_AWADDR[i], SLV_AWLEN[i],
                         SLV_AWSIZE[i], SLV_AWBURST[i]});
        endproperty
        assert property (slv_aw_stable)
            else `uvm_error("AXI_ASSERT", "Slave-side AW payload changed under backpressure")

        property slv_w_stable;
            @(posedge ACLK) disable iff (!ARESET)
            SLV_WVALID[i] && !SLV_WREADY[i] |=>
                SLV_WVALID[i] &&
                $stable({SLV_WID[i], SLV_WDATA[i], SLV_WSTRB[i], SLV_WLAST[i]});
        endproperty
        assert property (slv_w_stable)
            else `uvm_error("AXI_ASSERT", "Slave-side W payload changed under backpressure")

        property slv_ar_stable;
            @(posedge ACLK) disable iff (!ARESET)
            SLV_ARVALID[i] && !SLV_ARREADY[i] |=>
                SLV_ARVALID[i] &&
                $stable({SLV_ARID[i], SLV_ARADDR[i], SLV_ARLEN[i],
                         SLV_ARSIZE[i], SLV_ARBURST[i]});
        endproperty
        assert property (slv_ar_stable)
            else `uvm_error("AXI_ASSERT", "Slave-side AR payload changed under backpressure")

        property slv_b_stable;
            @(posedge ACLK) disable iff (!ARESET)
            SLV_BVALID[i] && !SLV_BREADY[i] |=>
                SLV_BVALID[i] && $stable({SLV_BID[i], SLV_BRESP[i]});
        endproperty
        assert property (slv_b_stable)
            else `uvm_error("AXI_ASSERT", "Slave-side B payload changed under backpressure")

        property slv_r_stable;
            @(posedge ACLK) disable iff (!ARESET)
            SLV_RVALID[i] && !SLV_RREADY[i] |=>
                SLV_RVALID[i] &&
                $stable({SLV_RID[i], SLV_RDATA[i], SLV_RRESP[i], SLV_RLAST[i]});
        endproperty
        assert property (slv_r_stable)
            else `uvm_error("AXI_ASSERT", "Slave-side R payload changed under backpressure")
    end
endgenerate

endmodule
