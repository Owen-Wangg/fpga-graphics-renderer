module tb_rtl_circle ();

// Your testbench goes here. Our toplevel will give up after 1,000,000 ticks.

  logic clk;
  logic rst_n;
  logic [2:0] colour;
  logic [7:0] centre_x;
  logic [6:0] centre_y;
  logic [7:0] radius;
  logic start;
  logic done;
  logic [7:0] vga_x;
  logic [6:0] vga_y;
  logic [2:0] vga_colour;
  logic vga_plot;

  //scoreboard counters
  int total_pixels = 0;
  int pass_pixels = 0;
  int fail_pixels = 0;
  int state_errors = 0;

  //instantiate DUT
  circle DUT (
    .clk(clk),
    .rst_n(rst_n),
    .colour(colour),
    .centre_x(centre_x),
    .centre_y(centre_y),
    .radius(radius),
    .start(start),
    .done(done),
    .vga_x(vga_x),
    .vga_y(vga_y),
    .vga_colour(vga_colour),
    .vga_plot(vga_plot)
  );

  //clock generation
  initial begin
    clk = 0;
    forever #10 clk = ~clk;
  end

  //main test sequence
  initial begin
    //initialize
    start = 0;
    colour = 3'b010;  //green
    centre_x = 8'd80;
    centre_y = 7'd60;
    radius = 8'd20;
    rst_n = 0;

    #10;
    rst_n = 1;
    #10;

    //check reset is IDLE
    assert (DUT.p_state == DUT.IDLE)
    else begin
      $display("Error: not in IDLE after reset, actual state=%b", DUT.p_state);
      state_errors++;
    end

    //start drawing
    $display("Start circle drawing");
    start = 1;
    #50;
    assert (DUT.p_state == DUT.DRAWING)
    else begin
      $display("Error: not in DRAWING after start, actual state=%b", DUT.p_state);
      state_errors++;
    end

    //wait for done
    wait (done);
    #10;
    $display("Done asserted.");

    //check done state
    assert (DUT.p_state == DUT.DONE_STATE)
    else begin
      $display("Error: not in DONE_STATE when done=1, actual state=%b", DUT.p_state);
      state_errors++;
    end

    //summary
    $display("\n======================");
    $display("     TEST SUMMARY     ");
    $display("======================");
    $display("Total Pixels Tested: %0d", total_pixels);
    $display("Passes:              %0d", pass_pixels);
    $display("Fails:               %0d", fail_pixels);
    $display("State Fails:         %0d", state_errors);
    $display("======================\n");

    if (fail_pixels == 0 && state_errors == 0)
      $display("PASS");
    else
      $display("FAIL");

    $stop;
  end

  //pixel verification monitor
  always @(posedge clk) begin
    if (vga_plot) begin
      total_pixels++;

      //check in radius
      assert (
          ((vga_x - centre_x)*(vga_x - centre_x) + 
          (vga_y - centre_y)*(vga_y - centre_y)) <= ((radius + 1) * (radius + 1))
      ) begin
        pass_pixels++;
        $display("pixel: x=%0d y=%0d colour=%b", vga_x, vga_y, vga_colour);
      end else begin
        $error("Out of bounds at pixel: x=%0d y=%0d", vga_x, vga_y);
        fail_pixels++;
      end


      //check that colour matches expected fill colour
      // if (vga_colour == colour) begin
      //   pass_pixels++;
      //   $display("pixel: x=%0d y=%0d colour=%b", vga_x, vga_y, vga_colour);
      // end else begin
      //   $error("colour mismatch at pixel: x=%0d y=%0d colour=%b expected=%b",
      //          vga_x, vga_y, vga_colour, colour);
      //   fail_pixels++;
      // end
    end
  end

endmodule : tb_rtl_circle
