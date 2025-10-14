module fillscreen (
    input logic clk,
    input logic rst_n,
    input logic [2:0] colour,
    input logic start,
    output logic done,
    output logic [7:0] vga_x,
    output logic [6:0] vga_y,
    output logic [2:0] vga_colour,
    output logic vga_plot
);

  // fill the screen
  typedef enum logic [2:0] {
    IDLE = 3'b000,
    DRAWING = 3'b001,
    DONE_STATE = 3'b010
  } state_t;

  state_t p_state, n_state;

  logic [7:0] x_counter;
  logic [6:0] y_counter;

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
    case (p_state)
      IDLE: begin
        if (start) n_state = DRAWING;
        else n_state = IDLE;
      end

      DRAWING: begin
        if (x_counter == 8'd159 && y_counter == 7'd119) n_state = DONE_STATE;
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
    if (!rst_n) begin
      x_counter <= 8'd0;
      y_counter <= 7'd0;
      done <= 1'b0;
    end else begin
      unique case (n_state)
        IDLE: begin
          done <= 1'b0;
          if (start) begin
            x_counter <= 8'd0;
            y_counter <= 7'd0;
          end
        end

        DRAWING: begin
          // Increment counters
          if (y_counter == 7'd119) begin
            y_counter <= 7'd0;
            if (x_counter == 8'd159) begin
              // Stay at last position
            end else begin
              x_counter <= x_counter + 8'd1;
            end
          end else begin
            y_counter <= y_counter + 7'd1;
          end
        end

        DONE_STATE: begin
          done <= 1'b1;
        end
      endcase
    end
  end

  // Output logic
  assign vga_x = x_counter;
  assign vga_y = y_counter;
  assign vga_colour = x_counter[2:0];  // x mod 8
  assign vga_plot = (n_state == DRAWING);

endmodule

