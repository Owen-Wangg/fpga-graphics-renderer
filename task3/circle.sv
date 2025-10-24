module circle(input logic clk, input logic rst_n, input logic [2:0] colour,
              input logic [7:0] centre_x, input logic [6:0] centre_y, input logic [7:0] radius,
              input logic start, output logic done,
              output logic [7:0] vga_x, output logic [6:0] vga_y,
              output logic [2:0] vga_colour, output logic vga_plot);
     // draw the circle

     // fill the screen
     typedef enum logic [2:0] {
          IDLE = 3'b000,
          DRAWING = 3'b001,
          DONE_STATE = 3'b010
     } state_t;

     state_t p_state, n_state;

     logic [7:0] offset_x, offset_y;
     logic signed [11:0] crit;
     logic [2:0] octant;

     // State transitions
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

     // Always block for counters and outputs
     always_ff @(posedge clk) begin
          if(!rst_n) begin
               // outputs
               done <= 0;
               vga_x <= 8'd0;
               vga_y <= 7'd0;
               vga_colour <= 3'd0;
               vga_plot <= 0;
               //regs
               offset_y <= 7'd0;
               offset_x <= 7'd0;
               crit <= 12'd0;
               octant <= 3'd0;
          end else begin
               vga_colour <= colour;
               done <= 0;
               vga_plot <= 0;

               unique case (p_state)
                    IDLE: begin
                         octant <= 3'd0;
                         if (start) begin
                              offset_y <= 8'd0;
                              offset_x <= radius;
                              crit <= 12'sd1 - $signed({4'd0, radius});
                         end
                    end

                    DRAWING: begin
                         if (octant < 3'd8) begin
                              unique case (octant)
                                   3'd0: begin
                                        vga_x <= centre_x + offset_x;
                                        vga_y <= centre_y + offset_y;
                                   end

                                   3'd1: begin
                                        vga_x <= centre_x + offset_y;
                                        vga_y <= centre_y + offset_x;
                                   end

                                   3'd2: begin
                                        vga_x <= centre_x - offset_x;
                                        vga_y <= centre_y + offset_y;
                                   end

                                   3'd3: begin
                                        vga_x <= centre_x - offset_y;
                                        vga_y <= centre_y + offset_x;
                                   end

                                   3'd4: begin
                                        vga_x <= centre_x - offset_x;
                                        vga_y <= centre_y - offset_y;
                                   end

                                   3'd5: begin
                                        vga_x <= centre_x - offset_y;
                                        vga_y <= centre_y - offset_x;
                                   end

                                   3'd6: begin
                                        vga_x <= centre_x + offset_x;
                                        vga_y <= centre_y - offset_y;
                                   end

                                   3'd7: begin
                                        vga_x <= centre_x + offset_y;
                                        vga_y <= centre_y - offset_x;
                                   end
                              endcase
                              vga_plot <= 1'b1;
                              octant <= octant + 3'd1;
                         end else begin
                              octant <= 3'd0;
                              offset_y <= offset_y + 8'd1;

                              if (crit <= 0) begin
                                   crit <= crit + 2 * (offset_y) + 12'sd1;
                              end else begin
                                   offset_x <= offset_x - 8'd1;
                                   crit <= crit + 2 *(offset_y - offset_x) + 12'sd1;
                              end
                         end
                    end

                    DONE_STATE: begin
                         done <= 1;
                    end
               endcase
          end
     end


endmodule
