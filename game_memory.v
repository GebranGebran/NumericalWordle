module game_memory(
    input          clk,
    input          reset,
    input          submit,
    input  [3:0]   g0, g1, g2, g3,
    input  [1:0]   c0, c1, c2, c3,
    output reg [2:0] row        = 0,
    output reg [3:0] display_row = 0,
    output reg       game_won   = 0,
    output reg       game_over  = 0,
    output reg [3:0] r0c0, r0c1, r0c2, r0c3,
    output reg [3:0] r1c0, r1c1, r1c2, r1c3,
    output reg [3:0] r2c0, r2c1, r2c2, r2c3,
    output reg [3:0] r3c0, r3c1, r3c2, r3c3,
    output reg [3:0] r4c0, r4c1, r4c2, r4c3,
    output reg [3:0] r5c0, r5c1, r5c2, r5c3
);

    wire all_green = (c0 == 2'b10) && (c1 == 2'b10) && (c2 == 2'b10) && (c3 == 2'b10);

    always @(posedge clk) begin
        if (reset) begin
            row         <= 0;
            display_row <= 0;
            game_won    <= 0;
            game_over   <= 0;
            r0c0 <= 0; r0c1 <= 0; r0c2 <= 0; r0c3 <= 0;
            r1c0 <= 0; r1c1 <= 0; r1c2 <= 0; r1c3 <= 0;
            r2c0 <= 0; r2c1 <= 0; r2c2 <= 0; r2c3 <= 0;
            r3c0 <= 0; r3c1 <= 0; r3c2 <= 0; r3c3 <= 0;
            r4c0 <= 0; r4c1 <= 0; r4c2 <= 0; r4c3 <= 0;
            r5c0 <= 0; r5c1 <= 0; r5c2 <= 0; r5c3 <= 0;
        end else if (submit && !game_won && !game_over) begin
            case (row)
                0: begin r0c0 <= g0; r0c1 <= g1; r0c2 <= g2; r0c3 <= g3; end
                1: begin r1c0 <= g0; r1c1 <= g1; r1c2 <= g2; r1c3 <= g3; end
                2: begin r2c0 <= g0; r2c1 <= g1; r2c2 <= g2; r2c3 <= g3; end
                3: begin r3c0 <= g0; r3c1 <= g1; r3c2 <= g2; r3c3 <= g3; end
                4: begin r4c0 <= g0; r4c1 <= g1; r4c2 <= g2; r4c3 <= g3; end
                5: begin r5c0 <= g0; r5c1 <= g1; r5c2 <= g2; r5c3 <= g3; end
            endcase

            if (all_green) begin
                game_won    <= 1;
                display_row <= row + 1;
            end else if (row == 5) begin
                game_over   <= 1;
                display_row <= 6;
            end else begin
                row         <= row + 1;
                display_row <= row + 1;
            end
        end
    end

endmodule
