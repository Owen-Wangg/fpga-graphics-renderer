module task3 (
    input logic CLOCK_50,
    input logic [3:0] KEY,
    input logic [9:0] SW,
    output logic [9:0] LEDR,
    output logic [6:0] HEX0,
    output logic [6:0] HEX1,
    output logic [6:0] HEX2,
    output logic [6:0] HEX3,
    output logic [6:0] HEX4,
    output logic [6:0] HEX5,
    output logic [7:0] VGA_R,
    output logic [7:0] VGA_G,
    output logic [7:0] VGA_B,
    output logic VGA_HS,
    output logic VGA_VS,
    output logic VGA_CLK,
    output logic [7:0] VGA_X,
    output logic [6:0] VGA_Y,
    output logic [2:0] VGA_COLOUR,
    output logic VGA_PLOT
);

  // instantiate and connect the VGA adapter and your module
  logic start, done, plot;
  logic [2:0] colour;
  logic [9:0] VGA_R_10, VGA_G_10, VGA_B_10;
  logic VGA_BLANK, VGA_SYNC;
  logic [7:0] x;
  logic [6:0] y;

  circle circle_u0 (
      .clk(CLOCK_50),
      .rst_n(KEY[3]),
      .colour(3'b010),  //green
      .centre_x(8'd80),
      .centre_y(7'd60),
      .radius(8'd40),
      .start(start),
      .done(done),
      .vga_x(x),
      .vga_y(y),
      .vga_colour(colour),
      .vga_plot(plot)
  );

  vga_adapter #(
      .RESOLUTION("160x120")
  ) vga_u0 (
      .resetn(KEY[3]),
      .clock(CLOCK_50),
      .colour(colour),
      .x(x),
      .y(y),
      .plot(plot),
      .VGA_R(VGA_R_10),
      .VGA_G(VGA_G_10),
      .VGA_B(VGA_B_10),
      .*
  );

fillscreen fill_u0 (
    .clk(CLOCK_50),
    .rst_n(KEY[3]),
    .colour(3'b000),    //black
    .start(start),
    .done(done),
    .vga_x(x),
    .vga_y(y),
    .vga_colour(colour),
    .vga_plot(plot)
  );

  // outputs
  assign start = ~KEY[0];
  assign HEX0 = done ? 7'b0110000 : 7'b1111110;
  assign VGA_R = VGA_R_10[9:2];
  assign VGA_G = VGA_G_10[9:2];
  assign VGA_B = VGA_B_10[9:2];
  assign VGA_X = x;
  assign VGA_Y = y;
  assign VGA_PLOT = plot;
  assign VGA_COLOUR = colour;

endmodule : task3
