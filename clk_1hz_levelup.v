module clk_1hz_levelup #(
    parameter integer DIV_COUNT = 125_000_000
) (
    input clk_in,
    input rst,
    output reg ce_out
);
    // Single-cycle synchronous clock enable generator (keeps sys_clk on global BUFG)
    reg [26:0] cnt;

    always @(posedge clk_in) begin
        if (rst) begin
            cnt    <= 27'd0;
            ce_out <= 1'b0;
        end else if (cnt == DIV_COUNT - 1) begin
            cnt    <= 27'd0;
            ce_out <= 1'b1;
        end else begin
            cnt    <= cnt + 27'd1;
            ce_out <= 1'b0;
        end
    end
endmodule
