// AXI transactions must not cross a 4-KB address boundary.  A crossing
// request is redirected to the interconnect's unmapped error address so the
// default slave returns DECERR.  The request remains a single AXI transaction;
// splitting only AW/AR would be incorrect without also transforming W/R/B.
module cross_4k_if #(
      parameter W_ID       = 4,
      parameter W_CID      = 4,
      parameter W_ADDR     = 32,
      parameter W_LEN      = 8,
      parameter W_DATA     = 32,
      parameter W_STRB     = (W_DATA/8),
      parameter W_SID      = (W_CID+W_ID),
      parameter ERROR_ADDR = {W_ADDR{1'b0}}
) (
      input  wire                  clk,
      input  wire                  rst_n,

      input  wire [W_ID-1:0]       m_axi_arid,
      input  wire [W_ADDR-1:0]     m_axi_araddr,
      input  wire [W_LEN-1:0]      m_axi_arlen,
      input  wire [2:0]            m_axi_arsize,
      input  wire [1:0]            m_axi_arburst,
      input  wire                  m_axi_arvalid,
      output wire                  m_axi_arready,

      input  wire [W_ID-1:0]       m_axi_awid,
      input  wire [W_ADDR-1:0]     m_axi_awaddr,
      input  wire [W_LEN-1:0]      m_axi_awlen,
      input  wire [2:0]            m_axi_awsize,
      input  wire [1:0]            m_axi_awburst,
      input  wire                  m_axi_awvalid,
      output wire                  m_axi_awready,

      output wire [W_ID-1:0]       s_axi_arid,
      output wire [W_ADDR-1:0]     s_axi_araddr,
      output wire [W_LEN-1:0]      s_axi_arlen,
      output wire [2:0]            s_axi_arsize,
      output wire [1:0]            s_axi_arburst,
      output wire                  s_axi_arvalid,
      input  wire                  s_axi_arready,

      output wire [W_ID-1:0]       s_axi_awid,
      output wire [W_ADDR-1:0]     s_axi_awaddr,
      output wire [W_LEN-1:0]      s_axi_awlen,
      output wire [2:0]            s_axi_awsize,
      output wire [1:0]            s_axi_awburst,
      output wire                  s_axi_awvalid,
      input  wire                  s_axi_awready
);

wire [W_ADDR:0] ar_last_addr = burst_last_addr(
    m_axi_araddr, m_axi_arlen, m_axi_arsize, m_axi_arburst
);
wire [W_ADDR:0] aw_last_addr = burst_last_addr(
    m_axi_awaddr, m_axi_awlen, m_axi_awsize, m_axi_awburst
);

wire ar_crosses_4k = ar_last_addr[W_ADDR] ||
                     (m_axi_araddr[W_ADDR-1:12] != ar_last_addr[W_ADDR-1:12]);
wire aw_crosses_4k = aw_last_addr[W_ADDR] ||
                     (m_axi_awaddr[W_ADDR-1:12] != aw_last_addr[W_ADDR-1:12]);

assign s_axi_arid    = m_axi_arid;
assign s_axi_araddr  = ar_crosses_4k ? ERROR_ADDR : m_axi_araddr;
assign s_axi_arlen   = m_axi_arlen;
assign s_axi_arsize  = m_axi_arsize;
assign s_axi_arburst = m_axi_arburst;
assign s_axi_arvalid = m_axi_arvalid;
assign m_axi_arready = s_axi_arready;

assign s_axi_awid    = m_axi_awid;
assign s_axi_awaddr  = aw_crosses_4k ? ERROR_ADDR : m_axi_awaddr;
assign s_axi_awlen   = m_axi_awlen;
assign s_axi_awsize  = m_axi_awsize;
assign s_axi_awburst = m_axi_awburst;
assign s_axi_awvalid = m_axi_awvalid;
assign m_axi_awready = s_axi_awready;

function [W_ADDR:0] burst_last_addr;
    input [W_ADDR-1:0] address;
    input [W_LEN-1:0]  length;
    input [2:0]        size;
    input [1:0]        burst;
    reg   [W_ADDR:0]   beat_bytes;
    reg   [W_ADDR:0]   burst_beats;
    reg   [W_ADDR:0]   burst_bytes;
    reg   [W_ADDR:0]   wrap_base;
    begin
        beat_bytes  = {{W_ADDR{1'b0}}, 1'b1} << size;
        burst_beats  = {{(W_ADDR-W_LEN){1'b0}}, 1'b0, length} + 1'b1;
        burst_bytes = beat_bytes * burst_beats;
        wrap_base   = {1'b0, address} & ~(burst_bytes - 1'b1);

        case (burst)
            2'b00: burst_last_addr = {1'b0, address} + beat_bytes - 1'b1;
            2'b10: burst_last_addr = wrap_base + burst_bytes - 1'b1;
            default: burst_last_addr = {1'b0, address} + burst_bytes - 1'b1;
        endcase
    end
endfunction

// These inputs are intentionally retained for interface compatibility.
wire unused = clk ^ rst_n;

endmodule
