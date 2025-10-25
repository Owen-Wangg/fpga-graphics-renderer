module tb_rtl_task2 ();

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

  //instantiaite DUT
  task2 DUT (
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

  //Clock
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

    // Start drawing
    #50;
    KEY[0] = 0;


    // Wait until done asserted
    wait (DUT.done);
    $display("\n======================");
    $display("     TEST SUMMARY     ");
    $display("======================");
    $display("Total Pixels Tested: %0d", total_pixels);
    $display("Passes:              %0d", pass_pixels);
    $display("Fails:               %0d", fail_pixels);
    $display("======================\n");

    if (fail_pixels == 0) $display("PASS");
    else $display("FAIL");

    $stop;
  end

  //assert output logic from internal
  always_ff @(posedge CLOCK_50) begin
    if (VGA_PLOT) begin
      total_pixels++;

      assert (VGA_COLOUR === DUT.colour) pass_pixels++;
      else begin
        fail_pixels++;
        $error("Colour mismatch at X=%0d Y=%0d: got %0d expected %0d", VGA_X, VGA_Y, VGA_COLOUR,
               VGA_X[2:0]);
      end

      // Assert boundaries
      assert (VGA_X <= 32'd159 && VGA_Y <= 32'd119)
      else $error("Out-of-bound pixel: X=%0d Y=%0d", VGA_X, VGA_Y);
    end
  end

endmodule : tb_rtl_task2
