module clock_divider(
    input  clk_in,
    output reg clk_out = 0
);

    always @(posedge clk_in)
        clk_out <= ~clk_out;

endmodule
