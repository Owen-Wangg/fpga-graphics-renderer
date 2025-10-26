module circle (
    input logic clk,
    input logic rst_n,
    input logic [2:0] colour,
    input logic [7:0] centre_x,
    input logic [6:0] centre_y,
    input logic [7:0] radius,
    input logic start,
    output logic done,
    output logic [7:0] vga_x,
    output logic [6:0] vga_y,
    output logic [2:0] vga_colour,
    output logic vga_plot
);
  // draw the circle

  typedef enum logic [2:0] {
    IDLE = 3'b000,
    DRAWING = 3'b001,
    DONE_STATE = 3'b010
  } state_t;

  state_t p_state, n_state;

  logic [7:0] offset_x, offset_y;
  logic signed [11:0] crit;
  logic [3:0] octant;

  logic signed [9:0] s_vga_x;  // Temporary signed X
  logic signed [9:0] s_vga_y;  // Temporary signed Y

  // Zero-extend before the signed maths: $signed() on the raw inputs would read
  // centre_x >= 128, centre_y >= 64 or an offset >= 128 as negative.
  logic signed [9:0] cx, cy, ox, oy;
  assign cx = {2'b00, centre_x};
  assign cy = {3'b000, centre_y};
  assign ox = {2'b00, offset_x};
  assign oy = {2'b00, offset_y};

  logic start_d, draw;  //logic for rising edge of start

  // State transitions
  always_ff @(posedge clk) begin
    start_d <= start;
    if (!start_d && start) draw <= 1;
    else draw <= 0;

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
        if (draw) n_state = DRAWING;
        else n_state = IDLE;
      end

      DRAWING: begin
        if (offset_x < offset_y) n_state = DONE_STATE;
        else n_state = DRAWING;
      end

      DONE_STATE: begin
        if (draw) n_state = DRAWING;
        else n_state = DONE_STATE;
      end

      default: n_state = IDLE;
    endcase
  end

  //Always block for outputs
  always_comb begin
    done = 0;
    vga_plot = 0;
    vga_colour = colour;
    vga_x = 8'd0;
    vga_y = 7'd0;
    unique case (p_state)
      IDLE: ;
      DRAWING: begin
        if (s_vga_x >= 0 && s_vga_x <= 159 && s_vga_y >= 0 && s_vga_y <= 119) begin
          // 3. Register outputs
          vga_x = s_vga_x[7:0];  // Assign from signed to unsigned
          vga_y = s_vga_y[6:0];
          vga_plot = 1'b1;
        end else begin
          // 3. Do not plot
          vga_plot = 1'b0;
        end

      end
      DONE_STATE: begin
        done = 1;
      end
      default: begin
      end
    endcase
    ;
  end

  // Always block for counters and vga frame outputs
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      //regs
      offset_y <= 8'd0;
      offset_x <= 8'd0;
      crit <= 12'd0;
      octant <= 4'd0;
    end else begin
      unique case (p_state)

        DRAWING: begin
          if (octant < 4'd8) begin
            // Calculate signed coordinates (combinational logic)
            s_vga_x <= 'x;  // Default to don't care
            s_vga_y <= 'x;
            unique case (octant)
              3'd0: begin  // +x, +y
                s_vga_x <= cx + ox;
                s_vga_y <= cy + oy;
              end
              3'd1: begin  // +y, +x
                s_vga_x <= cx + oy;
                s_vga_y <= cy + ox;
              end
              3'd2: begin  // -x, +y
                s_vga_x <= cx - ox;
                s_vga_y <= cy + oy;
              end
              3'd3: begin  // -y, +x
                s_vga_x <= cx - oy;
                s_vga_y <= cy + ox;
              end
              3'd4: begin  // -x, -y
                s_vga_x <= cx - ox;
                s_vga_y <= cy - oy;
              end
              3'd5: begin  // -y, -x
                s_vga_x <= cx - oy;
                s_vga_y <= cy - ox;
              end
              3'd6: begin  // +x, -y
                s_vga_x <= cx + ox;
                s_vga_y <= cy - oy;
              end
              3'd7: begin  // +y, -x
                s_vga_x <= cx + oy;
                s_vga_y <= cy - ox;
              end
            endcase
            octant <= octant + 3'd1;

          end else begin  // This is the 9th cycle, update crit
            octant   <= 3'd0;
            offset_y <= offset_y + 8'd1;

            if (crit <= 0) begin
              crit <= crit + (offset_y << 1) + 12'sd3;
            end else begin
              offset_x <= offset_x - 8'd1;
              crit <= crit + ((offset_y - offset_x) << 1) + 12'sd5;
            end
          end
        end

        DONE_STATE: begin
          offset_y <= 8'd0;
          offset_y <= 8'd0;
          offset_x <= radius;
          crit <= 12'sd1 - $signed({4'd0, radius});
          s_vga_x <= -10'sd1;  // off screen, so the first drawing cycle plots nothing
        end


        default: begin
          octant <= 3'd0;
          s_vga_x <= -10'sd1;  // off screen, so the first drawing cycle plots nothing
          if (draw) begin
            offset_y <= 8'd0;
            offset_x <= radius;
            crit <= 12'sd1 - $signed({4'd0, radius});
          end
        end
      endcase
    end
  end

endmodule
