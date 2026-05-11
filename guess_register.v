module guess_register(
    input          clk,
    input          confirm,
    input          reset,
    input          submit,
    input          move_cursor,
    input          game_won,
    input  [3:0]   digit,
    input  [1:0]   c0, c1, c2, c3,
    output reg [3:0] d0, d1, d2, d3,
    output reg [1:0] index,
    output reg       v0, v1, v2, v3,
    output reg       lock0, lock1, lock2, lock3
);

    always @(posedge clk) begin
        if (reset) begin
            index <= 0;
            d0 <= 0; d1 <= 0; d2 <= 0; d3 <= 0;
            v0 <= 0; v1 <= 0; v2 <= 0; v3 <= 0;
            lock0 <= 0; lock1 <= 0; lock2 <= 0; lock3 <= 0;

        end else if (submit && !game_won) begin
            if (c0 == 2'b10 && c1 == 2'b10 && c2 == 2'b10 && c3 == 2'b10) begin
                lock0 <= 0; lock1 <= 0; lock2 <= 0; lock3 <= 0;
                d0 <= 0; d1 <= 0; d2 <= 0; d3 <= 0;
                v0 <= 0; v1 <= 0; v2 <= 0; v3 <= 0;
                index <= 0;
            end else begin
                lock0 <= (c0 == 2'b10); lock1 <= (c1 == 2'b10);
                lock2 <= (c2 == 2'b10); lock3 <= (c3 == 2'b10);
                if (c0 == 2'b10) begin d0 <= d0; v0 <= 1; end else begin d0 <= 0; v0 <= 0; end
                if (c1 == 2'b10) begin d1 <= d1; v1 <= 1; end else begin d1 <= 0; v1 <= 0; end
                if (c2 == 2'b10) begin d2 <= d2; v2 <= 1; end else begin d2 <= 0; v2 <= 0; end
                if (c3 == 2'b10) begin d3 <= d3; v3 <= 1; end else begin d3 <= 0; v3 <= 0; end
                if      (c0 != 2'b10) index <= 0;
                else if (c1 != 2'b10) index <= 1;
                else if (c2 != 2'b10) index <= 2;
                else if (c3 != 2'b10) index <= 3;
                else                  index <= 0;
            end

        end else if (move_cursor && !game_won) begin
            case (index)
                2'd0: begin
                    if      (!lock1) index <= 1;
                    else if (!lock2) index <= 2;
                    else if (!lock3) index <= 3;
                    else             index <= 0;
                end
                2'd1: begin
                    if      (!lock2) index <= 2;
                    else if (!lock3) index <= 3;
                    else if (!lock0) index <= 0;
                    else             index <= 1;
                end
                2'd2: begin
                    if      (!lock3) index <= 3;
                    else if (!lock0) index <= 0;
                    else if (!lock1) index <= 1;
                    else             index <= 2;
                end
                2'd3: begin
                    if      (!lock0) index <= 0;
                    else if (!lock1) index <= 1;
                    else if (!lock2) index <= 2;
                    else             index <= 3;
                end
            endcase

        end else if (confirm && !game_won) begin
            case (index)
                2'd0: if (!lock0) begin
                    d0 <= digit; v0 <= 1;
                    if      (!lock1) index <= 1;
                    else if (!lock2) index <= 2;
                    else if (!lock3) index <= 3;
                    else             index <= 0;
                end
                2'd1: if (!lock1) begin
                    d1 <= digit; v1 <= 1;
                    if      (!lock2) index <= 2;
                    else if (!lock3) index <= 3;
                    else if (!lock0) index <= 0;
                    else             index <= 1;
                end
                2'd2: if (!lock2) begin
                    d2 <= digit; v2 <= 1;
                    if      (!lock3) index <= 3;
                    else if (!lock0) index <= 0;
                    else if (!lock1) index <= 1;
                    else             index <= 2;
                end
                2'd3: if (!lock3) begin
                    d3 <= digit; v3 <= 1;
                    if      (!lock0) index <= 0;
                    else if (!lock1) index <= 1;
                    else if (!lock2) index <= 2;
                    else             index <= 3;
                end
            endcase
        end
    end

endmodule
