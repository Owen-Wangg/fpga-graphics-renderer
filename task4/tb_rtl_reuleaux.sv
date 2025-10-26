module tb_rtl_reuleaux ();

  // Your testbench goes here. Our toplevel will give up after 1,000,000 ticks.
  logic clk, rst_n, start, done, vga_plot;
  logic [2:0] colour, vga_colour;
  logic [7:0] vga_x;
  logic [6:0] vga_y;
  logic [7:0] centre_x;
  logic [6:0] centre_y;
  logic [7:0] diameter;

  logic signed [8:0] c_x1, c_y1;  // right
  logic signed [8:0] c_x2, c_y2;  // left
  logic signed [8:0] c_x3, c_y3;  // top

  //Q12 precision values for floating point constants
  //Actual value is the integer/2^12.
  localparam int M_SQ3_DIV6 = 12'd1183;
  localparam int M_SQ3_DIV3 = 12'd2366;
  localparam int QSH = 12;

  //define circle centres
  // diameter has bus 8, so we choose temp so that (255*1183) fits in 20bits
  logic [7:0] half;
  logic signed [20:0] tmp1, tmp2;
  assign half = diameter >> 1;
  assign tmp1 = $signed({1'b0, diameter}) * M_SQ3_DIV6;
  assign tmp2 = $signed({1'b0, diameter}) * M_SQ3_DIV3;
  assign c_x1 = $signed({1'b0, centre_x}) + half;
  assign c_y1 = $signed({1'b0, centre_y}) + (tmp1 >>> QSH);
  assign c_x2 = $signed({1'b0, centre_x}) - half;
  assign c_y2 = $signed({1'b0, centre_y}) + (tmp1 >>> QSH);
  assign c_x3 = $signed({1'b0, centre_x});
  assign c_y3 = $signed({1'b0, centre_y}) - (tmp2 >>> QSH);
  assign radius_circle = diameter;



  //Scoreboard
  int total_pixels = 0;
  int pass_pixels = 0;
  int fail_pixels = 0;
  int state_errors = 0;
  int clkcount = 0;

  //instantiate DUT
  reuleaux DUT (
      .clk(clk),
      .rst_n(rst_n),
      .colour(colour),
      .centre_x(centre_x),
      .centre_y(centre_y),
      .diameter(diameter),
      .start(start),
      .done(done),
      .vga_x(vga_x),
      .vga_y(vga_y),
      .vga_colour(vga_colour),
      .vga_plot(vga_plot)
  );

  //Clock
  initial begin
    clk = 0;
    forever #10 clk = ~clk;
  end

  initial begin : SEQUENCE
    //init
    start = 0;
    colour = 0;
    centre_x = 8'd80;
    centre_y = 7'd60;
    diameter = 8'd80;

    //reset
    rst_n = 0;
    #20;
    $display("Reset asserted");
    assert (DUT.p_state == 3'd0)
    else begin
      $display("Expected IDLE state. Actual state: %b", DUT.p_state);
      state_errors++;
    end
    rst_n = 1;
    #10;

    //Start check
    start = 1;
    #50;
    $display("Start asserted");
    assert (DUT.p_state == 3'd1)
    else begin
      $display("Expected DRAW state. Actual state: %b", DUT.p_state);
      state_errors++;
    end

    //wait for done
    wait (done);
    $display("Done aseerted");
    assert (DUT.p_state == 3'd4)
    else begin
      $display("Expected DONE state. Actual state: %b", DUT.p_state);
      state_errors++;
    end

    //check done deassert
    #50;
    start = 0;
    $display("Deasserted start.");
    #50;
    start = 1;
    #50
    assert (!done)
    else $error("Done stuck high");

    $display("\n======================");
    $display("     TEST SUMMARY     ");
    $display("======================");
    $display("Total Pixels Tested: %0d", total_pixels);
    $display("Passes:              %0d", pass_pixels);
    $display("Fails:               %0d", fail_pixels);
    $display("State Fails:         %0d", state_errors);
    $display("CLK cycles:         %0d", clkcount);
    $display("======================\n");

    if (fail_pixels == 0 && state_errors == 0) $display("PASS");
    else $display("FAIL");
    $stop;
  end

  //check pixel out
  always_ff @(posedge clk) begin

    if (vga_plot) begin
      total_pixels++;
      clkcount++;

      //check in radius
      // assert ($abs(
      //     vga_x - centre_x
      // ) <= diameter && $abs(
      //     vga_y - centre_y
      // ) <= diameter) begin
      //   pass_pixels++;
      //   $display("pixel: x=%0d y=%0d colour=%b", vga_x, vga_y, vga_colour);
      // end else begin
      //   $error("Out of bounds at pixel: x=%0d y=%0d", vga_x, vga_y);
      //   fail_pixels++;
      // end

      //check on triangle
      unique case (DUT.p_state)
        //plot only the points on the triangle
        3'd1: begin
          assert (vga_x <= $signed({1'b0, centre_x}) && vga_y <= c_y1) pass_pixels++;
          else fail_pixels++;
        end
        3'd2: begin
          assert (vga_x >= $signed({1'b0, centre_x}) && vga_y <= c_y2) pass_pixels++;
          else fail_pixels++;
        end
        3'd3: begin
          assert (vga_y >= $signed(
              {1'b0, centre_y}
          ) && vga_x >= c_x2 && vga_x <= c_x1)
            pass_pixels++;
          else fail_pixels++;
        end
        default: $errot("Plotting out of DRAW state");
      endcase


    end
  end

endmodule : tb_rtl_reuleaux
