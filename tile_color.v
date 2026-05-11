module tile_color(
    input            visible,
    input  [9:0]     x, y,
    input  [9:0]     x0, y0,
    input  [1:0]     state,
    output reg [9:0] R,
    output reg [9:0] G,
    output reg [9:0] B
);

    always @(*) begin
        R = 0; G = 0; B = 0;

        if (visible && x >= x0 && x < x0 + 65 && y >= y0 && y < y0 + 48) begin
            case (state)
                2'b00: begin R = 10'h3FF; G = 10'h3FF; B = 10'h3FF; end
                2'b01: begin R = 10'h3FF; G = 10'h300; B = 10'h000; end
                2'b10: begin R = 10'h14C; G = 10'h230; B = 10'h138; end
                2'b11: begin R = 10'h100; G = 10'h100; B = 10'h100; end
            endcase
        end
    end

endmodule
