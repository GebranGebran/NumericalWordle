module digit_drawer(
    input      [3:0]  digit,
    input      [9:0]  x, y,
    input      [9:0]  x0, y0,
    output reg        pixel_on
);

    wire [6:0] seg;
    hex_decoder hd(.val(digit), .seg(seg));

    wire        inside_tile = (x >= x0 && x < x0 + 65 && y >= y0 && y < y0 + 48);
    wire [9:0]  dx = x - x0;
    wire [9:0]  dy = y - y0;
    wire [9:0]  sx = dx - 8;
    wire [9:0]  sy = dy - 5;

    always @(*) begin
        pixel_on = 0;
        if (inside_tile) begin
            if (!seg[0] && sy >= 4  && sy < 8  && sx >= 14 && sx < 42) pixel_on = 1;
            if (!seg[6] && sy >= 19 && sy < 23 && sx >= 14 && sx < 42) pixel_on = 1;
            if (!seg[3] && sy >= 34 && sy < 38 && sx >= 14 && sx < 42) pixel_on = 1;
            if (!seg[5] && sx >= 10 && sx < 14 && sy >= 8  && sy < 19) pixel_on = 1;
            if (!seg[4] && sx >= 10 && sx < 14 && sy >= 23 && sy < 34) pixel_on = 1;
            if (!seg[1] && sx >= 42 && sx < 46 && sy >= 8  && sy < 19) pixel_on = 1;
            if (!seg[2] && sx >= 42 && sx < 46 && sy >= 23 && sy < 34) pixel_on = 1;
        end
    end

endmodule
