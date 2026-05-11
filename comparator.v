module comparator(
    input  [3:0] g0, g1, g2, g3,
    input  [3:0] s0, s1, s2, s3,
    output reg [1:0] c0, c1, c2, c3
);

    reg s0_used, s1_used, s2_used, s3_used;

    always @(*) begin
        c0 = 2'b11; c1 = 2'b11; c2 = 2'b11; c3 = 2'b11;
        s0_used = 0; s1_used = 0; s2_used = 0; s3_used = 0;

        if (g0 == s0) begin c0 = 2'b10; s0_used = 1; end
        if (g1 == s1) begin c1 = 2'b10; s1_used = 1; end
        if (g2 == s2) begin c2 = 2'b10; s2_used = 1; end
        if (g3 == s3) begin c3 = 2'b10; s3_used = 1; end

        if (c0 != 2'b10) begin
            if      (!s0_used && g0 == s0) begin c0 = 2'b01; s0_used = 1; end
            else if (!s1_used && g0 == s1) begin c0 = 2'b01; s1_used = 1; end
            else if (!s2_used && g0 == s2) begin c0 = 2'b01; s2_used = 1; end
            else if (!s3_used && g0 == s3) begin c0 = 2'b01; s3_used = 1; end
        end

        if (c1 != 2'b10) begin
            if      (!s0_used && g1 == s0) begin c1 = 2'b01; s0_used = 1; end
            else if (!s1_used && g1 == s1) begin c1 = 2'b01; s1_used = 1; end
            else if (!s2_used && g1 == s2) begin c1 = 2'b01; s2_used = 1; end
            else if (!s3_used && g1 == s3) begin c1 = 2'b01; s3_used = 1; end
        end

        if (c2 != 2'b10) begin
            if      (!s0_used && g2 == s0) begin c2 = 2'b01; s0_used = 1; end
            else if (!s1_used && g2 == s1) begin c2 = 2'b01; s1_used = 1; end
            else if (!s2_used && g2 == s2) begin c2 = 2'b01; s2_used = 1; end
            else if (!s3_used && g2 == s3) begin c2 = 2'b01; s3_used = 1; end
        end

        if (c3 != 2'b10) begin
            if      (!s0_used && g3 == s0) begin c3 = 2'b01; s0_used = 1; end
            else if (!s1_used && g3 == s1) begin c3 = 2'b01; s1_used = 1; end
            else if (!s2_used && g3 == s2) begin c3 = 2'b01; s2_used = 1; end
            else if (!s3_used && g3 == s3) begin c3 = 2'b01; s3_used = 1; end
        end
    end

endmodule
