module reuleaux(input logic clk, input logic rst_n, input logic [2:0] colour,
                input logic [7:0] centre_x, input logic [6:0] centre_y, input logic [7:0] diameter,
                input logic start, output logic done,
                output logic [7:0] vga_x, output logic [6:0] vga_y,
                output logic [2:0] vga_colour, output logic vga_plot);
     // draw the Reuleaux triangle

     typedef enum logic [2:0] {
          IDLE = 3'b000,
          DRAWING = 3'b001,
          DONE_STATE = 3'b010
     } state_t;

     state_t p_state, n_state;

     always_ff @(posedge clk) begin
          if (!rst_n) begin
               p_state <= IDLE;
          end else begin
               p_state <= n_state;
          end
     end

     // Next state logic
     always_comb begin
          unique case (p_state)
               IDLE: begin
                    if (start) n_state = DRAWING;
                    else n_state = IDLE;
               end

               DRAWING: begin
                    if (offset_x < offset_y) n_state = DONE_STATE;
                    else n_state = DRAWING;
               end

               DONE_STATE: begin
                    if (!start) n_state = IDLE;
                    else n_state = DONE_STATE;
               end

               default: n_state = IDLE;
          endcase
     end



endmodule

