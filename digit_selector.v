module digit_selector(
    input          clk,
    input          inc,
    input          confirm,
    input          reset,
    input          submit,
    output reg [3:0] digit = 0
);

    always @(posedge clk) begin
        if (reset || submit || confirm)
            digit <= 0;
        else if (inc) begin
            if (digit == 9)
                digit <= 0;
            else
                digit <= digit + 1;
        end
    end

endmodule
