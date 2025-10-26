module tb_syn_task4 ();

  // Your testbench goes here. Our toplevel will give up after 1,000,000 ticks.
  timeunit 1ns; timeprecision 1ps;
  logic CLOCK_50;
  logic [3:0] KEY;
  logic [9:0] SW;
  logic [9:0] LEDR;
  logic [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
  logic [7:0] VGA_R, VGA_G, VGA_B;
  logic VGA_HS, VGA_VS, VGA_CLK;
  logic [7:0] VGA_X;
  logic [6:0] VGA_Y;
  logic [2:0] VGA_COLOUR;
  logic VGA_PLOT;

  logic signed [8:0] c_x1, c_y1;  // right
  logic signed [8:0] c_x2, c_y2;  // left
  logic signed [8:0] c_x3, c_y3;  // top
  logic [7:0] centre_x = 8'd80;
  logic [6:0] centre_y = 7'd60;
  logic [7:0] diameter = 8'd80;

  //Q12 precision values for floating point constants
  //Actual value is the integer/2^12.
  localparam int M_SQ3_DIV6 = 12'd1183;
  localparam int M_SQ3_DIV3 = 12'd2366;
  localparam int QSH = 12;

  //define circle centres
  // diameter has bus 8, so we choose temp so that (255*1183) fits in 20bits
  logic [7:0] half;
  logic signed [20:0] tmp1, tmp2;
  assign half = 8'd80 >> 1;
  assign tmp1 = $signed({1'b0, diameter}) * M_SQ3_DIV6;
  assign tmp2 = $signed({1'b0, diameter}) * M_SQ3_DIV3;
  assign c_x1 = $signed({1'b0, centre_x}) + half;
  assign c_y1 = $signed({1'b0, centre_y}) + (tmp1 >>> QSH);
  assign c_x2 = $signed({1'b0, centre_x}) - half;
  assign c_y2 = $signed({1'b0, centre_y}) + (tmp1 >>> QSH);
  assign c_x3 = $signed({1'b0, centre_x});
  assign c_y3 = $signed({1'b0, centre_y}) - (tmp2 >>> QSH);

  task4 DUT (
      .CLOCK_50(CLOCK_50),
      .KEY(KEY),
      .SW(SW),
      .LEDR(LEDR),
      .HEX0(HEX0),
      .HEX1(HEX1),
      .HEX2(HEX2),
      .HEX3(HEX3),
      .HEX4(HEX4),
      .HEX5(HEX5),
      .VGA_R(VGA_R),
      .VGA_G(VGA_G),
      .VGA_B(VGA_B),
      .VGA_HS(VGA_HS),
      .VGA_VS(VGA_VS),
      .VGA_CLK(VGA_CLK),
      .VGA_X(VGA_X),
      .VGA_Y(VGA_Y),
      .VGA_COLOUR(VGA_COLOUR),
      .VGA_PLOT(VGA_PLOT)
  );

  //clock
  initial begin
    CLOCK_50 = 0;
    forever #10 CLOCK_50 = ~CLOCK_50;
  end

  //Scoreboard
  int total_pixels = 0;
  int pass_pixels = 0;
  int fail_pixels = 0;


  initial begin
    KEY = 4'b1111;
    SW = '0;

    //reset
    KEY[3] = 0;
    #50;
    KEY[3] = 1;
    $display("Reset complete at time %0t", $time);

    //check if start affects output when drawing
    #20;
    KEY[0] = 0;
    #20;
    KEY[0] = 1;
    $display("Start asserted at time %0t", $time);

    #100;
    KEY[0] = 0;
    #20;
    KEY[0] = 1;
    $display("Start asserted at time %0t", $time);

    //Wait until done asserted
    wait (DUT.done);
    $display("Done asserted at time %0t", $time);
    //Try with diff color
    SW[2:0] = 3'b101;
    #20;
    KEY[0] = 0;
    #20;
    KEY[0] = 1;
    #40;
    $display("Start asserted at time %0t", $time);
    $display("COLOUR = %b", VGA_COLOUR);
    wait (DUT.done);

    $display("\n======================");
    $display("     TEST SUMMARY     ");
    $display("======================");
    $display("Total Pixels Tested: %0d", total_pixels);
    $display("Passes:              %0d", pass_pixels);
    $display("Fails:               %0d", fail_pixels);
    $display("======================\n");

    if (fail_pixels == 0 && total_pixels > 0) $display("PASS - All pixels drawn correctly");
    else if (total_pixels == 0) $display("FAIL - No pixels were drawn");
    else $display("FAIL - Some pixels incorrect");


    $stop;
  end

  //assert output logic from internal
  always_ff @(posedge CLOCK_50) begin
    if (VGA_PLOT) begin
      total_pixels++;

      // Assert boundaries
      if (VGA_X <= 8'd159 && VGA_Y <= 7'd119) begin
        if (VGA_COLOUR == 3'b000 || VGA_COLOUR == 3'b010) pass_pixels++;
        else fail_pixels++;
      end else begin
        fail_pixels++;
        $error("Out-of-bound pixel: X=%0d Y=%0d", VGA_X, VGA_Y);
      end
      // Display first few pixels for debugging
      if (total_pixels <= 10) begin
        $display("Time %0t: Pixel %0d - X=%0d Y=%0d Color=%3b", $time, total_pixels, VGA_X, VGA_Y,
                 VGA_COLOUR);
      end
    end
  end
endmodule : tb_syn_task4
