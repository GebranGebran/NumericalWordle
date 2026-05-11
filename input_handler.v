module input_handler(
    input          clk,
    input  [3:0]   key,
    output reg     inc,
    output reg     confirm,
    output reg     submit,
    output reg     move_cursor,
    output reg     reset
);

    parameter LONG_PRESS = 24'd12_500_000;

    reg [3:0]  key_d1;
    reg [3:0]  key_d2;
    reg [23:0] hold_cnt;
    reg        long_fired;

    always @(posedge clk) begin
        key_d1 <= key;
        key_d2 <= key_d1;

        inc         <= 0;
        confirm     <= 0;
        submit      <= 0;
        move_cursor <= 0;
        reset       <= 0;

        if (key_d1[0] == 0) begin
            if (hold_cnt < LONG_PRESS) begin
                hold_cnt <= hold_cnt + 1;
            end else if (!long_fired) begin
                confirm    <= 1;
                long_fired <= 1;
            end
        end else begin
            if (hold_cnt > 0 && !long_fired)
                inc <= 1;
            hold_cnt   <= 0;
            long_fired <= 0;
        end

        if (key_d2[1] == 1 && key_d1[1] == 0) move_cursor <= 1;
        if (key_d2[2] == 1 && key_d1[2] == 0) submit      <= 1;
        if (key_d2[3] == 1 && key_d1[3] == 0) reset       <= 1;
    end

endmodule
