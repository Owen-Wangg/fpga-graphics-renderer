module tb_syn_fillscreen ();

  // Your testbench goes here. Our toplevel will give up after 1,000,000 ticks.
  logic clk;
  logic rst_n;
  logic [2:0] colour;
  logic start;
  logic done;
  logic [7:0] vga_x;
  logic [6:0] vga_y;
  logic [2:0] vga_colour;
  logic vga_plot;

  //instantiate DUT
  fillscreen DUT (
      .clk(clk),
      .rst_n(rst_n),
      .colour(colour),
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

  initial begin
    //reset
    start  = 0;
    colour = 0;
    rst_n  = 0;
    #10;
    rst_n = 1;
    #10;

    //Start
    $display("Start asserted");
    start = 1;

    //check done deassert
    #20000;
    start = 0;
    #50;
    $display("Deasserted start");
    assert (!done);
    else $error("Done stuck high");
    $finish;
  end

  //check pixel out
  always @(posedge clk) begin
    if (vga_plot) begin
      assert (vga_color == vga_x[2:0]);
      else $error("colour mismatch at pixel: x=%0d y=%0d colour=%b", vga_x, vga_y, vga_colour);
    end
  end
endmodule : tb_syn_fillscreen
