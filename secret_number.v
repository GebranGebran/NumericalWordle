module secret_number(
    input          clk,
    input          reset,
    output reg [3:0] s0, s1, s2, s3,
    output reg [5:0] digit_sum,
    output reg       ready
);

    reg  [15:0] lfsr = 16'hACE1;
    wire        feedback  = lfsr[15] ^ lfsr[14] ^ lfsr[12] ^ lfsr[3];
    wire [3:0]  candidate = lfsr[3:0] % 10;

    always @(posedge clk)
        lfsr <= {lfsr[14:0], feedback};

    reg [3:0] state = 0;

    always @(posedge clk) begin
        ready <= 0;

        if (reset) begin
            state     <= 4'd1;
            s0        <= 0;
            s1        <= 1;
            s2        <= 2;
            s3        <= 3;
            digit_sum <= 6;
        end else begin
            case (state)
                4'd1: begin
                    s0    <= candidate;
                    state <= 4'd2;
                end
                4'd2: begin
                    if (candidate != s0) begin
                        s1    <= candidate;
                        state <= 4'd3;
                    end
                end
                4'd3: begin
                    if (candidate != s0 && candidate != s1) begin
                        s2    <= candidate;
                        state <= 4'd4;
                    end
                end
                4'd4: begin
                    if (candidate != s0 && candidate != s1 && candidate != s2) begin
                        s3    <= candidate;
                        state <= 4'd5;
                    end
                end
                4'd5: begin
                    digit_sum <= s0 + s1 + s2 + s3;
                    state     <= 4'd6;
                end
                4'd6: begin
                    ready <= 1;
                    state <= 4'd7;
                end
                default: state <= 4'd7;
            endcase
        end
    end

endmodule
