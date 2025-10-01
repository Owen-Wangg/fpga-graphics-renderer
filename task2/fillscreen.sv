module fillscreen(input logic clk, input logic rst_n, input logic [2:0] colour,
                  input logic start, output logic done,
                  output logic [7:0] vga_x, output logic [6:0] vga_y,
                  output logic [2:0] vga_colour, output logic vga_plot);
     // fill the screen
enum logic [2:0] {
	DONE = 3'b0;
	START = 3'b1;

} state_t;

state_t p_state, n_state;

always_ff @posedge(clk)begin
	if (!rst_n) p_state <= START;
	else p_state <= n_state;
end

always_comb begin
	if (start) n_state = START;
	case(p_state)

	endcase
end

always_ff @posedge(clk) begin
	for (int x = 0; x < 160; x++) begin
		for (int y = 0; y<120; y++) begin
			vga_x <= x;
			vga_y <= y;
			color <= (x % 8);			
		end
	end
end

endmodule

