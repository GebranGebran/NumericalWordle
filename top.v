module top(
 input CLOCK_50,
 input [3:0] KEY,

 output [6:0] HEX0,
 output [6:0] HEX1,
 output [6:0] HEX2,
 output [6:0] HEX3,
 output [6:0] HEX4,
 output [6:0] HEX5,
 output [6:0] HEX6,
 output [6:0] HEX7,

 output [9:0] VGA_R,
 output [9:0] VGA_G,
 output [9:0] VGA_B,
 output VGA_HS,
 output VGA_VS,
 output VGA_BLANK,
 output VGA_SYNC,
 output VGA_CLK,

 output [17:0] LEDR
);
parameter PAL_BG_R = 10'h0C0; parameter PAL_BG_G = 10'h0D8; parameter PAL_BG_B = 10'h13C;
parameter PAL_MID_R = 10'h2B0; parameter PAL_MID_G = 10'h2E8; parameter PAL_MID_B = 10'h310;
parameter PAL_LIGHT_R = 10'h384; parameter PAL_LIGHT_G = 10'h364; parameter PAL_LIGHT_B = 10'h2F0;
parameter PAL_DARK_R = 10'h0FC; parameter PAL_DARK_G = 10'h03C; parameter PAL_DARK_B = 10'h034;
parameter COL_GREEN_R = 10'h14C; parameter COL_GREEN_G = 10'h230; parameter COL_GREEN_B = 10'h138;
parameter PAL_DARK_F = 10'h0C0; parameter PAL_DARK_FF = 10'h0D8; parameter PAL_DARK_FFF = 10'h13C;
parameter COL_YELLOW_R= 10'h2D8; parameter COL_YELLOW_G= 10'h27C; parameter COL_YELLOW_B= 10'h0EC;
parameter COL_GREY_R = 10'h0E8; parameter COL_GREY_G = 10'h0E8; parameter COL_GREY_B = 10'h0F0;
parameter COL_WHITE_R = 10'h384; parameter COL_WHITE_G = 10'h364; parameter COL_WHITE_B = 10'h2F0;
reg clk25 = 0;
always @(posedge CLOCK_50) clk25 <= ~clk25;
assign VGA_BLANK = 1'b1; assign VGA_SYNC = 1'b0; assign VGA_CLK = clk25;
reg [7:0] por_cnt = 0; reg por_done = 0;
always @(posedge clk25) begin
 if (!por_done) begin
 if (por_cnt == 8'd255) por_done <= 1; else por_cnt <= por_cnt + 1;
 end
end
wire por_reset = !por_done;
wire inc, confirm, submit, key_reset, move_cursor;
input_handler input_unit(.clk(clk25),.key(KEY),.inc(inc),.confirm(confirm),.submit(submit),.move_cursor(move_cursor),.reset(key_reset));
wire sys_reset = key_reset | por_reset;
reg [1:0] game_state = 0;
reg [24:0] trans_cnt = 0;
parameter TRANS_MAX = 25'd15_000_000;
always @(posedge clk25) begin
 if (por_reset) begin game_state<=0; trans_cnt<=0; end
 else case(game_state)
 2'd0: if (key_reset) begin game_state<=1; trans_cnt<=0; end
 2'd1: if (trans_cnt>=TRANS_MAX) begin game_state<=2; trans_cnt<=0; end else trans_cnt<=trans_cnt+1;
 2'd2: if (key_reset) begin game_state<=0; trans_cnt<=0; end
 default: game_state<=0;
 endcase
end
wire in_start=(game_state==0), in_transition=(game_state==1), in_game=(game_state==2);
wire game_reset = sys_reset | in_start | in_transition;
wire [9:0] x, y; wire visible;
vga_controller vga0(.clk(clk25),.hsync(VGA_HS),.vsync(VGA_VS),.x(x),.y(y),.visible(visible));
wire [3:0] s0,s1,s2,s3; wire [5:0] digit_sum; wire secret_ready;
secret_number secret_unit(.clk(clk25),.reset(game_reset),.s0(s0),.s1(s1),.s2(s2),.s3(s3),.digit_sum(digit_sum),.ready(secret_ready));
wire [3:0] current_digit;
digit_selector digit_unit(.clk(clk25),.inc(inc),.confirm(confirm),.reset(game_reset),.submit(submit),.digit(current_digit));
wire [3:0] g0,g1,g2,g3;
wire [1:0] cg0_col,cg1_col,cg2_col,cg3_col;
comparator comp_cg(.g0(g0),.g1(g1),.g2(g2),.g3(g3),.s0(s0),.s1(s1),.s2(s2),.s3(s3),.c0(cg0_col),.c1(cg1_col),.c2(cg2_col),.c3(cg3_col));

wire [1:0] index; wire gv0,gv1,gv2,gv3; wire lock0,lock1,lock2,lock3;
wire game_won, game_over;
guess_register guess_unit(.clk(clk25),.confirm(confirm),.reset(game_reset),.submit(submit),.move_cursor(move_cursor),.game_won(game_won),.digit(current_digit),.c0(cg0_col),.c1(cg1_col),.c2(cg2_col),.c3(cg3_col),.d0(g0),.d1(g1),.d2(g2),.d3(g3),.index(index),.v0(gv0),.v1(gv1),.v2(gv2),.v3(gv3),.lock0(lock0),.lock1(lock1),.lock2(lock2),.lock3(lock3));
wire [2:0] current_row; wire [3:0] display_row;
wire [3:0] r0c0,r0c1,r0c2,r0c3,r1c0,r1c1,r1c2,r1c3,r2c0,r2c1,r2c2,r2c3;
wire [3:0] r3c0,r3c1,r3c2,r3c3,r4c0,r4c1,r4c2,r4c3,r5c0,r5c1,r5c2,r5c3;
game_memory mem_unit(.clk(clk25),.reset(game_reset),.submit(submit),.g0(g0),.g1(g1),.g2(g2),.g3(g3),.c0(cg0_col),.c1(cg1_col),.c2(cg2_col),.c3(cg3_col),.row(current_row),.display_row(display_row),.game_won(game_won),.game_over(game_over),.r0c0(r0c0),.r0c1(r0c1),.r0c2(r0c2),.r0c3(r0c3),.r1c0(r1c0),.r1c1(r1c1),.r1c2(r1c2),.r1c3(r1c3),.r2c0(r2c0),.r2c1(r2c1),.r2c2(r2c2),.r2c3(r2c3),.r3c0(r3c0),.r3c1(r3c1),.r3c2(r3c2),.r3c3(r3c3),.r4c0(r4c0),.r4c1(r4c1),.r4c2(r4c2),.r4c3(r4c3),.r5c0(r5c0),.r5c1(r5c1),.r5c2(r5c2),.r5c3(r5c3));
wire [1:0] r0c0_col,r0c1_col,r0c2_col,r0c3_col,r1c0_col,r1c1_col,r1c2_col,r1c3_col;
wire [1:0] r2c0_col,r2c1_col,r2c2_col,r2c3_col,r3c0_col,r3c1_col,r3c2_col,r3c3_col;
wire [1:0] r4c0_col,r4c1_col,r4c2_col,r4c3_col,r5c0_col,r5c1_col,r5c2_col,r5c3_col;
comparator comp_r0(.g0(r0c0),.g1(r0c1),.g2(r0c2),.g3(r0c3),.s0(s0),.s1(s1),.s2(s2),.s3(s3),.c0(r0c0_col),.c1(r0c1_col),.c2(r0c2_col),.c3(r0c3_col));
comparator comp_r1(.g0(r1c0),.g1(r1c1),.g2(r1c2),.g3(r1c3),.s0(s0),.s1(s1),.s2(s2),.s3(s3),.c0(r1c0_col),.c1(r1c1_col),.c2(r1c2_col),.c3(r1c3_col));
comparator comp_r2(.g0(r2c0),.g1(r2c1),.g2(r2c2),.g3(r2c3),.s0(s0),.s1(s1),.s2(s2),.s3(s3),.c0(r2c0_col),.c1(r2c1_col),.c2(r2c2_col),.c3(r2c3_col));
comparator comp_r3(.g0(r3c0),.g1(r3c1),.g2(r3c2),.g3(r3c3),.s0(s0),.s1(s1),.s2(s2),.s3(s3),.c0(r3c0_col),.c1(r3c1_col),.c2(r3c2_col),.c3(r3c3_col));
comparator comp_r4(.g0(r4c0),.g1(r4c1),.g2(r4c2),.g3(r4c3),.s0(s0),.s1(s1),.s2(s2),.s3(s3),.c0(r4c0_col),.c1(r4c1_col),.c2(r4c2_col),.c3(r4c3_col));
comparator comp_r5(.g0(r5c0),.g1(r5c1),.g2(r5c2),.g3(r5c3),.s0(s0),.s1(s1),.s2(s2),.s3(s3),.c0(r5c0_col),.c1(r5c1_col),.c2(r5c2_col),.c3(r5c3_col));
wire [1:0] r0c0_g=(display_row>0)?r0c0_col:2'b00; wire [1:0] r0c1_g=(display_row>0)?r0c1_col:2'b00;
wire [1:0] r0c2_g=(display_row>0)?r0c2_col:2'b00; wire [1:0] r0c3_g=(display_row>0)?r0c3_col:2'b00;
wire [1:0] r1c0_g=(display_row>1)?r1c0_col:2'b00; wire [1:0] r1c1_g=(display_row>1)?r1c1_col:2'b00;
wire [1:0] r1c2_g=(display_row>1)?r1c2_col:2'b00; wire [1:0] r1c3_g=(display_row>1)?r1c3_col:2'b00;
wire [1:0] r2c0_g=(display_row>2)?r2c0_col:2'b00; wire [1:0] r2c1_g=(display_row>2)?r2c1_col:2'b00;
wire [1:0] r2c2_g=(display_row>2)?r2c2_col:2'b00; wire [1:0] r2c3_g=(display_row>2)?r2c3_col:2'b00;
wire [1:0] r3c0_g=(display_row>3)?r3c0_col:2'b00; wire [1:0] r3c1_g=(display_row>3)?r3c1_col:2'b00;
wire [1:0] r3c2_g=(display_row>3)?r3c2_col:2'b00; wire [1:0] r3c3_g=(display_row>3)?r3c3_col:2'b00;
wire [1:0] r4c0_g=(display_row>4)?r4c0_col:2'b00; wire [1:0] r4c1_g=(display_row>4)?r4c1_col:2'b00;
wire [1:0] r4c2_g=(display_row>4)?r4c2_col:2'b00; wire [1:0] r4c3_g=(display_row>4)?r4c3_col:2'b00;
wire [1:0] r5c0_g=(display_row>5)?r5c0_col:2'b00; wire [1:0] r5c1_g=(display_row>5)?r5c1_col:2'b00;
wire [1:0] r5c2_g=(display_row>5)?r5c2_col:2'b00; wire [1:0] r5c3_g=(display_row>5)?r5c3_col:2'b00;
reg [3:0] tries = 6;
always @(posedge clk25) begin
 if (game_reset) tries <= 6; else if (submit && tries>0) tries <= tries-1;
end
hex_decoder hex0_unit(.val(current_digit),.seg(HEX0));
assign HEX1=7'b1111111; assign HEX2=7'b1111111; assign HEX3=7'b1111111;
wire [3:0] sum_tens=digit_sum/10; wire [3:0] sum_units=digit_sum%10;
hex_decoder hex4_unit(.val(sum_units),.seg(HEX4));
hex_decoder hex5_unit(.val(sum_tens),.seg(HEX5));
assign HEX6=7'b1111111; assign HEX7=7'b1111111;
assign LEDR[5:0]=(tries==6)?6'b111111:(tries==5)?6'b011111:(tries==4)?6'b001111:(tries==3)?6'b000111:(tries==2)?6'b000011:(tries==1)?6'b000001:6'b000000;
assign LEDR[17:6]=12'b0;
parameter TILE_W=65,TILE_H=48,X0=185,Y0=46,STEP_X=77,STEP_Y=58;
wire [9:0] r0R0,r0G0,r0B0,r0R1,r0G1,r0B1,r0R2,r0G2,r0B2,r0R3,r0G3,r0B3;
wire [9:0] r1R0,r1G0,r1B0,r1R1,r1G1,r1B1,r1R2,r1G2,r1B2,r1R3,r1G3,r1B3;
wire [9:0] r2R0,r2G0,r2B0,r2R1,r2G1,r2B1,r2R2,r2G2,r2B2,r2R3,r2G3,r2B3;
wire [9:0] r3R0,r3G0,r3B0,r3R1,r3G1,r3B1,r3R2,r3G2,r3B2,r3R3,r3G3,r3B3;
wire [9:0] r4R0,r4G0,r4B0,r4R1,r4G1,r4B1,r4R2,r4G2,r4B2,r4R3,r4G3,r4B3;
wire [9:0] r5R0,r5G0,r5B0,r5R1,r5G1,r5B1,r5R2,r5G2,r5B2,r5R3,r5G3,r5B3;
tile_color t00(visible,x,y,X0,Y0,r0c0_g,r0R0,r0G0,r0B0); tile_color t01(visible,x,y,X0+STEP_X,Y0,r0c1_g,r0R1,r0G1,r0B1);
tile_color t02(visible,x,y,X0+(2*STEP_X),Y0,r0c2_g,r0R2,r0G2,r0B2); tile_color t03(visible,x,y,X0+(3*STEP_X),Y0,r0c3_g,r0R3,r0G3,r0B3);
tile_color t10(visible,x,y,X0,Y0+STEP_Y,r1c0_g,r1R0,r1G0,r1B0); tile_color t11(visible,x,y,X0+STEP_X,Y0+STEP_Y,r1c1_g,r1R1,r1G1,r1B1);
tile_color t12(visible,x,y,X0+(2*STEP_X),Y0+STEP_Y,r1c2_g,r1R2,r1G2,r1B2); tile_color t13(visible,x,y,X0+(3*STEP_X),Y0+STEP_Y,r1c3_g,r1R3,r1G3,r1B3);
tile_color t20(visible,x,y,X0,Y0+(2*STEP_Y),r2c0_g,r2R0,r2G0,r2B0); tile_color t21(visible,x,y,X0+STEP_X,Y0+(2*STEP_Y),r2c1_g,r2R1,r2G1,r2B1);
tile_color t22(visible,x,y,X0+(2*STEP_X),Y0+(2*STEP_Y),r2c2_g,r2R2,r2G2,r2B2); tile_color t23(visible,x,y,X0+(3*STEP_X),Y0+(2*STEP_Y),r2c3_g,r2R3,r2G3,r2B3);
tile_color t30(visible,x,y,X0,Y0+(3*STEP_Y),r3c0_g,r3R0,r3G0,r3B0); tile_color t31(visible,x,y,X0+STEP_X,Y0+(3*STEP_Y),r3c1_g,r3R1,r3G1,r3B1);
tile_color t32(visible,x,y,X0+(2*STEP_X),Y0+(3*STEP_Y),r3c2_g,r3R2,r3G2,r3B2); tile_color t33(visible,x,y,X0+(3*STEP_X),Y0+(3*STEP_Y),r3c3_g,r3R3,r3G3,r3B3);
tile_color t40(visible,x,y,X0,Y0+(4*STEP_Y),r4c0_g,r4R0,r4G0,r4B0); tile_color t41(visible,x,y,X0+STEP_X,Y0+(4*STEP_Y),r4c1_g,r4R1,r4G1,r4B1);
tile_color t42(visible,x,y,X0+(2*STEP_X),Y0+(4*STEP_Y),r4c2_g,r4R2,r4G2,r4B2); tile_color t43(visible,x,y,X0+(3*STEP_X),Y0+(4*STEP_Y),r4c3_g,r4R3,r4G3,r4B3);
tile_color t50(visible,x,y,X0,Y0+(5*STEP_Y),r5c0_g,r5R0,r5G0,r5B0); tile_color t51(visible,x,y,X0+STEP_X,Y0+(5*STEP_Y),r5c1_g,r5R1,r5G1,r5B1);
tile_color t52(visible,x,y,X0+(2*STEP_X),Y0+(5*STEP_Y),r5c2_g,r5R2,r5G2,r5B2); tile_color t53(visible,x,y,X0+(3*STEP_X),Y0+(5*STEP_Y),r5c3_g,r5R3,r5G3,r5B3);
wire r0p0,r0p1,r0p2,r0p3,r1p0,r1p1,r1p2,r1p3,r2p0,r2p1,r2p2,r2p3;
wire r3p0,r3p1,r3p2,r3p3,r4p0,r4p1,r4p2,r4p3,r5p0,r5p1,r5p2,r5p3;
digit_drawer r0c0_draw(.digit(r0c0),.x(x),.y(y),.x0(X0),.y0(Y0),.pixel_on(r0p0));
digit_drawer r0c1_draw(.digit(r0c1),.x(x),.y(y),.x0(X0+STEP_X),.y0(Y0),.pixel_on(r0p1));
digit_drawer r0c2_draw(.digit(r0c2),.x(x),.y(y),.x0(X0+(2*STEP_X)),.y0(Y0),.pixel_on(r0p2));
digit_drawer r0c3_draw(.digit(r0c3),.x(x),.y(y),.x0(X0+(3*STEP_X)),.y0(Y0),.pixel_on(r0p3));
digit_drawer r1c0_draw(.digit(r1c0),.x(x),.y(y),.x0(X0),.y0(Y0+STEP_Y),.pixel_on(r1p0));
digit_drawer r1c1_draw(.digit(r1c1),.x(x),.y(y),.x0(X0+STEP_X),.y0(Y0+STEP_Y),.pixel_on(r1p1));
digit_drawer r1c2_draw(.digit(r1c2),.x(x),.y(y),.x0(X0+(2*STEP_X)),.y0(Y0+STEP_Y),.pixel_on(r1p2));
digit_drawer r1c3_draw(.digit(r1c3),.x(x),.y(y),.x0(X0+(3*STEP_X)),.y0(Y0+STEP_Y),.pixel_on(r1p3));
digit_drawer r2c0_draw(.digit(r2c0),.x(x),.y(y),.x0(X0),.y0(Y0+(2*STEP_Y)),.pixel_on(r2p0));
digit_drawer r2c1_draw(.digit(r2c1),.x(x),.y(y),.x0(X0+STEP_X),.y0(Y0+(2*STEP_Y)),.pixel_on(r2p1));
digit_drawer r2c2_draw(.digit(r2c2),.x(x),.y(y),.x0(X0+(2*STEP_X)),.y0(Y0+(2*STEP_Y)),.pixel_on(r2p2));
digit_drawer r2c3_draw(.digit(r2c3),.x(x),.y(y),.x0(X0+(3*STEP_X)),.y0(Y0+(2*STEP_Y)),.pixel_on(r2p3));
digit_drawer r3c0_draw(.digit(r3c0),.x(x),.y(y),.x0(X0),.y0(Y0+(3*STEP_Y)),.pixel_on(r3p0));
digit_drawer r3c1_draw(.digit(r3c1),.x(x),.y(y),.x0(X0+STEP_X),.y0(Y0+(3*STEP_Y)),.pixel_on(r3p1));
digit_drawer r3c2_draw(.digit(r3c2),.x(x),.y(y),.x0(X0+(2*STEP_X)),.y0(Y0+(3*STEP_Y)),.pixel_on(r3p2));
digit_drawer r3c3_draw(.digit(r3c3),.x(x),.y(y),.x0(X0+(3*STEP_X)),.y0(Y0+(3*STEP_Y)),.pixel_on(r3p3));
digit_drawer r4c0_draw(.digit(r4c0),.x(x),.y(y),.x0(X0),.y0(Y0+(4*STEP_Y)),.pixel_on(r4p0));
digit_drawer r4c1_draw(.digit(r4c1),.x(x),.y(y),.x0(X0+STEP_X),.y0(Y0+(4*STEP_Y)),.pixel_on(r4p1));
digit_drawer r4c2_draw(.digit(r4c2),.x(x),.y(y),.x0(X0+(2*STEP_X)),.y0(Y0+(4*STEP_Y)),.pixel_on(r4p2));
digit_drawer r4c3_draw(.digit(r4c3),.x(x),.y(y),.x0(X0+(3*STEP_X)),.y0(Y0+(4*STEP_Y)),.pixel_on(r4p3));
digit_drawer r5c0_draw(.digit(r5c0),.x(x),.y(y),.x0(X0),.y0(Y0+(5*STEP_Y)),.pixel_on(r5p0));
digit_drawer r5c1_draw(.digit(r5c1),.x(x),.y(y),.x0(X0+STEP_X),.y0(Y0+(5*STEP_Y)),.pixel_on(r5p1));
digit_drawer r5c2_draw(.digit(r5c2),.x(x),.y(y),.x0(X0+(2*STEP_X)),.y0(Y0+(5*STEP_Y)),.pixel_on(r5p2));
digit_drawer r5c3_draw(.digit(r5c3),.x(x),.y(y),.x0(X0+(3*STEP_X)),.y0(Y0+(5*STEP_Y)),.pixel_on(r5p3));

wire [9:0] current_y=Y0+(current_row*STEP_Y);
wire cp0,cp1,cp2,cp3;
digit_drawer cur0(.digit(g0),.x(x),.y(y),.x0(X0),.y0(current_y),.pixel_on(cp0));
digit_drawer cur1(.digit(g1),.x(x),.y(y),.x0(X0+STEP_X),.y0(current_y),.pixel_on(cp1));
digit_drawer cur2(.digit(g2),.x(x),.y(y),.x0(X0+(2*STEP_X)),.y0(current_y),.pixel_on(cp2));
digit_drawer cur3(.digit(g3),.x(x),.y(y),.x0(X0+(3*STEP_X)),.y0(current_y),.pixel_on(cp3));

wire submitted_digit_pixels=
 ((display_row>0)?(r0p0|r0p1|r0p2|r0p3):1'b0)|((display_row>1)?(r1p0|r1p1|r1p2|r1p3):1'b0)|
 ((display_row>2)?(r2p0|r2p1|r2p2|r2p3):1'b0)|((display_row>3)?(r3p0|r3p1|r3p2|r3p3):1'b0)|
 ((display_row>4)?(r4p0|r4p1|r4p2|r4p3):1'b0)|((display_row>5)?(r5p0|r5p1|r5p2|r5p3):1'b0);
wire current_locked_digit_pixels=(lock0&cp0)|(lock1&cp1)|(lock2&cp2)|(lock3&cp3);
wire current_editable_digit_pixels=((gv0&!lock0)&cp0)|((gv1&!lock1)&cp1)|((gv2&!lock2)&cp2)|((gv3&!lock3)&cp3);
wire [9:0] cursor_x=X0+(index*STEP_X), cursor_yp=Y0+(current_row*STEP_Y);
wire cursor_pixel=visible&&in_game&&!game_won&&!game_over&&x>=cursor_x+24&&x<cursor_x+41&&y>=cursor_yp+TILE_H-5&&y<cursor_yp+TILE_H-2;
wire current_green_tile=visible&&in_game&&((lock0&&x>=X0&&x<X0+TILE_W&&y>=current_y&&y<current_y+TILE_H)||(lock1&&x>=X0+STEP_X&&x<X0+STEP_X+TILE_W&&y>=current_y&&y<current_y+TILE_H)||(lock2&&x>=X0+(2*STEP_X)&&x<X0+(2*STEP_X)+TILE_W&&y>=current_y&&y<current_y+TILE_H)||(lock3&&x>=X0+(3*STEP_X)&&x<X0+(3*STEP_X)+TILE_W&&y>=current_y&&y<current_y+TILE_H));
parameter SUM_BX=10'd208,SUM_BY=10'd430,SUM_BW=10'd224,SUM_BH=10'd44;
wire sum_box=visible&&in_game&&x>=SUM_BX&&x<SUM_BX+SUM_BW&&y>=SUM_BY&&y<SUM_BY+SUM_BH;
wire sum_box_border=sum_box&&(x<SUM_BX+2||x>=SUM_BX+SUM_BW-2||y<SUM_BY+2||y>=SUM_BY+SUM_BH-2);
parameter TX=SUM_BX+10, TY=SUM_BY+14;
wire px_S=(x>=TX&&x<TX+10&&y>=TY&&y<TY+2)||(x>=TX&&x<TX+2&&y>=TY+2&&y<TY+6)||(x>=TX&&x<TX+10&&y>=TY+6&&y<TY+8)||(x>=TX+8&&x<TX+10&&y>=TY+8&&y<TY+12)||(x>=TX&&x<TX+10&&y>=TY+12&&y<TY+14);
parameter UX=TX+12;
wire px_U=(x>=UX&&x<UX+2&&y>=TY&&y<TY+12)||(x>=UX+8&&x<UX+10&&y>=TY&&y<TY+12)||(x>=UX&&x<UX+10&&y>=TY+12&&y<TY+14);
parameter MX=TX+24;
wire px_M=(x>=MX&&x<MX+2&&y>=TY&&y<TY+14)||(x>=MX+8&&x<MX+10&&y>=TY&&y<TY+14)||(x>=MX+2&&x<MX+5&&y>=TY&&y<TY+5)||(x>=MX+5&&x<MX+8&&y>=TY&&y<TY+5);
parameter CX=TX+36;
wire px_colon=(x>=CX&&x<CX+2&&y>=TY+2&&y<TY+5)||(x>=CX&&x<CX+2&&y>=TY+9&&y<TY+12);
wire sum_label_pixels=visible&&in_game&&(px_S||px_U||px_M||px_colon);
wire sum_p_tens,sum_p_units;
digit_drawer sum_td(.digit(sum_tens),.x(x),.y(y),.x0(TX+42),.y0(SUM_BY),.pixel_on(sum_p_tens));
digit_drawer sum_ud(.digit(sum_units),.x(x),.y(y),.x0(TX+112),.y0(SUM_BY),.pixel_on(sum_p_units));
wire sum_digit_pixels=visible&&in_game&&(sum_p_tens||sum_p_units);
parameter TTY=10'd14, TTX=10'd259;
wire t_N=(x>=TTX&&x<TTX+3&&y>=TTY&&y<TTY+16)||(x>=TTX+7&&x<TTX+10&&y>=TTY&&y<TTY+16)||(x>=TTX+3&&x<TTX+5&&y>=TTY&&y<TTY+6)||(x>=TTX+5&&x<TTX+7&&y>=TTY+4&&y<TTY+10);
wire t_U=(x>=TTX+12&&x<TTX+15&&y>=TTY&&y<TTY+13)||(x>=TTX+19&&x<TTX+22&&y>=TTY&&y<TTY+13)||(x>=TTX+12&&x<TTX+22&&y>=TTY+13&&y<TTY+16);
wire t_M=(x>=TTX+24&&x<TTX+27&&y>=TTY&&y<TTY+16)||(x>=TTX+33&&x<TTX+36&&y>=TTY&&y<TTY+16)||(x>=TTX+27&&x<TTX+30&&y>=TTY&&y<TTY+7)||(x>=TTX+30&&x<TTX+33&&y>=TTY&&y<TTY+7);
wire t_W=(x>=TTX+38&&x<TTX+41&&y>=TTY&&y<TTY+16)||(x>=TTX+53&&x<TTX+56&&y>=TTY&&y<TTY+16)||(x>=TTX+41&&x<TTX+44&&y>=TTY+10&&y<TTY+16)||(x>=TTX+50&&x<TTX+53&&y>=TTY+10&&y<TTY+16)||(x>=TTX+44&&x<TTX+50&&y>=TTY+13&&y<TTY+16);
wire t_O=(x>=TTX+58&&x<TTX+68&&y>=TTY&&y<TTY+3)||(x>=TTX+58&&x<TTX+68&&y>=TTY+13&&y<TTY+16)||(x>=TTX+58&&x<TTX+61&&y>=TTY+3&&y<TTY+13)||(x>=TTX+65&&x<TTX+68&&y>=TTY+3&&y<TTY+13);
wire t_R=(x>=TTX+70&&x<TTX+73&&y>=TTY&&y<TTY+16)||(x>=TTX+73&&x<TTX+80&&y>=TTY&&y<TTY+3)||(x>=TTX+80&&x<TTX+83&&y>=TTY+3&&y<TTY+8)||(x>=TTX+73&&x<TTX+80&&y>=TTY+7&&y<TTY+10)||(x>=TTX+76&&x<TTX+83&&y>=TTY+10&&y<TTY+16);
wire t_D=(x>=TTX+85&&x<TTX+88&&y>=TTY&&y<TTY+16)||(x>=TTX+88&&x<TTX+95&&y>=TTY&&y<TTY+3)||(x>=TTX+88&&x<TTX+95&&y>=TTY+13&&y<TTY+16)||(x>=TTX+95&&x<TTX+98&&y>=TTY+3&&y<TTY+13);
wire t_L=(x>=TTX+100&&x<TTX+103&&y>=TTY&&y<TTY+16)||(x>=TTX+103&&x<TTX+110&&y>=TTY+13&&y<TTY+16);
wire t_E=(x>=TTX+112&&x<TTX+115&&y>=TTY&&y<TTY+16)||(x>=TTX+115&&x<TTX+122&&y>=TTY&&y<TTY+3)||(x>=TTX+115&&x<TTX+120&&y>=TTY+7&&y<TTY+10)||(x>=TTX+115&&x<TTX+122&&y>=TTY+13&&y<TTY+16);
wire title_pixel=visible&&(t_N||t_U||t_M||t_W||t_O||t_R||t_D||t_L||t_E);
parameter WIN_BX=10'd120,WIN_BY=10'd150,WIN_BW=10'd400,WIN_BH=10'd180;
wire win_box=game_won&&visible&&x>=WIN_BX&&x<WIN_BX+WIN_BW&&y>=WIN_BY&&y<WIN_BY+WIN_BH;
wire win_bdr=win_box&&(x<WIN_BX+4||x>=WIN_BX+WIN_BW-4||y<WIN_BY+4||y>=WIN_BY+WIN_BH-4);
wire conf_dot=win_box&&!win_bdr&&(((x%47==3)&&(y%31==7))||((x%53==11)&&(y%29==3))||((x%37==5)&&(y%41==13))||((x%61==17)&&(y%23==9))||((x%43==21)&&(y%37==11))||((x%29==7)&&(y%53==19))||((x%67==31)&&(y%19==5))||((x%31==13)&&(y%47==23))||((x%19==9)&&(y%61==29))||((x%71==37)&&(y%43==17))||((x%23==11)&&(y%59==17))||((x%41==19)&&(y%37==7))||((x%59==29)&&(y%43==21)));
wire [9:0] conf_R=((x%47==3)&&(y%31==7))?10'h3FF:((x%53==11)&&(y%29==3))?COL_YELLOW_R:((x%37==5)&&(y%41==13))?COL_GREEN_R:((x%61==17)&&(y%23==9))?PAL_MID_R:((x%43==21)&&(y%37==11))?10'h3FF:((x%29==7)&&(y%53==19))?COL_YELLOW_R:((x%67==31)&&(y%19==5))?PAL_LIGHT_R:((x%31==13)&&(y%47==23))?COL_GREEN_R:((x%19==9)&&(y%61==29))?10'h3FF:((x%71==37)&&(y%43==17))?COL_YELLOW_R:((x%23==11)&&(y%59==17))?PAL_MID_R:((x%41==19)&&(y%37==7))?10'h3FF:COL_GREEN_R;
wire [9:0] conf_G=((x%47==3)&&(y%31==7))?10'h000:((x%53==11)&&(y%29==3))?COL_YELLOW_G:((x%37==5)&&(y%41==13))?COL_GREEN_G:((x%61==17)&&(y%23==9))?PAL_MID_G:((x%43==21)&&(y%37==11))?10'h1FF:((x%29==7)&&(y%53==19))?COL_YELLOW_G:((x%67==31)&&(y%19==5))?PAL_LIGHT_G:((x%31==13)&&(y%47==23))?COL_GREEN_G:((x%19==9)&&(y%61==29))?10'h000:((x%71==37)&&(y%43==17))?COL_YELLOW_G:((x%23==11)&&(y%59==17))?PAL_MID_G:((x%41==19)&&(y%37==7))?10'h2FF:COL_GREEN_G;
wire [9:0] conf_B=((x%47==3)&&(y%31==7))?10'h000:((x%53==11)&&(y%29==3))?COL_YELLOW_B:((x%37==5)&&(y%41==13))?COL_GREEN_B:((x%61==17)&&(y%23==9))?PAL_MID_B:((x%43==21)&&(y%37==11))?10'h3FF:((x%29==7)&&(y%53==19))?COL_YELLOW_B:((x%67==31)&&(y%19==5))?PAL_LIGHT_B:((x%31==13)&&(y%47==23))?COL_GREEN_B:((x%19==9)&&(y%61==29))?10'h3FF:((x%71==37)&&(y%43==17))?COL_YELLOW_B:((x%23==11)&&(y%59==17))?PAL_MID_B:((x%41==19)&&(y%37==7))?10'h000:COL_GREEN_B;
parameter WTX=WIN_BX+40,WTY=WIN_BY+50;
wire w_Y=(x>=WTX&&x<WTX+3&&y>=WTY&&y<WTY+8)||(x>=WTX+9&&x<WTX+12&&y>=WTY&&y<WTY+8)||(x>=WTX+3&&x<WTX+9&&y>=WTY+5&&y<WTY+8)||(x>=WTX+4&&x<WTX+7&&y>=WTY+8&&y<WTY+18);
wire w_O=(x>=WTX+15&&x<WTX+26&&y>=WTY&&y<WTY+3)||(x>=WTX+15&&x<WTX+26&&y>=WTY+15&&y<WTY+18)||(x>=WTX+15&&x<WTX+18&&y>=WTY+3&&y<WTY+15)||(x>=WTX+23&&x<WTX+26&&y>=WTY+3&&y<WTY+15);
wire w_U=(x>=WTX+29&&x<WTX+32&&y>=WTY&&y<WTY+15)||(x>=WTX+39&&x<WTX+42&&y>=WTY&&y<WTY+15)||(x>=WTX+29&&x<WTX+42&&y>=WTY+15&&y<WTY+18);
wire w_W=(x>=WTX+55&&x<WTX+58&&y>=WTY&&y<WTY+18)||(x>=WTX+67&&x<WTX+70&&y>=WTY&&y<WTY+18)||(x>=WTX+58&&x<WTX+61&&y>=WTY+10&&y<WTY+18)||(x>=WTX+64&&x<WTX+67&&y>=WTY+10&&y<WTY+18)||(x>=WTX+61&&x<WTX+64&&y>=WTY+13&&y<WTY+18);
wire w_I=(x>=WTX+73&&x<WTX+82&&y>=WTY&&y<WTY+3)||(x>=WTX+73&&x<WTX+82&&y>=WTY+15&&y<WTY+18)||(x>=WTX+76&&x<WTX+79&&y>=WTY+3&&y<WTY+15);
wire w_N=(x>=WTX+85&&x<WTX+88&&y>=WTY&&y<WTY+18)||(x>=WTX+98&&x<WTX+101&&y>=WTY&&y<WTY+18)||(x>=WTX+88&&x<WTX+91&&y>=WTY&&y<WTY+6)||(x>=WTX+91&&x<WTX+95&&y>=WTY+4&&y<WTY+10)||(x>=WTX+95&&x<WTX+98&&y>=WTY+8&&y<WTY+14);
wire w_excl=(x>=WTX+104&&x<WTX+107&&y>=WTY&&y<WTY+12)||(x>=WTX+104&&x<WTX+107&&y>=WTY+15&&y<WTY+18);
wire win_text=game_won&&visible&&win_box&&(w_Y||w_O||w_U||w_W||w_I||w_N||w_excl);
parameter WS_X=WIN_BX+70, WS_Y=WIN_BY+120;
wire ws_P=(x>=WS_X&&x<WS_X+3&&y>=WS_Y&&y<WS_Y+9)||(x>=WS_X+3&&x<WS_X+9&&y>=WS_Y&&y<WS_Y+2)||(x>=WS_X+9&&x<WS_X+11&&y>=WS_Y+2&&y<WS_Y+5)||(x>=WS_X+3&&x<WS_X+9&&y>=WS_Y+5&&y<WS_Y+7);
wire ws_R=(x>=WS_X+13&&x<WS_X+16&&y>=WS_Y&&y<WS_Y+9)||(x>=WS_X+16&&x<WS_X+21&&y>=WS_Y&&y<WS_Y+2)||(x>=WS_X+21&&x<WS_X+23&&y>=WS_Y+2&&y<WS_Y+5)||(x>=WS_X+16&&x<WS_X+21&&y>=WS_Y+4&&y<WS_Y+6)||(x>=WS_X+19&&x<WS_X+23&&y>=WS_Y+6&&y<WS_Y+9);
wire ws_E=(x>=WS_X+25&&x<WS_X+28&&y>=WS_Y&&y<WS_Y+9)||(x>=WS_X+28&&x<WS_X+35&&y>=WS_Y&&y<WS_Y+2)||(x>=WS_X+28&&x<WS_X+33&&y>=WS_Y+4&&y<WS_Y+6)||(x>=WS_X+28&&x<WS_X+35&&y>=WS_Y+7&&y<WS_Y+9);
wire ws_S=(x>=WS_X+37&&x<WS_X+44&&y>=WS_Y&&y<WS_Y+2)||(x>=WS_X+37&&x<WS_X+39&&y>=WS_Y+2&&y<WS_Y+5)||(x>=WS_X+37&&x<WS_X+44&&y>=WS_Y+4&&y<WS_Y+6)||(x>=WS_X+42&&x<WS_X+44&&y>=WS_Y+5&&y<WS_Y+8)||(x>=WS_X+37&&x<WS_X+44&&y>=WS_Y+7&&y<WS_Y+9);
wire ws_S2=(x>=WS_X+46&&x<WS_X+53&&y>=WS_Y&&y<WS_Y+2)||(x>=WS_X+46&&x<WS_X+48&&y>=WS_Y+2&&y<WS_Y+5)||(x>=WS_X+46&&x<WS_X+53&&y>=WS_Y+4&&y<WS_Y+6)||(x>=WS_X+51&&x<WS_X+53&&y>=WS_Y+5&&y<WS_Y+8)||(x>=WS_X+46&&x<WS_X+53&&y>=WS_Y+7&&y<WS_Y+9);
wire ws_K=(x>=WS_X+59&&x<WS_X+62&&y>=WS_Y&&y<WS_Y+9)||(x>=WS_X+62&&x<WS_X+66&&y>=WS_Y+3&&y<WS_Y+6)||(x>=WS_X+63&&x<WS_X+68&&y>=WS_Y&&y<WS_Y+4)||(x>=WS_X+63&&x<WS_X+68&&y>=WS_Y+5&&y<WS_Y+9);
wire ws_E2=(x>=WS_X+70&&x<WS_X+73&&y>=WS_Y&&y<WS_Y+9)||(x>=WS_X+73&&x<WS_X+80&&y>=WS_Y&&y<WS_Y+2)||(x>=WS_X+73&&x<WS_X+78&&y>=WS_Y+4&&y<WS_Y+6)||(x>=WS_X+73&&x<WS_X+80&&y>=WS_Y+7&&y<WS_Y+9);
wire ws_Y=(x>=WS_X+82&&x<WS_X+85&&y>=WS_Y&&y<WS_Y+5)||(x>=WS_X+89&&x<WS_X+92&&y>=WS_Y&&y<WS_Y+5)||(x>=WS_X+85&&x<WS_X+89&&y>=WS_Y+3&&y<WS_Y+6)||(x>=WS_X+86&&x<WS_X+88&&y>=WS_Y+5&&y<WS_Y+9);
wire ws_3=(x>=WS_X+94&&x<WS_X+101&&y>=WS_Y&&y<WS_Y+2)||(x>=WS_X+94&&x<WS_X+101&&y>=WS_Y+4&&y<WS_Y+6)||(x>=WS_X+94&&x<WS_X+101&&y>=WS_Y+7&&y<WS_Y+9)||(x>=WS_X+99&&x<WS_X+101&&y>=WS_Y+2&&y<WS_Y+4)||(x>=WS_X+99&&x<WS_X+101&&y>=WS_Y+6&&y<WS_Y+7);
wire ws_T=(x>=WS_X+107&&x<WS_X+114&&y>=WS_Y&&y<WS_Y+2)||(x>=WS_X+110&&x<WS_X+112&&y>=WS_Y+2&&y<WS_Y+9);
wire ws_O=(x>=WS_X+116&&x<WS_X+123&&y>=WS_Y&&y<WS_Y+2)||(x>=WS_X+116&&x<WS_X+123&&y>=WS_Y+7&&y<WS_Y+9)||(x>=WS_X+116&&x<WS_X+118&&y>=WS_Y+2&&y<WS_Y+7)||(x>=WS_X+121&&x<WS_X+123&&y>=WS_Y+2&&y<WS_Y+7);
wire ws_P2=(x>=WS_X+127&&x<WS_X+130&&y>=WS_Y&&y<WS_Y+9)||(x>=WS_X+130&&x<WS_X+136&&y>=WS_Y&&y<WS_Y+2)||(x>=WS_X+136&&x<WS_X+138&&y>=WS_Y+2&&y<WS_Y+5)||(x>=WS_X+130&&x<WS_X+136&&y>=WS_Y+5&&y<WS_Y+7);
wire ws_L=(x>=WS_X+140&&x<WS_X+143&&y>=WS_Y&&y<WS_Y+9)||(x>=WS_X+143&&x<WS_X+149&&y>=WS_Y+7&&y<WS_Y+9);
wire ws_A=(x>=WS_X+151&&x<WS_X+158&&y>=WS_Y&&y<WS_Y+2)||(x>=WS_X+151&&x<WS_X+153&&y>=WS_Y+2&&y<WS_Y+9)||(x>=WS_X+156&&x<WS_X+158&&y>=WS_Y+2&&y<WS_Y+9)||(x>=WS_X+151&&x<WS_X+158&&y>=WS_Y+4&&y<WS_Y+6);
wire ws_Y2=(x>=WS_X+160&&x<WS_X+163&&y>=WS_Y&&y<WS_Y+5)||(x>=WS_X+167&&x<WS_X+170&&y>=WS_Y&&y<WS_Y+5)||(x>=WS_X+163&&x<WS_X+167&&y>=WS_Y+3&&y<WS_Y+6)||(x>=WS_X+164&&x<WS_X+166&&y>=WS_Y+5&&y<WS_Y+9);
wire win_sub=game_won&&visible&&win_box&&(ws_P||ws_R||ws_E||ws_S||ws_S2||ws_K||ws_E2||ws_Y||ws_3||ws_T||ws_O||ws_P2||ws_L||ws_A||ws_Y2);
parameter LOSE_BX=10'd110,LOSE_BY=10'd160,LOSE_BW=10'd420,LOSE_BH=10'd160;
wire lose_box=game_over&&visible&&x>=LOSE_BX&&x<LOSE_BX+LOSE_BW&&y>=LOSE_BY&&y<LOSE_BY+LOSE_BH;
wire lose_bdr=lose_box&&(x<LOSE_BX+4||x>=LOSE_BX+LOSE_BW-4||y<LOSE_BY+4||y>=LOSE_BY+LOSE_BH-4);
parameter GTX=LOSE_BX+20,GTY=LOSE_BY+45;
wire l_G=(x>=GTX&&x<GTX+18&&y>=GTY&&y<GTY+3)||(x>=GTX&&x<GTX+18&&y>=GTY+15&&y<GTY+18)||(x>=GTX&&x<GTX+3&&y>=GTY+3&&y<GTY+15)||(x>=GTX+10&&x<GTX+18&&y>=GTY+9&&y<GTY+12)||(x>=GTX+15&&x<GTX+18&&y>=GTY+12&&y<GTY+15);
wire l_A=(x>=GTX+21&&x<GTX+31&&y>=GTY&&y<GTY+3)||(x>=GTX+21&&x<GTX+24&&y>=GTY+3&&y<GTY+18)||(x>=GTX+31&&x<GTX+34&&y>=GTY+3&&y<GTY+18)||(x>=GTX+21&&x<GTX+34&&y>=GTY+9&&y<GTY+12);
wire l_M=(x>=GTX+37&&x<GTX+40&&y>=GTY&&y<GTY+18)||(x>=GTX+49&&x<GTX+52&&y>=GTY&&y<GTY+18)||(x>=GTX+40&&x<GTX+43&&y>=GTY&&y<GTY+7)||(x>=GTX+46&&x<GTX+49&&y>=GTY&&y<GTY+7)||(x>=GTX+43&&x<GTX+46&&y>=GTY+2&&y<GTY+9);
wire l_E=(x>=GTX+55&&x<GTX+58&&y>=GTY&&y<GTY+18)||(x>=GTX+58&&x<GTX+71&&y>=GTY&&y<GTY+3)||(x>=GTX+58&&x<GTX+69&&y>=GTY+8&&y<GTY+11)||(x>=GTX+58&&x<GTX+71&&y>=GTY+15&&y<GTY+18);
wire l_O=(x>=GTX+87&&x<GTX+100&&y>=GTY&&y<GTY+3)||(x>=GTX+87&&x<GTX+100&&y>=GTY+15&&y<GTY+18)||(x>=GTX+87&&x<GTX+90&&y>=GTY+3&&y<GTY+15)||(x>=GTX+97&&x<GTX+100&&y>=GTY+3&&y<GTY+15);
wire l_V=(x>=GTX+103&&x<GTX+106&&y>=GTY&&y<GTY+12)||(x>=GTX+113&&x<GTX+116&&y>=GTY&&y<GTY+12)||(x>=GTX+106&&x<GTX+110&&y>=GTY+10&&y<GTY+18)||(x>=GTX+110&&x<GTX+113&&y>=GTY+10&&y<GTY+18);
wire l_E2=(x>=GTX+119&&x<GTX+122&&y>=GTY&&y<GTY+18)||(x>=GTX+122&&x<GTX+135&&y>=GTY&&y<GTY+3)||(x>=GTX+122&&x<GTX+133&&y>=GTY+8&&y<GTY+11)||(x>=GTX+122&&x<GTX+135&&y>=GTY+15&&y<GTY+18);
wire l_R=(x>=GTX+138&&x<GTX+141&&y>=GTY&&y<GTY+18)||(x>=GTX+141&&x<GTX+151&&y>=GTY&&y<GTY+3)||(x>=GTX+151&&x<GTX+154&&y>=GTY+3&&y<GTY+9)||(x>=GTX+141&&x<GTX+151&&y>=GTY+8&&y<GTY+11)||(x>=GTX+146&&x<GTX+154&&y>=GTY+11&&y<GTY+18);
wire lose_text=game_over&&visible&&lose_box&&(l_G||l_A||l_M||l_E||l_O||l_V||l_E2||l_R);
parameter LS_X=LOSE_BX+40, LS_Y=LOSE_BY+90;
wire ls_P=(x>=LS_X&&x<LS_X+3&&y>=LS_Y&&y<LS_Y+9)||(x>=LS_X+3&&x<LS_X+9&&y>=LS_Y&&y<LS_Y+2)||(x>=LS_X+9&&x<LS_X+11&&y>=LS_Y+2&&y<LS_Y+5)||(x>=LS_X+3&&x<LS_X+9&&y>=LS_Y+5&&y<LS_Y+7);
wire ls_R=(x>=LS_X+13&&x<LS_X+16&&y>=LS_Y&&y<LS_Y+9)||(x>=LS_X+16&&x<LS_X+21&&y>=LS_Y&&y<LS_Y+2)||(x>=LS_X+21&&x<LS_X+23&&y>=LS_Y+2&&y<LS_Y+5)||(x>=LS_X+16&&x<LS_X+21&&y>=LS_Y+4&&y<LS_Y+6)||(x>=LS_X+19&&x<LS_X+23&&y>=LS_Y+6&&y<LS_Y+9);
wire ls_E=(x>=LS_X+25&&x<LS_X+28&&y>=LS_Y&&y<LS_Y+9)||(x>=LS_X+28&&x<LS_X+35&&y>=LS_Y&&y<LS_Y+2)||(x>=LS_X+28&&x<LS_X+33&&y>=LS_Y+4&&y<LS_Y+6)||(x>=LS_X+28&&x<LS_X+35&&y>=LS_Y+7&&y<LS_Y+9);
wire ls_S=(x>=LS_X+37&&x<LS_X+44&&y>=LS_Y&&y<LS_Y+2)||(x>=LS_X+37&&x<LS_X+39&&y>=LS_Y+2&&y<LS_Y+5)||(x>=LS_X+37&&x<LS_X+44&&y>=LS_Y+4&&y<LS_Y+6)||(x>=LS_X+42&&x<LS_X+44&&y>=LS_Y+5&&y<LS_Y+8)||(x>=LS_X+37&&x<LS_X+44&&y>=LS_Y+7&&y<LS_Y+9);
wire ls_S2=(x>=LS_X+46&&x<LS_X+53&&y>=LS_Y&&y<LS_Y+2)||(x>=LS_X+46&&x<LS_X+48&&y>=LS_Y+2&&y<LS_Y+5)||(x>=LS_X+46&&x<LS_X+53&&y>=LS_Y+4&&y<LS_Y+6)||(x>=LS_X+51&&x<LS_X+53&&y>=LS_Y+5&&y<LS_Y+8)||(x>=LS_X+46&&x<LS_X+53&&y>=LS_Y+7&&y<LS_Y+9);
wire ls_K=(x>=LS_X+59&&x<LS_X+62&&y>=LS_Y&&y<LS_Y+9)||(x>=LS_X+62&&x<LS_X+66&&y>=LS_Y+3&&y<LS_Y+6)||(x>=LS_X+63&&x<LS_X+68&&y>=LS_Y&&y<LS_Y+4)||(x>=LS_X+63&&x<LS_X+68&&y>=LS_Y+5&&y<LS_Y+9);
wire ls_E2=(x>=LS_X+70&&x<LS_X+73&&y>=LS_Y&&y<LS_Y+9)||(x>=LS_X+73&&x<LS_X+80&&y>=LS_Y&&y<LS_Y+2)||(x>=LS_X+73&&x<LS_X+78&&y>=LS_Y+4&&y<LS_Y+6)||(x>=LS_X+73&&x<LS_X+80&&y>=LS_Y+7&&y<LS_Y+9);
wire ls_Y=(x>=LS_X+82&&x<LS_X+85&&y>=LS_Y&&y<LS_Y+5)||(x>=LS_X+89&&x<LS_X+92&&y>=LS_Y&&y<LS_Y+5)||(x>=LS_X+85&&x<LS_X+89&&y>=LS_Y+3&&y<LS_Y+6)||(x>=LS_X+86&&x<LS_X+88&&y>=LS_Y+5&&y<LS_Y+9);
wire ls_3=(x>=LS_X+94&&x<LS_X+101&&y>=LS_Y&&y<LS_Y+2)||(x>=LS_X+94&&x<LS_X+101&&y>=LS_Y+4&&y<LS_Y+6)||(x>=LS_X+94&&x<LS_X+101&&y>=LS_Y+7&&y<LS_Y+9)||(x>=LS_X+99&&x<LS_X+101&&y>=LS_Y+2&&y<LS_Y+4)||(x>=LS_X+99&&x<LS_X+101&&y>=LS_Y+6&&y<LS_Y+7);
wire ls_T=(x>=LS_X+107&&x<LS_X+114&&y>=LS_Y&&y<LS_Y+2)||(x>=LS_X+110&&x<LS_X+112&&y>=LS_Y+2&&y<LS_Y+9);
wire ls_O=(x>=LS_X+116&&x<LS_X+123&&y>=LS_Y&&y<LS_Y+2)||(x>=LS_X+116&&x<LS_X+123&&y>=LS_Y+7&&y<LS_Y+9)||(x>=LS_X+116&&x<LS_X+118&&y>=LS_Y+2&&y<LS_Y+7)||(x>=LS_X+121&&x<LS_X+123&&y>=LS_Y+2&&y<LS_Y+7);
wire ls_P2=(x>=LS_X+127&&x<LS_X+130&&y>=LS_Y&&y<LS_Y+9)||(x>=LS_X+130&&x<LS_X+136&&y>=LS_Y&&y<LS_Y+2)||(x>=LS_X+136&&x<LS_X+138&&y>=LS_Y+2&&y<LS_Y+5)||(x>=LS_X+130&&x<LS_X+136&&y>=LS_Y+5&&y<LS_Y+7);
wire ls_L=(x>=LS_X+140&&x<LS_X+143&&y>=LS_Y&&y<LS_Y+9)||(x>=LS_X+143&&x<LS_X+149&&y>=LS_Y+7&&y<LS_Y+9);
wire ls_A=(x>=LS_X+151&&x<LS_X+158&&y>=LS_Y&&y<LS_Y+2)||(x>=LS_X+151&&x<LS_X+153&&y>=LS_Y+2&&y<LS_Y+9)||(x>=LS_X+156&&x<LS_X+158&&y>=LS_Y+2&&y<LS_Y+9)||(x>=LS_X+151&&x<LS_X+158&&y>=LS_Y+4&&y<LS_Y+6);
wire ls_Y2=(x>=LS_X+160&&x<LS_X+163&&y>=LS_Y&&y<LS_Y+5)||(x>=LS_X+167&&x<LS_X+170&&y>=LS_Y&&y<LS_Y+5)||(x>=LS_X+163&&x<LS_X+167&&y>=LS_Y+3&&y<LS_Y+6)||(x>=LS_X+164&&x<LS_X+166&&y>=LS_Y+5&&y<LS_Y+9);
wire lose_sub=game_over&&visible&&lose_box&&(ls_P||ls_R||ls_E||ls_S||ls_S2||ls_K||ls_E2||ls_Y||ls_3||ls_T||ls_O||ls_P2||ls_L||ls_A||ls_Y2);

wire lose_deco=game_over&&visible&&lose_box&&!lose_bdr&&y>=LOSE_BY+78&&y<LOSE_BY+82&&x>=LOSE_BX+60&&x<LOSE_BX+LOSE_BW-60;
reg [24:0] anim_cnt=0;
always @(posedge clk25) anim_cnt<=anim_cnt+1;

parameter BT_Y=10'd60, BT_X=10'd90;
wire bt_N=(x>=BT_X&&x<BT_X+9&&y>=BT_Y&&y<BT_Y+48)||(x>=BT_X+21&&x<BT_X+30&&y>=BT_Y&&y<BT_Y+48)||(x>=BT_X+9&&x<BT_X+15&&y>=BT_Y&&y<BT_Y+18)||(x>=BT_X+15&&x<BT_X+21&&y>=BT_Y+12&&y<BT_Y+30);
parameter BU=BT_X+33; wire bt_U=(x>=BU&&x<BU+9&&y>=BT_Y&&y<BT_Y+39)||(x>=BU+21&&x<BU+30&&y>=BT_Y&&y<BT_Y+39)||(x>=BU&&x<BU+30&&y>=BT_Y+39&&y<BT_Y+48);
parameter BM2=BT_X+66; wire bt_M=(x>=BM2&&x<BM2+9&&y>=BT_Y&&y<BT_Y+48)||(x>=BM2+30&&x<BM2+39&&y>=BT_Y&&y<BT_Y+48)||(x>=BM2+9&&x<BM2+18&&y>=BT_Y&&y<BT_Y+21)||(x>=BM2+21&&x<BM2+30&&y>=BT_Y&&y<BT_Y+21)||(x>=BM2+15&&x<BM2+24&&y>=BT_Y+6&&y<BT_Y+27);
parameter BW2=BT_X+108; wire bt_W=(x>=BW2&&x<BW2+9&&y>=BT_Y&&y<BT_Y+48)||(x>=BW2+30&&x<BW2+39&&y>=BT_Y&&y<BT_Y+48)||(x>=BW2+9&&x<BW2+18&&y>=BT_Y+30&&y<BT_Y+48)||(x>=BW2+21&&x<BW2+30&&y>=BT_Y+30&&y<BT_Y+48)||(x>=BW2+15&&x<BW2+24&&y>=BT_Y+36&&y<BT_Y+48);
parameter BO2=BT_X+150; wire bt_O=(x>=BO2&&x<BO2+30&&y>=BT_Y&&y<BT_Y+9)||(x>=BO2&&x<BO2+30&&y>=BT_Y+39&&y<BT_Y+48)||(x>=BO2&&x<BO2+9&&y>=BT_Y+9&&y<BT_Y+39)||(x>=BO2+21&&x<BO2+30&&y>=BT_Y+9&&y<BT_Y+39);
parameter BR2=BT_X+186; wire bt_R=(x>=BR2&&x<BR2+9&&y>=BT_Y&&y<BT_Y+48)||(x>=BR2+9&&x<BR2+27&&y>=BT_Y&&y<BT_Y+9)||(x>=BR2+27&&x<BR2+36&&y>=BT_Y+9&&y<BT_Y+24)||(x>=BR2+9&&x<BR2+27&&y>=BT_Y+21&&y<BT_Y+30)||(x>=BR2+18&&x<BR2+36&&y>=BT_Y+30&&y<BT_Y+48);
parameter BD2=BT_X+219; wire bt_D=(x>=BD2&&x<BD2+9&&y>=BT_Y&&y<BT_Y+48)||(x>=BD2+9&&x<BD2+27&&y>=BT_Y&&y<BT_Y+9)||(x>=BD2+9&&x<BD2+27&&y>=BT_Y+39&&y<BT_Y+48)||(x>=BD2+27&&x<BD2+36&&y>=BT_Y+9&&y<BT_Y+39);
parameter BL2=BT_X+252; wire bt_L=(x>=BL2&&x<BL2+9&&y>=BT_Y&&y<BT_Y+48)||(x>=BL2+9&&x<BL2+30&&y>=BT_Y+39&&y<BT_Y+48);
parameter BE2=BT_X+282; wire bt_E=(x>=BE2&&x<BE2+9&&y>=BT_Y&&y<BT_Y+48)||(x>=BE2+9&&x<BE2+30&&y>=BT_Y&&y<BT_Y+9)||(x>=BE2+9&&x<BE2+27&&y>=BT_Y+21&&y<BT_Y+27)||(x>=BE2+9&&x<BE2+30&&y>=BT_Y+39&&y<BT_Y+48);
wire big_title=visible&&(bt_N||bt_U||bt_M||bt_W||bt_O||bt_R||bt_D||bt_L||bt_E);
wire bt_ul=visible&&x>=BT_X&&x<BT_X+321&&y>=BT_Y+52&&y<BT_Y+55;
wire [9:0] bt_Rc=anim_cnt[23]?PAL_LIGHT_R:PAL_MID_R;
wire [9:0] bt_Gc=anim_cnt[22]?COL_YELLOW_G:COL_GREEN_G;
wire [9:0] bt_Bc=anim_cnt[24]?PAL_MID_B:PAL_LIGHT_B;
parameter ST_Y=10'd126, ST_X=10'd118;
wire sp_P=(x>=ST_X&&x<ST_X+3&&y>=ST_Y&&y<ST_Y+14)||(x>=ST_X+3&&x<ST_X+10&&y>=ST_Y&&y<ST_Y+3)||(x>=ST_X+10&&x<ST_X+13&&y>=ST_Y+3&&y<ST_Y+7)||(x>=ST_X+3&&x<ST_X+10&&y>=ST_Y+7&&y<ST_Y+10);
wire sp_R2=(x>=ST_X+15&&x<ST_X+18&&y>=ST_Y&&y<ST_Y+14)||(x>=ST_X+18&&x<ST_X+25&&y>=ST_Y&&y<ST_Y+3)||(x>=ST_X+25&&x<ST_X+28&&y>=ST_Y+3&&y<ST_Y+7)||(x>=ST_X+18&&x<ST_X+25&&y>=ST_Y+7&&y<ST_Y+10)||(x>=ST_X+22&&x<ST_X+28&&y>=ST_Y+10&&y<ST_Y+14);
wire sp_E2=(x>=ST_X+30&&x<ST_X+33&&y>=ST_Y&&y<ST_Y+14)||(x>=ST_X+33&&x<ST_X+43&&y>=ST_Y&&y<ST_Y+3)||(x>=ST_X+33&&x<ST_X+41&&y>=ST_Y+6&&y<ST_Y+9)||(x>=ST_X+33&&x<ST_X+43&&y>=ST_Y+11&&y<ST_Y+14);
wire sp_S2=(x>=ST_X+45&&x<ST_X+55&&y>=ST_Y&&y<ST_Y+3)||(x>=ST_X+45&&x<ST_X+48&&y>=ST_Y+3&&y<ST_Y+7)||(x>=ST_X+45&&x<ST_X+55&&y>=ST_Y+7&&y<ST_Y+10)||(x>=ST_X+52&&x<ST_X+55&&y>=ST_Y+10&&y<ST_Y+14)||(x>=ST_X+45&&x<ST_X+55&&y>=ST_Y+11&&y<ST_Y+14);
wire sp_S3=(x>=ST_X+57&&x<ST_X+67&&y>=ST_Y&&y<ST_Y+3)||(x>=ST_X+57&&x<ST_X+60&&y>=ST_Y+3&&y<ST_Y+7)||(x>=ST_X+57&&x<ST_X+67&&y>=ST_Y+7&&y<ST_Y+10)||(x>=ST_X+64&&x<ST_X+67&&y>=ST_Y+10&&y<ST_Y+14)||(x>=ST_X+57&&x<ST_X+67&&y>=ST_Y+11&&y<ST_Y+14);
parameter KX2=ST_X+75;
wire sp_K=(x>=KX2&&x<KX2+3&&y>=ST_Y&&y<ST_Y+14)||(x>=KX2+3&&x<KX2+9&&y>=ST_Y+5&&y<ST_Y+9)||(x>=KX2+6&&x<KX2+12&&y>=ST_Y&&y<ST_Y+6)||(x>=KX2+6&&x<KX2+12&&y>=ST_Y+8&&y<ST_Y+14);
wire sp_E3=(x>=KX2+14&&x<KX2+17&&y>=ST_Y&&y<ST_Y+14)||(x>=KX2+17&&x<KX2+27&&y>=ST_Y&&y<ST_Y+3)||(x>=KX2+17&&x<KX2+25&&y>=ST_Y+6&&y<ST_Y+9)||(x>=KX2+17&&x<KX2+27&&y>=ST_Y+11&&y<ST_Y+14);
wire sp_Y2=(x>=KX2+29&&x<KX2+32&&y>=ST_Y&&y<ST_Y+8)||(x>=KX2+38&&x<KX2+41&&y>=ST_Y&&y<ST_Y+8)||(x>=KX2+32&&x<KX2+38&&y>=ST_Y+5&&y<ST_Y+8)||(x>=KX2+34&&x<KX2+37&&y>=ST_Y+8&&y<ST_Y+14);
wire sp_3=(x>=KX2+43&&x<KX2+53&&y>=ST_Y&&y<ST_Y+3)||(x>=KX2+43&&x<KX2+53&&y>=ST_Y+6&&y<ST_Y+9)||(x>=KX2+43&&x<KX2+53&&y>=ST_Y+11&&y<ST_Y+14)||(x>=KX2+50&&x<KX2+53&&y>=ST_Y+3&&y<ST_Y+6)||(x>=KX2+50&&x<KX2+53&&y>=ST_Y+9&&y<ST_Y+11);
parameter TX3=ST_X+140;
wire sp_T=(x>=TX3&&x<TX3+13&&y>=ST_Y&&y<ST_Y+3)||(x>=TX3+5&&x<TX3+8&&y>=ST_Y+3&&y<ST_Y+14);
wire sp_O2=(x>=TX3+15&&x<TX3+25&&y>=ST_Y&&y<ST_Y+3)||(x>=TX3+15&&x<TX3+25&&y>=ST_Y+11&&y<ST_Y+14)||(x>=TX3+15&&x<TX3+18&&y>=ST_Y+3&&y<ST_Y+11)||(x>=TX3+22&&x<TX3+25&&y>=ST_Y+3&&y<ST_Y+11);
parameter PX3=ST_X+172;
wire sp_S4=(x>=PX3&&x<PX3+10&&y>=ST_Y&&y<ST_Y+3)||(x>=PX3&&x<PX3+3&&y>=ST_Y+3&&y<ST_Y+7)||(x>=PX3&&x<PX3+10&&y>=ST_Y+7&&y<ST_Y+10)||(x>=PX3+7&&x<PX3+10&&y>=ST_Y+10&&y<ST_Y+14)||(x>=PX3&&x<PX3+10&&y>=ST_Y+11&&y<ST_Y+14);
wire sp_T2=(x>=PX3+12&&x<PX3+22&&y>=ST_Y&&y<ST_Y+3)||(x>=PX3+16&&x<PX3+19&&y>=ST_Y+3&&y<ST_Y+14);
wire sp_A2=(x>=PX3+24&&x<PX3+34&&y>=ST_Y&&y<ST_Y+3)||(x>=PX3+24&&x<PX3+27&&y>=ST_Y+3&&y<ST_Y+14)||(x>=PX3+34&&x<PX3+37&&y>=ST_Y+3&&y<ST_Y+14)||(x>=PX3+24&&x<PX3+37&&y>=ST_Y+7&&y<ST_Y+10);
wire sp_R3=(x>=PX3+39&&x<PX3+42&&y>=ST_Y&&y<ST_Y+14)||(x>=PX3+42&&x<PX3+49&&y>=ST_Y&&y<ST_Y+3)||(x>=PX3+49&&x<PX3+52&&y>=ST_Y+3&&y<ST_Y+7)||(x>=PX3+42&&x<PX3+49&&y>=ST_Y+7&&y<ST_Y+10)||(x>=PX3+46&&x<PX3+52&&y>=ST_Y+10&&y<ST_Y+14);
wire sp_T3=(x>=PX3+54&&x<PX3+64&&y>=ST_Y&&y<ST_Y+3)||(x>=PX3+58&&x<PX3+61&&y>=ST_Y+3&&y<ST_Y+14);
wire subtitle_px=visible&&(sp_P||sp_R2||sp_E2||sp_S2||sp_S3||sp_K||sp_E3||sp_Y2||sp_3||sp_T||sp_O2||sp_S4||sp_T2||sp_A2||sp_R3||sp_T3);
wire subtitle_blink=anim_cnt[23];
parameter HP_BX=10'd30,HP_BY=10'd160,HP_BW=10'd580,HP_BH=10'd280;
wire how_box=visible&&in_start&&x>=HP_BX&&x<HP_BX+HP_BW&&y>=HP_BY&&y<HP_BY+HP_BH;
wire how_bdr=how_box&&(x<HP_BX+2||x>=HP_BX+HP_BW-2||y<HP_BY+2||y>=HP_BY+HP_BH-2);
wire how_sep=visible&&in_start&&x>=HP_BX+8&&x<HP_BX+HP_BW-8&&y>=HP_BY+28&&y<HP_BY+30;
parameter HH_X=HP_BX+14, HH_Y=HP_BY+10;
wire hh_H=(x>=HH_X&&x<HH_X+3&&y>=HH_Y&&y<HH_Y+14)||(x>=HH_X+7&&x<HH_X+10&&y>=HH_Y&&y<HH_Y+14)||(x>=HH_X+3&&x<HH_X+7&&y>=HH_Y+6&&y<HH_Y+9);
wire hh_O=(x>=HH_X+12&&x<HH_X+20&&y>=HH_Y&&y<HH_Y+3)||(x>=HH_X+12&&x<HH_X+20&&y>=HH_Y+11&&y<HH_Y+14)||(x>=HH_X+12&&x<HH_X+15&&y>=HH_Y+3&&y<HH_Y+11)||(x>=HH_X+17&&x<HH_X+20&&y>=HH_Y+3&&y<HH_Y+11);
wire hh_W=(x>=HH_X+22&&x<HH_X+25&&y>=HH_Y&&y<HH_Y+14)||(x>=HH_X+33&&x<HH_X+36&&y>=HH_Y&&y<HH_Y+14)||(x>=HH_X+25&&x<HH_X+28&&y>=HH_Y+9&&y<HH_Y+14)||(x>=HH_X+30&&x<HH_X+33&&y>=HH_Y+9&&y<HH_Y+14)||(x>=HH_X+28&&x<HH_X+30&&y>=HH_Y+11&&y<HH_Y+14);
wire hh_T=(x>=HH_X+38&&x<HH_X+48&&y>=HH_Y&&y<HH_Y+3)||(x>=HH_X+42&&x<HH_X+45&&y>=HH_Y+3&&y<HH_Y+14);
wire hh_O2=(x>=HH_X+50&&x<HH_X+58&&y>=HH_Y&&y<HH_Y+3)||(x>=HH_X+50&&x<HH_X+58&&y>=HH_Y+11&&y<HH_Y+14)||(x>=HH_X+50&&x<HH_X+53&&y>=HH_Y+3&&y<HH_Y+11)||(x>=HH_X+55&&x<HH_X+58&&y>=HH_Y+3&&y<HH_Y+11);
wire hh_P=(x>=HH_X+62&&x<HH_X+65&&y>=HH_Y&&y<HH_Y+14)||(x>=HH_X+65&&x<HH_X+72&&y>=HH_Y&&y<HH_Y+3)||(x>=HH_X+72&&x<HH_X+75&&y>=HH_Y+3&&y<HH_Y+7)||(x>=HH_X+65&&x<HH_X+72&&y>=HH_Y+7&&y<HH_Y+10);
wire hh_L=(x>=HH_X+77&&x<HH_X+80&&y>=HH_Y&&y<HH_Y+14)||(x>=HH_X+80&&x<HH_X+88&&y>=HH_Y+11&&y<HH_Y+14);
wire hh_A=(x>=HH_X+90&&x<HH_X+100&&y>=HH_Y&&y<HH_Y+3)||(x>=HH_X+90&&x<HH_X+93&&y>=HH_Y+3&&y<HH_Y+14)||(x>=HH_X+100&&x<HH_X+103&&y>=HH_Y+3&&y<HH_Y+14)||(x>=HH_X+90&&x<HH_X+103&&y>=HH_Y+7&&y<HH_Y+10);
wire hh_Y2=(x>=HH_X+105&&x<HH_X+108&&y>=HH_Y&&y<HH_Y+8)||(x>=HH_X+114&&x<HH_X+117&&y>=HH_Y&&y<HH_Y+8)||(x>=HH_X+108&&x<HH_X+114&&y>=HH_Y+5&&y<HH_Y+8)||(x>=HH_X+110&&x<HH_X+113&&y>=HH_Y+8&&y<HH_Y+14);
wire how_hdr=visible&&in_start&&(hh_H||hh_O||hh_W||hh_T||hh_O2||hh_P||hh_L||hh_A||hh_Y2);
parameter R1Y=HP_BY+42;
parameter R2Y=HP_BY+88;
parameter R3Y=HP_BY+134;
parameter R4Y=HP_BY+180;
parameter R5Y=HP_BY+226;
wire c_K1=(x>=HP_BX+14&&x<HP_BX+17&&y>=R1Y&&y<R1Y+9)||(x>=HP_BX+17&&x<HP_BX+21&&y>=R1Y+3&&y<R1Y+6)||(x>=HP_BX+18&&x<HP_BX+23&&y>=R1Y&&y<R1Y+4)||(x>=HP_BX+18&&x<HP_BX+23&&y>=R1Y+5&&y<R1Y+9);
wire c_E1=(x>=HP_BX+25&&x<HP_BX+28&&y>=R1Y&&y<R1Y+9)||(x>=HP_BX+28&&x<HP_BX+35&&y>=R1Y&&y<R1Y+2)||(x>=HP_BX+28&&x<HP_BX+33&&y>=R1Y+4&&y<R1Y+6)||(x>=HP_BX+28&&x<HP_BX+35&&y>=R1Y+7&&y<R1Y+9);
wire c_Y1=(x>=HP_BX+37&&x<HP_BX+40&&y>=R1Y&&y<R1Y+5)||(x>=HP_BX+44&&x<HP_BX+47&&y>=R1Y&&y<R1Y+5)||(x>=HP_BX+40&&x<HP_BX+44&&y>=R1Y+3&&y<R1Y+6)||(x>=HP_BX+41&&x<HP_BX+43&&y>=R1Y+5&&y<R1Y+9);
wire c_01=(x>=HP_BX+49&&x<HP_BX+56&&y>=R1Y&&y<R1Y+2)||(x>=HP_BX+49&&x<HP_BX+56&&y>=R1Y+7&&y<R1Y+9)||(x>=HP_BX+49&&x<HP_BX+51&&y>=R1Y+2&&y<R1Y+7)||(x>=HP_BX+54&&x<HP_BX+56&&y>=R1Y+2&&y<R1Y+7);
wire c_C1=(x>=HP_BX+70&&x<HP_BX+77&&y>=R1Y&&y<R1Y+2)||(x>=HP_BX+70&&x<HP_BX+77&&y>=R1Y+7&&y<R1Y+9)||(x>=HP_BX+70&&x<HP_BX+72&&y>=R1Y+2&&y<R1Y+7);
wire c_Y1b=(x>=HP_BX+79&&x<HP_BX+82&&y>=R1Y&&y<R1Y+5)||(x>=HP_BX+86&&x<HP_BX+89&&y>=R1Y&&y<R1Y+5)||(x>=HP_BX+82&&x<HP_BX+86&&y>=R1Y+3&&y<R1Y+6)||(x>=HP_BX+83&&x<HP_BX+85&&y>=R1Y+5&&y<R1Y+9);
wire c_C1b=(x>=HP_BX+91&&x<HP_BX+98&&y>=R1Y&&y<R1Y+2)||(x>=HP_BX+91&&x<HP_BX+98&&y>=R1Y+7&&y<R1Y+9)||(x>=HP_BX+91&&x<HP_BX+93&&y>=R1Y+2&&y<R1Y+7);
wire c_L1b=(x>=HP_BX+100&&x<HP_BX+103&&y>=R1Y&&y<R1Y+9)||(x>=HP_BX+103&&x<HP_BX+109&&y>=R1Y+7&&y<R1Y+9);
wire c_E1b=(x>=HP_BX+111&&x<HP_BX+114&&y>=R1Y&&y<R1Y+9)||(x>=HP_BX+114&&x<HP_BX+121&&y>=R1Y&&y<R1Y+2)||(x>=HP_BX+114&&x<HP_BX+119&&y>=R1Y+4&&y<R1Y+6)||(x>=HP_BX+114&&x<HP_BX+121&&y>=R1Y+7&&y<R1Y+9);
wire c_SL1=(x>=HP_BX+127&&x<HP_BX+129&&y>=R1Y+6&&y<R1Y+9)||(x>=HP_BX+129&&x<HP_BX+131&&y>=R1Y+3&&y<R1Y+6)||(x>=HP_BX+131&&x<HP_BX+133&&y>=R1Y&&y<R1Y+3);
wire c_H1=(x>=HP_BX+137&&x<HP_BX+140&&y>=R1Y&&y<R1Y+9)||(x>=HP_BX+146&&x<HP_BX+149&&y>=R1Y&&y<R1Y+9)||(x>=HP_BX+140&&x<HP_BX+146&&y>=R1Y+4&&y<R1Y+6);
wire c_O1=(x>=HP_BX+151&&x<HP_BX+158&&y>=R1Y&&y<R1Y+2)||(x>=HP_BX+151&&x<HP_BX+158&&y>=R1Y+7&&y<R1Y+9)||(x>=HP_BX+151&&x<HP_BX+153&&y>=R1Y+2&&y<R1Y+7)||(x>=HP_BX+156&&x<HP_BX+158&&y>=R1Y+2&&y<R1Y+7);
wire c_L1=(x>=HP_BX+160&&x<HP_BX+163&&y>=R1Y&&y<R1Y+9)||(x>=HP_BX+163&&x<HP_BX+169&&y>=R1Y+7&&y<R1Y+9);
wire c_D1=(x>=HP_BX+171&&x<HP_BX+174&&y>=R1Y&&y<R1Y+9)||(x>=HP_BX+174&&x<HP_BX+179&&y>=R1Y&&y<R1Y+2)||(x>=HP_BX+174&&x<HP_BX+179&&y>=R1Y+7&&y<R1Y+9)||(x>=HP_BX+179&&x<HP_BX+181&&y>=R1Y+2&&y<R1Y+7);
wire c_S1=(x>=HP_BX+185&&x<HP_BX+192&&y>=R1Y&&y<R1Y+2)||(x>=HP_BX+185&&x<HP_BX+187&&y>=R1Y+2&&y<R1Y+5)||(x>=HP_BX+185&&x<HP_BX+192&&y>=R1Y+4&&y<R1Y+6)||(x>=HP_BX+190&&x<HP_BX+192&&y>=R1Y+5&&y<R1Y+8)||(x>=HP_BX+185&&x<HP_BX+192&&y>=R1Y+7&&y<R1Y+9);
wire c_U1=(x>=HP_BX+194&&x<HP_BX+196&&y>=R1Y&&y<R1Y+7)||(x>=HP_BX+200&&x<HP_BX+202&&y>=R1Y&&y<R1Y+7)||(x>=HP_BX+194&&x<HP_BX+202&&y>=R1Y+7&&y<R1Y+9);
wire c_B1=(x>=HP_BX+204&&x<HP_BX+207&&y>=R1Y&&y<R1Y+9)||(x>=HP_BX+207&&x<HP_BX+212&&y>=R1Y&&y<R1Y+2)||(x>=HP_BX+212&&x<HP_BX+214&&y>=R1Y+2&&y<R1Y+5)||(x>=HP_BX+207&&x<HP_BX+212&&y>=R1Y+4&&y<R1Y+6)||(x>=HP_BX+212&&x<HP_BX+214&&y>=R1Y+5&&y<R1Y+8)||(x>=HP_BX+207&&x<HP_BX+212&&y>=R1Y+7&&y<R1Y+9);
wire c_M1=(x>=HP_BX+216&&x<HP_BX+219&&y>=R1Y&&y<R1Y+9)||(x>=HP_BX+227&&x<HP_BX+230&&y>=R1Y&&y<R1Y+9)||(x>=HP_BX+219&&x<HP_BX+222&&y>=R1Y&&y<R1Y+5)||(x>=HP_BX+224&&x<HP_BX+227&&y>=R1Y&&y<R1Y+5)||(x>=HP_BX+222&&x<HP_BX+224&&y>=R1Y+1&&y<R1Y+6);
wire c_I1=(x>=HP_BX+232&&x<HP_BX+239&&y>=R1Y&&y<R1Y+2)||(x>=HP_BX+232&&x<HP_BX+239&&y>=R1Y+7&&y<R1Y+9)||(x>=HP_BX+235&&x<HP_BX+237&&y>=R1Y+2&&y<R1Y+7);
wire c_T1=(x>=HP_BX+241&&x<HP_BX+248&&y>=R1Y&&y<R1Y+2)||(x>=HP_BX+244&&x<HP_BX+246&&y>=R1Y+2&&y<R1Y+9);

wire row1_px = c_K1|c_E1|c_Y1|c_01|c_C1|c_Y1b|c_C1b|c_L1b|c_E1b|c_SL1|c_H1|c_O1|c_L1|c_D1|c_S1|c_U1|c_B1|c_M1|c_I1|c_T1;
wire c_K2=(x>=HP_BX+14&&x<HP_BX+17&&y>=R2Y&&y<R2Y+9)||(x>=HP_BX+17&&x<HP_BX+21&&y>=R2Y+3&&y<R2Y+6)||(x>=HP_BX+18&&x<HP_BX+23&&y>=R2Y&&y<R2Y+4)||(x>=HP_BX+18&&x<HP_BX+23&&y>=R2Y+5&&y<R2Y+9);
wire c_E2=(x>=HP_BX+25&&x<HP_BX+28&&y>=R2Y&&y<R2Y+9)||(x>=HP_BX+28&&x<HP_BX+35&&y>=R2Y&&y<R2Y+2)||(x>=HP_BX+28&&x<HP_BX+33&&y>=R2Y+4&&y<R2Y+6)||(x>=HP_BX+28&&x<HP_BX+35&&y>=R2Y+7&&y<R2Y+9);
wire c_Y2=(x>=HP_BX+37&&x<HP_BX+40&&y>=R2Y&&y<R2Y+5)||(x>=HP_BX+44&&x<HP_BX+47&&y>=R2Y&&y<R2Y+5)||(x>=HP_BX+40&&x<HP_BX+44&&y>=R2Y+3&&y<R2Y+6)||(x>=HP_BX+41&&x<HP_BX+43&&y>=R2Y+5&&y<R2Y+9);
wire c_12=(x>=HP_BX+51&&x<HP_BX+54&&y>=R2Y&&y<R2Y+9)||(x>=HP_BX+49&&x<HP_BX+51&&y>=R2Y+1&&y<R2Y+4)||(x>=HP_BX+49&&x<HP_BX+56&&y>=R2Y+7&&y<R2Y+9);
wire c_C2=(x>=HP_BX+70&&x<HP_BX+77&&y>=R2Y&&y<R2Y+2)||(x>=HP_BX+70&&x<HP_BX+77&&y>=R2Y+7&&y<R2Y+9)||(x>=HP_BX+70&&x<HP_BX+72&&y>=R2Y+2&&y<R2Y+7);
wire c_U2=(x>=HP_BX+79&&x<HP_BX+81&&y>=R2Y&&y<R2Y+7)||(x>=HP_BX+85&&x<HP_BX+87&&y>=R2Y&&y<R2Y+7)||(x>=HP_BX+79&&x<HP_BX+87&&y>=R2Y+7&&y<R2Y+9);
wire c_R2=(x>=HP_BX+89&&x<HP_BX+92&&y>=R2Y&&y<R2Y+9)||(x>=HP_BX+92&&x<HP_BX+97&&y>=R2Y&&y<R2Y+2)||(x>=HP_BX+97&&x<HP_BX+99&&y>=R2Y+2&&y<R2Y+5)||(x>=HP_BX+92&&x<HP_BX+97&&y>=R2Y+4&&y<R2Y+6)||(x>=HP_BX+95&&x<HP_BX+99&&y>=R2Y+6&&y<R2Y+9);
wire c_S2=(x>=HP_BX+101&&x<HP_BX+108&&y>=R2Y&&y<R2Y+2)||(x>=HP_BX+101&&x<HP_BX+103&&y>=R2Y+2&&y<R2Y+5)||(x>=HP_BX+101&&x<HP_BX+108&&y>=R2Y+4&&y<R2Y+6)||(x>=HP_BX+106&&x<HP_BX+108&&y>=R2Y+5&&y<R2Y+8)||(x>=HP_BX+101&&x<HP_BX+108&&y>=R2Y+7&&y<R2Y+9);
wire c_O2=(x>=HP_BX+110&&x<HP_BX+117&&y>=R2Y&&y<R2Y+2)||(x>=HP_BX+110&&x<HP_BX+117&&y>=R2Y+7&&y<R2Y+9)||(x>=HP_BX+110&&x<HP_BX+112&&y>=R2Y+2&&y<R2Y+7)||(x>=HP_BX+115&&x<HP_BX+117&&y>=R2Y+2&&y<R2Y+7);
wire c_R2b=(x>=HP_BX+119&&x<HP_BX+122&&y>=R2Y&&y<R2Y+9)||(x>=HP_BX+122&&x<HP_BX+127&&y>=R2Y&&y<R2Y+2)||(x>=HP_BX+127&&x<HP_BX+129&&y>=R2Y+2&&y<R2Y+5)||(x>=HP_BX+122&&x<HP_BX+127&&y>=R2Y+4&&y<R2Y+6)||(x>=HP_BX+125&&x<HP_BX+129&&y>=R2Y+6&&y<R2Y+9);
wire c_M2=(x>=HP_BX+145&&x<HP_BX+148&&y>=R2Y&&y<R2Y+9)||(x>=HP_BX+156&&x<HP_BX+159&&y>=R2Y&&y<R2Y+9)||(x>=HP_BX+148&&x<HP_BX+151&&y>=R2Y&&y<R2Y+5)||(x>=HP_BX+153&&x<HP_BX+156&&y>=R2Y&&y<R2Y+5)||(x>=HP_BX+151&&x<HP_BX+153&&y>=R2Y+1&&y<R2Y+6);
wire c_O2b=(x>=HP_BX+161&&x<HP_BX+168&&y>=R2Y&&y<R2Y+2)||(x>=HP_BX+161&&x<HP_BX+168&&y>=R2Y+7&&y<R2Y+9)||(x>=HP_BX+161&&x<HP_BX+163&&y>=R2Y+2&&y<R2Y+7)||(x>=HP_BX+166&&x<HP_BX+168&&y>=R2Y+2&&y<R2Y+7);
wire c_V2=(x>=HP_BX+170&&x<HP_BX+173&&y>=R2Y&&y<R2Y+6)||(x>=HP_BX+179&&x<HP_BX+182&&y>=R2Y&&y<R2Y+6)||(x>=HP_BX+173&&x<HP_BX+176&&y>=R2Y+5&&y<R2Y+9)||(x>=HP_BX+176&&x<HP_BX+179&&y>=R2Y+5&&y<R2Y+9);
wire c_E2b=(x>=HP_BX+184&&x<HP_BX+187&&y>=R2Y&&y<R2Y+9)||(x>=HP_BX+187&&x<HP_BX+194&&y>=R2Y&&y<R2Y+2)||(x>=HP_BX+187&&x<HP_BX+192&&y>=R2Y+4&&y<R2Y+6)||(x>=HP_BX+187&&x<HP_BX+194&&y>=R2Y+7&&y<R2Y+9);

wire row2_px = c_K2|c_E2|c_Y2|c_12|c_C2|c_U2|c_R2|c_S2|c_O2|c_R2b|c_M2|c_O2b|c_V2|c_E2b;
wire c_K3=(x>=HP_BX+14&&x<HP_BX+17&&y>=R3Y&&y<R3Y+9)||(x>=HP_BX+17&&x<HP_BX+21&&y>=R3Y+3&&y<R3Y+6)||(x>=HP_BX+18&&x<HP_BX+23&&y>=R3Y&&y<R3Y+4)||(x>=HP_BX+18&&x<HP_BX+23&&y>=R3Y+5&&y<R3Y+9);
wire c_E3=(x>=HP_BX+25&&x<HP_BX+28&&y>=R3Y&&y<R3Y+9)||(x>=HP_BX+28&&x<HP_BX+35&&y>=R3Y&&y<R3Y+2)||(x>=HP_BX+28&&x<HP_BX+33&&y>=R3Y+4&&y<R3Y+6)||(x>=HP_BX+28&&x<HP_BX+35&&y>=R3Y+7&&y<R3Y+9);
wire c_Y3=(x>=HP_BX+37&&x<HP_BX+40&&y>=R3Y&&y<R3Y+5)||(x>=HP_BX+44&&x<HP_BX+47&&y>=R3Y&&y<R3Y+5)||(x>=HP_BX+40&&x<HP_BX+44&&y>=R3Y+3&&y<R3Y+6)||(x>=HP_BX+41&&x<HP_BX+43&&y>=R3Y+5&&y<R3Y+9);
wire c_23=(x>=HP_BX+49&&x<HP_BX+56&&y>=R3Y&&y<R3Y+2)||(x>=HP_BX+54&&x<HP_BX+56&&y>=R3Y+2&&y<R3Y+5)||(x>=HP_BX+49&&x<HP_BX+56&&y>=R3Y+4&&y<R3Y+6)||(x>=HP_BX+49&&x<HP_BX+51&&y>=R3Y+5&&y<R3Y+8)||(x>=HP_BX+49&&x<HP_BX+56&&y>=R3Y+7&&y<R3Y+9);
wire c_S3=(x>=HP_BX+70&&x<HP_BX+77&&y>=R3Y&&y<R3Y+2)||(x>=HP_BX+70&&x<HP_BX+72&&y>=R3Y+2&&y<R3Y+5)||(x>=HP_BX+70&&x<HP_BX+77&&y>=R3Y+4&&y<R3Y+6)||(x>=HP_BX+75&&x<HP_BX+77&&y>=R3Y+5&&y<R3Y+8)||(x>=HP_BX+70&&x<HP_BX+77&&y>=R3Y+7&&y<R3Y+9);
wire c_U3=(x>=HP_BX+79&&x<HP_BX+81&&y>=R3Y&&y<R3Y+7)||(x>=HP_BX+85&&x<HP_BX+87&&y>=R3Y&&y<R3Y+7)||(x>=HP_BX+79&&x<HP_BX+87&&y>=R3Y+7&&y<R3Y+9);
wire c_B3=(x>=HP_BX+89&&x<HP_BX+92&&y>=R3Y&&y<R3Y+9)||(x>=HP_BX+92&&x<HP_BX+97&&y>=R3Y&&y<R3Y+2)||(x>=HP_BX+97&&x<HP_BX+99&&y>=R3Y+2&&y<R3Y+5)||(x>=HP_BX+92&&x<HP_BX+97&&y>=R3Y+4&&y<R3Y+6)||(x>=HP_BX+97&&x<HP_BX+99&&y>=R3Y+5&&y<R3Y+8)||(x>=HP_BX+92&&x<HP_BX+97&&y>=R3Y+7&&y<R3Y+9);
wire c_M3=(x>=HP_BX+101&&x<HP_BX+104&&y>=R3Y&&y<R3Y+9)||(x>=HP_BX+112&&x<HP_BX+115&&y>=R3Y&&y<R3Y+9)||(x>=HP_BX+104&&x<HP_BX+107&&y>=R3Y&&y<R3Y+5)||(x>=HP_BX+109&&x<HP_BX+112&&y>=R3Y&&y<R3Y+5)||(x>=HP_BX+107&&x<HP_BX+109&&y>=R3Y+1&&y<R3Y+6);
wire c_I3=(x>=HP_BX+117&&x<HP_BX+124&&y>=R3Y&&y<R3Y+2)||(x>=HP_BX+117&&x<HP_BX+124&&y>=R3Y+7&&y<R3Y+9)||(x>=HP_BX+120&&x<HP_BX+122&&y>=R3Y+2&&y<R3Y+7);
wire c_T3=(x>=HP_BX+126&&x<HP_BX+133&&y>=R3Y&&y<R3Y+2)||(x>=HP_BX+129&&x<HP_BX+131&&y>=R3Y+2&&y<R3Y+9);
wire c_R3=(x>=HP_BX+149&&x<HP_BX+152&&y>=R3Y&&y<R3Y+9)||(x>=HP_BX+152&&x<HP_BX+157&&y>=R3Y&&y<R3Y+2)||(x>=HP_BX+157&&x<HP_BX+159&&y>=R3Y+2&&y<R3Y+5)||(x>=HP_BX+152&&x<HP_BX+157&&y>=R3Y+4&&y<R3Y+6)||(x>=HP_BX+155&&x<HP_BX+159&&y>=R3Y+6&&y<R3Y+9);
wire c_O3=(x>=HP_BX+161&&x<HP_BX+168&&y>=R3Y&&y<R3Y+2)||(x>=HP_BX+161&&x<HP_BX+168&&y>=R3Y+7&&y<R3Y+9)||(x>=HP_BX+161&&x<HP_BX+163&&y>=R3Y+2&&y<R3Y+7)||(x>=HP_BX+166&&x<HP_BX+168&&y>=R3Y+2&&y<R3Y+7);
wire c_W3=(x>=HP_BX+170&&x<HP_BX+173&&y>=R3Y&&y<R3Y+7)||(x>=HP_BX+181&&x<HP_BX+184&&y>=R3Y&&y<R3Y+7)||(x>=HP_BX+173&&x<HP_BX+176&&y>=R3Y+6&&y<R3Y+9)||(x>=HP_BX+178&&x<HP_BX+181&&y>=R3Y+6&&y<R3Y+9)||(x>=HP_BX+176&&x<HP_BX+178&&y>=R3Y+7&&y<R3Y+9);

wire row3_px = c_K3|c_E3|c_Y3|c_23|c_S3|c_U3|c_B3|c_M3|c_I3|c_T3|c_R3|c_O3|c_W3;
wire c_K4=(x>=HP_BX+14&&x<HP_BX+17&&y>=R4Y&&y<R4Y+9)||(x>=HP_BX+17&&x<HP_BX+21&&y>=R4Y+3&&y<R4Y+6)||(x>=HP_BX+18&&x<HP_BX+23&&y>=R4Y&&y<R4Y+4)||(x>=HP_BX+18&&x<HP_BX+23&&y>=R4Y+5&&y<R4Y+9);
wire c_E4=(x>=HP_BX+25&&x<HP_BX+28&&y>=R4Y&&y<R4Y+9)||(x>=HP_BX+28&&x<HP_BX+35&&y>=R4Y&&y<R4Y+2)||(x>=HP_BX+28&&x<HP_BX+33&&y>=R4Y+4&&y<R4Y+6)||(x>=HP_BX+28&&x<HP_BX+35&&y>=R4Y+7&&y<R4Y+9);
wire c_Y4=(x>=HP_BX+37&&x<HP_BX+40&&y>=R4Y&&y<R4Y+5)||(x>=HP_BX+44&&x<HP_BX+47&&y>=R4Y&&y<R4Y+5)||(x>=HP_BX+40&&x<HP_BX+44&&y>=R4Y+3&&y<R4Y+6)||(x>=HP_BX+41&&x<HP_BX+43&&y>=R4Y+5&&y<R4Y+9);
wire c_34=(x>=HP_BX+49&&x<HP_BX+56&&y>=R4Y&&y<R4Y+2)||(x>=HP_BX+49&&x<HP_BX+56&&y>=R4Y+4&&y<R4Y+6)||(x>=HP_BX+49&&x<HP_BX+56&&y>=R4Y+7&&y<R4Y+9)||(x>=HP_BX+54&&x<HP_BX+56&&y>=R4Y+2&&y<R4Y+4)||(x>=HP_BX+54&&x<HP_BX+56&&y>=R4Y+6&&y<R4Y+7);
wire c_EQ4=(x>=HP_BX+60&&x<HP_BX+68&&y>=R4Y+3&&y<R4Y+5)||(x>=HP_BX+60&&x<HP_BX+68&&y>=R4Y+6&&y<R4Y+8);
wire c_N4=(x>=HP_BX+72&&x<HP_BX+75&&y>=R4Y&&y<R4Y+9)||(x>=HP_BX+83&&x<HP_BX+86&&y>=R4Y&&y<R4Y+9)||(x>=HP_BX+75&&x<HP_BX+78&&y>=R4Y&&y<R4Y+4)||(x>=HP_BX+78&&x<HP_BX+81&&y>=R4Y+3&&y<R4Y+7)||(x>=HP_BX+81&&x<HP_BX+83&&y>=R4Y+6&&y<R4Y+9);
wire c_E4b=(x>=HP_BX+88&&x<HP_BX+91&&y>=R4Y&&y<R4Y+9)||(x>=HP_BX+91&&x<HP_BX+98&&y>=R4Y&&y<R4Y+2)||(x>=HP_BX+91&&x<HP_BX+96&&y>=R4Y+4&&y<R4Y+6)||(x>=HP_BX+91&&x<HP_BX+98&&y>=R4Y+7&&y<R4Y+9);
wire c_W4=(x>=HP_BX+100&&x<HP_BX+103&&y>=R4Y&&y<R4Y+7)||(x>=HP_BX+111&&x<HP_BX+114&&y>=R4Y&&y<R4Y+7)||(x>=HP_BX+103&&x<HP_BX+106&&y>=R4Y+6&&y<R4Y+9)||(x>=HP_BX+108&&x<HP_BX+111&&y>=R4Y+6&&y<R4Y+9)||(x>=HP_BX+106&&x<HP_BX+108&&y>=R4Y+7&&y<R4Y+9);
wire c_G4=(x>=HP_BX+118&&x<HP_BX+125&&y>=R4Y&&y<R4Y+2)||(x>=HP_BX+118&&x<HP_BX+125&&y>=R4Y+7&&y<R4Y+9)||(x>=HP_BX+118&&x<HP_BX+120&&y>=R4Y+2&&y<R4Y+7)||(x>=HP_BX+122&&x<HP_BX+125&&y>=R4Y+5&&y<R4Y+7);
wire c_A4=(x>=HP_BX+127&&x<HP_BX+134&&y>=R4Y&&y<R4Y+2)||(x>=HP_BX+127&&x<HP_BX+129&&y>=R4Y+2&&y<R4Y+9)||(x>=HP_BX+132&&x<HP_BX+134&&y>=R4Y+2&&y<R4Y+9)||(x>=HP_BX+127&&x<HP_BX+134&&y>=R4Y+4&&y<R4Y+6);
wire c_M4=(x>=HP_BX+136&&x<HP_BX+139&&y>=R4Y&&y<R4Y+9)||(x>=HP_BX+147&&x<HP_BX+150&&y>=R4Y&&y<R4Y+9)||(x>=HP_BX+139&&x<HP_BX+142&&y>=R4Y&&y<R4Y+5)||(x>=HP_BX+144&&x<HP_BX+147&&y>=R4Y&&y<R4Y+5)||(x>=HP_BX+142&&x<HP_BX+144&&y>=R4Y+1&&y<R4Y+6);
wire c_E4c=(x>=HP_BX+152&&x<HP_BX+155&&y>=R4Y&&y<R4Y+9)||(x>=HP_BX+155&&x<HP_BX+162&&y>=R4Y&&y<R4Y+2)||(x>=HP_BX+155&&x<HP_BX+160&&y>=R4Y+4&&y<R4Y+6)||(x>=HP_BX+155&&x<HP_BX+162&&y>=R4Y+7&&y<R4Y+9);

wire row4_px = c_K4|c_E4|c_Y4|c_34|c_EQ4|c_N4|c_E4b|c_W4|c_G4|c_A4|c_M4|c_E4c;
wire leg_g =visible&&in_start&&x>=HP_BX+75 &&x<HP_BX+95 &&y>=R5Y+14&&y<R5Y+34;
wire leg_y =visible&&in_start&&x>=HP_BX+205&&x<HP_BX+225&&y>=R5Y+14&&y<R5Y+34;
wire leg_gr=visible&&in_start&&x>=HP_BX+335&&x<HP_BX+355&&y>=R5Y+14&&y<R5Y+34;
wire leg_w =visible&&in_start&&x>=HP_BX+465&&x<HP_BX+485&&y>=R5Y+14&&y<R5Y+34;

wire all_leg_lines = 1'b0;

wire all_controls_px = visible&&in_start&&(row1_px|row2_px|row3_px|row4_px);
wire [9:0] wipe_f=trans_cnt[24:15];
wire wipe_px=({1'b0,x}+{1'b0,y})<{1'b0,wipe_f};
reg [9:0] R,G,B;
always @(*) begin
 R=PAL_BG_R; G=PAL_BG_G; B=PAL_BG_B;
 if (x>=X0&&x<X0+TILE_W&&y>=Y0&&y<Y0+TILE_H) begin R=r0R0;G=r0G0;B=r0B0;end
 if (x>=X0+STEP_X&&x<X0+STEP_X+TILE_W&&y>=Y0&&y<Y0+TILE_H) begin R=r0R1;G=r0G1;B=r0B1;end
 if (x>=X0+(2*STEP_X)&&x<X0+(2*STEP_X)+TILE_W&&y>=Y0&&y<Y0+TILE_H) begin R=r0R2;G=r0G2;B=r0B2;end
 if (x>=X0+(3*STEP_X)&&x<X0+(3*STEP_X)+TILE_W&&y>=Y0&&y<Y0+TILE_H) begin R=r0R3;G=r0G3;B=r0B3;end
 if (x>=X0&&x<X0+TILE_W&&y>=Y0+STEP_Y&&y<Y0+STEP_Y+TILE_H) begin R=r1R0;G=r1G0;B=r1B0;end
 if (x>=X0+STEP_X&&x<X0+STEP_X+TILE_W&&y>=Y0+STEP_Y&&y<Y0+STEP_Y+TILE_H) begin R=r1R1;G=r1G1;B=r1B1;end
 if (x>=X0+(2*STEP_X)&&x<X0+(2*STEP_X)+TILE_W&&y>=Y0+STEP_Y&&y<Y0+STEP_Y+TILE_H) begin R=r1R2;G=r1G2;B=r1B2;end
 if (x>=X0+(3*STEP_X)&&x<X0+(3*STEP_X)+TILE_W&&y>=Y0+STEP_Y&&y<Y0+STEP_Y+TILE_H) begin R=r1R3;G=r1G3;B=r1B3;end
 if (x>=X0&&x<X0+TILE_W&&y>=Y0+(2*STEP_Y)&&y<Y0+(2*STEP_Y)+TILE_H) begin R=r2R0;G=r2G0;B=r2B0;end
 if (x>=X0+STEP_X&&x<X0+STEP_X+TILE_W&&y>=Y0+(2*STEP_Y)&&y<Y0+(2*STEP_Y)+TILE_H) begin R=r2R1;G=r2G1;B=r2B1;end
 if (x>=X0+(2*STEP_X)&&x<X0+(2*STEP_X)+TILE_W&&y>=Y0+(2*STEP_Y)&&y<Y0+(2*STEP_Y)+TILE_H) begin R=r2R2;G=r2G2;B=r2B2;end
 if (x>=X0+(3*STEP_X)&&x<X0+(3*STEP_X)+TILE_W&&y>=Y0+(2*STEP_Y)&&y<Y0+(2*STEP_Y)+TILE_H) begin R=r2R3;G=r2G3;B=r2B3;end
 if (x>=X0&&x<X0+TILE_W&&y>=Y0+(3*STEP_Y)&&y<Y0+(3*STEP_Y)+TILE_H) begin R=r3R0;G=r3G0;B=r3B0;end
 if (x>=X0+STEP_X&&x<X0+STEP_X+TILE_W&&y>=Y0+(3*STEP_Y)&&y<Y0+(3*STEP_Y)+TILE_H) begin R=r3R1;G=r3G1;B=r3B1;end
 if (x>=X0+(2*STEP_X)&&x<X0+(2*STEP_X)+TILE_W&&y>=Y0+(3*STEP_Y)&&y<Y0+(3*STEP_Y)+TILE_H) begin R=r3R2;G=r3G2;B=r3B2;end
 if (x>=X0+(3*STEP_X)&&x<X0+(3*STEP_X)+TILE_W&&y>=Y0+(3*STEP_Y)&&y<Y0+(3*STEP_Y)+TILE_H) begin R=r3R3;G=r3G3;B=r3B3;end
 if (x>=X0&&x<X0+TILE_W&&y>=Y0+(4*STEP_Y)&&y<Y0+(4*STEP_Y)+TILE_H) begin R=r4R0;G=r4G0;B=r4B0;end
 if (x>=X0+STEP_X&&x<X0+STEP_X+TILE_W&&y>=Y0+(4*STEP_Y)&&y<Y0+(4*STEP_Y)+TILE_H) begin R=r4R1;G=r4G1;B=r4B1;end
 if (x>=X0+(2*STEP_X)&&x<X0+(2*STEP_X)+TILE_W&&y>=Y0+(4*STEP_Y)&&y<Y0+(4*STEP_Y)+TILE_H) begin R=r4R2;G=r4G2;B=r4B2;end
 if (x>=X0+(3*STEP_X)&&x<X0+(3*STEP_X)+TILE_W&&y>=Y0+(4*STEP_Y)&&y<Y0+(4*STEP_Y)+TILE_H) begin R=r4R3;G=r4G3;B=r4B3;end
 if (x>=X0&&x<X0+TILE_W&&y>=Y0+(5*STEP_Y)&&y<Y0+(5*STEP_Y)+TILE_H) begin R=r5R0;G=r5G0;B=r5B0;end
 if (x>=X0+STEP_X&&x<X0+STEP_X+TILE_W&&y>=Y0+(5*STEP_Y)&&y<Y0+(5*STEP_Y)+TILE_H) begin R=r5R1;G=r5G1;B=r5B1;end
 if (x>=X0+(2*STEP_X)&&x<X0+(2*STEP_X)+TILE_W&&y>=Y0+(5*STEP_Y)&&y<Y0+(5*STEP_Y)+TILE_H) begin R=r5R2;G=r5G2;B=r5B2;end
 if (x>=X0+(3*STEP_X)&&x<X0+(3*STEP_X)+TILE_W&&y>=Y0+(5*STEP_Y)&&y<Y0+(5*STEP_Y)+TILE_H) begin R=r5R3;G=r5G3;B=r5B3;end
 if (sum_box) begin R=PAL_BG_R; G=PAL_BG_G+10'h020; B=PAL_BG_B+10'h050;end
 if (win_box&&!win_bdr) begin R=10'h028;G=10'h090;B=10'h038;end
 if (win_bdr) begin R=PAL_LIGHT_R;G=PAL_LIGHT_G;B=PAL_LIGHT_B;end
 if (lose_box&&!lose_bdr) begin R=PAL_DARK_R+10'h040;G=PAL_DARK_G;B=PAL_DARK_B;end
 if (lose_bdr) begin R=PAL_LIGHT_R;G=PAL_LIGHT_G;B=PAL_LIGHT_B;end
end
wire [9:0] gR=
 win_box ? (win_bdr?10'h3FF : conf_dot?conf_R : win_text?10'h3FF : win_sub?10'hFFF : 10'h028) :
 lose_box ? (lose_bdr?10'h3FF : lose_text?10'h3FF : lose_sub?10'hFFF : lose_deco?10'h3FF : 10'h200) :
 title_pixel?10'h3FF:sum_box_border?PAL_MID_R:
 sum_label_pixels?10'h3FF:sum_digit_pixels?10'h3FF:
 cursor_pixel?10'h3FF:submitted_digit_pixels?PAL_DARK_F:
 current_locked_digit_pixels?PAL_DARK_F:current_editable_digit_pixels?PAL_DARK_F:
 current_green_tile?COL_GREEN_R:R;
wire [9:0] gG=
 win_box ? (win_bdr?10'h3FF : conf_dot?conf_G : win_text?10'h3FF : win_sub?10'hFFF : 10'h180) :
 lose_box ? (lose_bdr?10'h3FF : lose_text?10'h3FF : lose_sub?10'hFFF : lose_deco?10'h3FF : 10'h030) :
 title_pixel?10'h3FF:sum_box_border?PAL_MID_G:
 sum_label_pixels?10'h3FF:sum_digit_pixels?10'h3FF:
 cursor_pixel?10'h000:submitted_digit_pixels?PAL_DARK_FF:
 current_locked_digit_pixels?PAL_DARK_FF:current_editable_digit_pixels?PAL_DARK_FF:
 current_green_tile?COL_GREEN_G:G;
wire [9:0] gB=
 win_box ? (win_bdr?10'h3FF : conf_dot?conf_B : win_text?10'h3FF : win_sub?10'hFFF : 10'h038) :
 lose_box ? (lose_bdr?10'h3FF : lose_text?10'h3FF : lose_sub?10'hFFF : lose_deco?10'h3FF : 10'h030) :
 title_pixel?10'h3FF:sum_box_border?PAL_MID_B:
 sum_label_pixels?10'h3FF:sum_digit_pixels?10'h3FF:
 cursor_pixel?10'h000:submitted_digit_pixels?PAL_DARK_FFF:
 current_locked_digit_pixels?PAL_DARK_FFF:current_editable_digit_pixels?PAL_DARK_FFF:
 current_green_tile?COL_GREEN_B:B;
wire [9:0] sR=
 big_title?bt_Rc:bt_ul?PAL_MID_R:(subtitle_px&&subtitle_blink)?PAL_LIGHT_R:
 how_bdr?PAL_MID_R:how_sep?PAL_MID_R:how_hdr?PAL_LIGHT_R:
 all_controls_px?PAL_DARK_R:
 all_leg_lines?PAL_MID_R:
 leg_g?COL_GREEN_R:leg_y?COL_YELLOW_R:
 leg_gr?COL_GREY_R:leg_w?COL_WHITE_R:
 how_box?PAL_BG_R:PAL_BG_R;
wire [9:0] sG=
 big_title?bt_Gc:bt_ul?PAL_MID_G:(subtitle_px&&subtitle_blink)?PAL_LIGHT_G:
 how_bdr?PAL_MID_G:how_sep?PAL_MID_G:how_hdr?PAL_LIGHT_G:
 all_controls_px?PAL_DARK_G:
 all_leg_lines?PAL_MID_G:
 leg_g?COL_GREEN_G:leg_y?COL_YELLOW_G:
 leg_gr?COL_GREY_G:leg_w?COL_WHITE_G:
 how_box?PAL_BG_G:PAL_BG_G;
wire [9:0] sB=
 big_title?bt_Bc:bt_ul?PAL_MID_B:(subtitle_px&&subtitle_blink)?PAL_LIGHT_B:
 how_bdr?PAL_MID_B:how_sep?PAL_MID_B:how_hdr?PAL_LIGHT_B:
 all_controls_px?PAL_DARK_B:
 all_leg_lines?PAL_MID_B:
 leg_g?COL_GREEN_B:leg_y?COL_YELLOW_B:
 leg_gr?COL_GREY_B:leg_w?COL_WHITE_B:
 how_box?PAL_BG_B:PAL_BG_B;
wire [9:0] tR=wipe_px?PAL_BG_R:sR;
wire [9:0] tG=wipe_px?PAL_BG_G:sG;
wire [9:0] tB=wipe_px?PAL_BG_B:sB;

assign VGA_R=visible?(in_game?gR:(in_transition?tR:sR)):10'h000;
assign VGA_G=visible?(in_game?gG:(in_transition?tG:sG)):10'h000;
assign VGA_B=visible?(in_game?gB:(in_transition?tB:sB)):10'h000;

endmodule