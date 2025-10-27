module task4 (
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
  logic [2:0] colour, colour_in;
  logic start, plot, reset;
  logic [9:0] VGA_R_10, VGA_G_10, VGA_B_10;
  logic VGA_BLANK, VGA_SYNC;
  logic [7:0] x;
  logic [6:0] y;

  //fillscreen logics
  logic done_fill, plot_fill;
  logic [2:0] colour_fill;
  logic [7:0] x_fill;
  logic [6:0] y_fill;


  //triangle logics
  logic done, plot_reuleaux;
  logic [2:0] colour_reuleaux;
  logic [7:0] x_reuleaux;
  logic [6:0] y_reuleaux;
  logic [7:0] diameter = 8'd80;
  logic [7:0] centre_x = 8'd80;
  logic [6:0] centre_y = 7'd60;

  reuleaux reuleaux_u0 (
      .clk(CLOCK_50),
      .rst_n(reset),
      .colour(colour_in),
      .centre_x(centre_x),
      .centre_y(centre_y),
      .diameter(diameter),
      .start(start),
      .done(done),
      .vga_x(x_reuleaux),
      .vga_y(y_reuleaux),
      .vga_colour(colour_reuleaux),
      .vga_plot(plot_reuleaux)
  );

  fillscreen fill_u0 (
      .clk(CLOCK_50),
      .rst_n(reset),
      .colour(3'b000),  //black
      .start(),
      .done(done_fill),
      .vga_x(x_fill),
      .vga_y(y_fill),
      .vga_colour(colour_fill),
      .vga_plot(plot_fill)
  );

  vga_adapter #(
      .RESOLUTION("160x120")
  ) vga_u0 (
      .resetn(reset),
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

  always_comb begin : VGA_ADAPTER_INPUTS
    if (!done_fill) begin
      x = x_fill;
      y = y_fill;
      colour = colour_fill;
      plot = plot_fill;
    end else begin
      x = x_reuleaux;
      y = y_reuleaux;
      colour = colour_reuleaux;
      plot = plot_reuleaux;
    end
  end

  always_ff @(negedge reset or posedge CLOCK_50) begin
    if (~reset) colour_in <= 3'b010;  // default color on reset
    else if (done) colour_in <= SW[2:0];  //otherwise use SW
  end

  // always_ff @(negedge KEY[2] or negedge KEY[1] or negedge reset) begin
  //   if (~reset) diameter <= 8'd80;  // default color on reset
  //   else if (~KEY[2]) diameter <= diameter - 2;
  //   else if (~KEY[1]) diameter <= diameter + 2;
  // end

  // outputs
  assign reset = KEY[3];
  assign start = (~KEY[0] & done) ^ (done_fill);
  assign LEDR[0] = done ? 1 : 0;
  assign VGA_R = VGA_R_10[9:2];
  assign VGA_G = VGA_G_10[9:2];
  assign VGA_B = VGA_B_10[9:2];
  assign VGA_X = x;
  assign VGA_Y = y;
  assign VGA_PLOT = plot;
  assign VGA_COLOUR = colour;

endmodule : task4
