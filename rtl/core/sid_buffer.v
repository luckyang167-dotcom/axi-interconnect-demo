module sid_buffer (
    input             clk,
    input             rstn,

    input      [7:0]  s0_axid,
    input             s0_axid_vld,
    input             s0_fifo_rdy,
    output            s0_push_rdy,

    input      [7:0]  s1_axid,
    input             s1_axid_vld,
    input             s1_fifo_rdy,
    output            s1_push_rdy,

    input      [7:0]  s2_axid,
    input             s2_axid_vld,
    input             s2_fifo_rdy,
    output            s2_push_rdy,

    input             last_0,
    input      [7:0]  sid_0,
    input             sid_0_vld,
    output            sid_0_clr_rdy,

    input             last_1,
    input      [7:0]  sid_1,
    input             sid_1_vld,
    output            sid_1_clr_rdy,

    input             last_2,
    input      [7:0]  sid_2,
    input             sid_2_vld,
    output            sid_2_clr_rdy,

    output reg [7:0]  sid_buffer [0:3],
    output reg [3:0]  sid_valid
);

reg  [2:0] push_request;
reg  [2:0] push_grant;
reg  [2:0] clear_request;
reg  [2:0] clear_grant;
reg  [3:0] clear_match;
reg  [7:0] push_sid;
reg  [2:0] occupancy;
reg        push_fire;
reg        clear_fire;
integer    i;

always @(*) begin
    occupancy = {2'b0, sid_valid[0]} + {2'b0, sid_valid[1]} +
                {2'b0, sid_valid[2]} + {2'b0, sid_valid[3]};

    clear_request[0] = sid_0_vld && last_0 && sid_present(sid_0);
    clear_request[1] = sid_1_vld && last_1 && sid_present(sid_1);
    clear_request[2] = sid_2_vld && last_2 && sid_present(sid_2);
    clear_grant = priority_select(clear_request);
    clear_fire = |clear_grant;

    push_request[0] = s0_axid_vld && s0_fifo_rdy;
    push_request[1] = s1_axid_vld && s1_fifo_rdy;
    push_request[2] = s2_axid_vld && s2_fifo_rdy;
    push_grant = priority_select(push_request);
    push_fire = (|push_grant) && ((occupancy < 4) || clear_fire);

    case (push_grant)
        3'b001: push_sid = s0_axid;
        3'b010: push_sid = s1_axid;
        3'b100: push_sid = s2_axid;
        default: push_sid = 8'h00;
    endcase

    clear_match = 4'b0000;
    if (clear_grant[0]) begin
        clear_match = find_first(sid_0);
    end else if (clear_grant[1]) begin
        clear_match = find_first(sid_1);
    end else if (clear_grant[2]) begin
        clear_match = find_first(sid_2);
    end
end

// At most one request enters the shared four-entry ordering queue per cycle.
// A simultaneous completion frees space for a new request without a bubble.
assign s0_push_rdy = (occupancy < 4 || clear_fire);
assign s1_push_rdy = (occupancy < 4 || clear_fire) && !push_request[0];
assign s2_push_rdy = (occupancy < 4 || clear_fire) && !push_request[0] && !push_request[1];

// Non-final beats do not retire an entry and must not be blocked here.
// A final beat is accepted only when its SID exists and wins clear arbitration.
assign sid_0_clr_rdy = !(sid_0_vld && last_0) || clear_grant[0];
assign sid_1_clr_rdy = !(sid_1_vld && last_1) || clear_grant[1];
assign sid_2_clr_rdy = !(sid_2_vld && last_2) || clear_grant[2];

always @(posedge clk) begin
    if (!rstn) begin
        sid_valid <= 4'b0000;
        for (i = 0; i < 4; i = i + 1) begin
            sid_buffer[i] <= 8'h00;
        end
    end else begin
        if (clear_fire) begin
            case (clear_match)
                4'b0001: begin
                    sid_buffer[0] <= sid_buffer[1];
                    sid_buffer[1] <= sid_buffer[2];
                    sid_buffer[2] <= sid_buffer[3];
                    sid_valid[0]  <= sid_valid[1];
                    sid_valid[1]  <= sid_valid[2];
                    sid_valid[2]  <= sid_valid[3];
                    sid_valid[3]  <= 1'b0;
                end
                4'b0010: begin
                    sid_buffer[1] <= sid_buffer[2];
                    sid_buffer[2] <= sid_buffer[3];
                    sid_valid[1]  <= sid_valid[2];
                    sid_valid[2]  <= sid_valid[3];
                    sid_valid[3]  <= 1'b0;
                end
                4'b0100: begin
                    sid_buffer[2] <= sid_buffer[3];
                    sid_valid[2]  <= sid_valid[3];
                    sid_valid[3]  <= 1'b0;
                end
                4'b1000: begin
                    sid_valid[3] <= 1'b0;
                end
                default: begin
                end
            endcase
        end

        if (push_fire) begin
            if (clear_fire) begin
                // The queue is compacted by the clear above, so append at
                // occupancy-1. Nonblocking assignment ordering intentionally
                // lets this write replace the vacated tail entry.
                case (occupancy)
                    3'd1: begin sid_buffer[0] <= push_sid; sid_valid[0] <= 1'b1; end
                    3'd2: begin sid_buffer[1] <= push_sid; sid_valid[1] <= 1'b1; end
                    3'd3: begin sid_buffer[2] <= push_sid; sid_valid[2] <= 1'b1; end
                    default: begin sid_buffer[3] <= push_sid; sid_valid[3] <= 1'b1; end
                endcase
            end else begin
                case (occupancy)
                    3'd0: begin sid_buffer[0] <= push_sid; sid_valid[0] <= 1'b1; end
                    3'd1: begin sid_buffer[1] <= push_sid; sid_valid[1] <= 1'b1; end
                    3'd2: begin sid_buffer[2] <= push_sid; sid_valid[2] <= 1'b1; end
                    3'd3: begin sid_buffer[3] <= push_sid; sid_valid[3] <= 1'b1; end
                    default: begin end
                endcase
            end
        end
    end
end

function [2:0] priority_select;
    input [2:0] request;
    begin
        casez (request)
            3'b??1: priority_select = 3'b001;
            3'b?10: priority_select = 3'b010;
            3'b100: priority_select = 3'b100;
            default: priority_select = 3'b000;
        endcase
    end
endfunction

function sid_present;
    input [7:0] sid;
    begin
        sid_present = (sid_valid[0] && sid_buffer[0] == sid) ||
                      (sid_valid[1] && sid_buffer[1] == sid) ||
                      (sid_valid[2] && sid_buffer[2] == sid) ||
                      (sid_valid[3] && sid_buffer[3] == sid);
    end
endfunction

function [3:0] find_first;
    input [7:0] sid;
    begin
        if (sid_valid[0] && sid_buffer[0] == sid)
            find_first = 4'b0001;
        else if (sid_valid[1] && sid_buffer[1] == sid)
            find_first = 4'b0010;
        else if (sid_valid[2] && sid_buffer[2] == sid)
            find_first = 4'b0100;
        else if (sid_valid[3] && sid_buffer[3] == sid)
            find_first = 4'b1000;
        else
            find_first = 4'b0000;
    end
endfunction

endmodule
