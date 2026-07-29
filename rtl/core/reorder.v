module reorder (
    input             clk,
    input             rstn,

    input      [7:0]  sid_0,
    input             sid_0_vld,
    input      [7:0]  sid_1,
    input             sid_1_vld,
    input      [7:0]  sid_2,
    input             sid_2_vld,

    input wire [7:0]  rob_buffer [0:3],
    input wire [3:0]  rob_valid,

    output reg [2:0]  order_grant
);

// Responses with different SIDs may complete out of order.  Responses are
// released only when their complete composite SID is currently outstanding.
// Same-SID ordering remains the responsibility of the AXI target, as required
// by the protocol; the SID queue retires the oldest matching entry.
always @(*) begin
    order_grant[0] = sid_0_vld && sid_present(sid_0);
    order_grant[1] = sid_1_vld && sid_present(sid_1);
    order_grant[2] = sid_2_vld && sid_present(sid_2);
end

function sid_present;
    input [7:0] sid;
    begin
        sid_present = (rob_valid[0] && rob_buffer[0] == sid) ||
                      (rob_valid[1] && rob_buffer[1] == sid) ||
                      (rob_valid[2] && rob_buffer[2] == sid) ||
                      (rob_valid[3] && rob_buffer[3] == sid);
    end
endfunction

// Keep these ports in the module boundary for compatibility with generated
// wrappers and to make reset/clock intent explicit to lint tools.
wire unused = clk ^ rstn;

endmodule
