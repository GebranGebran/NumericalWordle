module vga_controller(
    input      clk,
    output reg hsync,
    output reg vsync,
    output reg [9:0] x,
    output reg [9:0] y,
    output reg visible
);

    reg [9:0] h_count = 0;
    reg [9:0] v_count = 0;

    always @(posedge clk) begin
        if (h_count == 799) begin
            h_count <= 0;
            if (v_count == 524)
                v_count <= 0;
            else
                v_count <= v_count + 1;
        end else begin
            h_count <= h_count + 1;
        end

        x       <= h_count;
        y       <= v_count;
        visible <= (h_count < 640 && v_count < 480);
        hsync   <= ~((h_count >= 656) && (h_count < 752));
        vsync   <= ~((v_count >= 490) && (v_count < 492));
    end

endmodule
