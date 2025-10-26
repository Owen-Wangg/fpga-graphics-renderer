module reuleaux (
    input logic clk,
    input logic rst_n,
    input logic [2:0] colour,
    input logic [7:0] centre_x,
    input logic [6:0] centre_y,
    input logic [7:0] diameter,
    input logic start,
    output logic done,
    output logic [7:0] vga_x,
    output logic [6:0] vga_y,
    output logic [2:0] vga_colour,
    output logic vga_plot
);
  // draw the Reuleaux triangle

  typedef enum logic [2:0] {
    IDLE    = 3'd0,
    DRAW_C0 = 3'd1,
    DRAW_C1 = 3'd2,
    DRAW_C2 = 3'd3,
    DONE_STATE = 3'd4
  } state_t;

  state_t p_state, n_state, l_state;
  logic start_d, draw;  //logic for rising edge of start
  //Circle regs
  logic [7:0] offset_x, offset_y;
  logic signed [11:0] crit;
  logic [3:0] octant;
  logic [7:0] radius_reg;
  logic signed [8:0] cur_cx;
  logic signed [8:0] cur_cy;
  logic signed [9:0] s_vga_x;  // Temporary signed X
  logic signed [8:0] s_vga_y;  // Temporary signed Y

  //Vertices centers
  logic signed [8:0] c_x1, c_y1;  // right
  logic signed [8:0] c_x2, c_y2;  // left
  logic signed [8:0] c_x3, c_y3;  // top
  logic [1:0] centre_idx;  //center index

  //Q12 precision values for floating point constants
  //Actual value is the integer/2^12.
  localparam int M_SQ3_DIV6 = 12'd1183;
  localparam int M_SQ3_DIV3 = 12'd2366;
  localparam int QSH = 12;

  //define circle centers
  logic [8:0] half;
  logic signed [20:0] tmp1, tmp2;
  assign half = $signed({1'b0, diameter}) >>> 1;
  assign tmp1 = $signed({5'd0, diameter}) * M_SQ3_DIV6;  // up to ~ (255*1183) fits in 20bits
  assign tmp2 = $signed({5'd0, diameter}) * M_SQ3_DIV3;
  assign c_x1 = $signed({1'b0, centre_x}) + half;
  assign c_y1 = $signed({1'b0, centre_y}) + (tmp1 >>> QSH);
  assign c_x2 = $signed({1'b0, centre_x}) - half;
  assign c_y2 = $signed({1'b0, centre_y}) + (tmp1 >>> QSH);
  assign c_x3 = $signed({1'b0, centre_x});
  assign c_y3 = $signed({1'b0, centre_y}) - (tmp2 >>> QSH);
  assign radius_reg = diameter;

  // State transitions
  always_ff @(posedge clk) begin
    start_d <= start;
    if (!start_d && start) draw <= 1;
    else draw <= 0;

    if (!rst_n) begin
      p_state <= IDLE;
      l_state <= IDLE;
    end else begin
      p_state <= n_state;
      l_state <= p_state;
    end
  end

  // Next state logic
  always_comb begin
    unique case (p_state)
      IDLE: begin
        if (draw) n_state = DRAW_C0;
        else n_state = IDLE;
      end

      //drawing circle segment for each vertice
      DRAW_C0: begin
        if ((offset_x < offset_y) && (octant == 4'd0)) n_state = DRAW_C1;
        else n_state = DRAW_C0;
      end

      DRAW_C1: begin
        if ((offset_x < offset_y) && (octant == 4'd0)) n_state = DRAW_C2;
        else n_state = DRAW_C1;
      end

      DRAW_C2: begin
        if ((offset_x < offset_y) && (octant == 4'd0)) n_state = DONE_STATE;
        else n_state = DRAW_C2;
      end

      DONE_STATE: begin
        if (draw) n_state = DRAW_C0;
        else n_state = DONE_STATE;
      end

      default: n_state = IDLE;
    endcase
  end

  //Always block for outputs
  always_comb begin
    done = 1'b0;
    vga_plot = 1'b0;
    vga_colour = colour;
    vga_x = 8'd0;
    vga_y = 7'd0;

    unique case (p_state)
      IDLE: begin
      end

      DRAW_C0, DRAW_C1, DRAW_C2: begin
        if ((s_vga_x >= 0) && (s_vga_x <= 159) && (s_vga_y >= 0) && (s_vga_y <= 119)) begin
          case (p_state)
            DRAW_C0: begin
              //right arc: only plot pixels right of triangle centre
              // if (s_vga_x >= $signed({1'b0, centre_x})) vga_plot = 1;
              vga_plot = 1;
              cur_cx   = c_x1;
              cur_cy   = c_y1;
            end
            DRAW_C1: begin
              //left arc: only plot pixels left of triangle centre
              // if (s_vga_x <= $signed({1'b0, centre_x})) vga_plot = 1;
              vga_plot = 1;
              cur_cx   = c_x2;
              cur_cy   = c_y2;
            end
            DRAW_C2: begin
              //top arc: only plot pixels above triangle centre
              // if (s_vga_y <= $signed({1'b0, centre_y})) vga_plot = 1;
              vga_plot = 1;
              cur_cx   = c_x3;
              cur_cy   = c_y3;
            end
            default: begin
              vga_plot = 1'b0;
              cur_cx   = c_x1;
              cur_cy   = c_y1;
            end
          endcase

          vga_x = s_vga_x[7:0];
          vga_y = s_vga_y[6:0];
        end
      end

      DONE_STATE: begin
        done = 1'b1;
      end

      default: ;
    endcase
  end

  //iterative logic for arcs
  always_ff @(posedge clk) begin
    if (!rst_n) begin
      offset_y <= 8'd0;
      offset_x <= 8'd0;
      crit <= 12'd0;
      octant <= 4'd0;
      centre_idx <= 2'd0;
    end else begin
      unique case (p_state)
        IDLE: begin
          octant <= 4'd0;
          centre_idx <= 2'd0;
          if (draw) begin
            offset_y <= 8'd0;
            offset_x <= radius_reg;
            crit <= 12'sd1 - $signed({4'd0, radius_reg});
          end
        end

        DRAW_C0, DRAW_C1, DRAW_C2: begin
          if (octant < 4'd8) begin
            //draw circle
            s_vga_x <= 'x;
            s_vga_y <= 'x;
            unique case (octant[2:0])
              3'd0: begin  // +x, +y
                s_vga_x <= $signed(cur_cx) + $signed(offset_x);
                s_vga_y <= $signed(cur_cy) + $signed(offset_y);
              end
              3'd1: begin  // +y, +x
                s_vga_x <= $signed(cur_cx) + $signed(offset_y);
                s_vga_y <= $signed(cur_cy) + $signed(offset_x);
              end
              3'd2: begin  // -x, +y
                s_vga_x <= $signed(cur_cx) - $signed(offset_x);
                s_vga_y <= $signed(cur_cy) + $signed(offset_y);
              end
              3'd3: begin  // -y, +x
                s_vga_x <= $signed(cur_cx) - $signed(offset_y);
                s_vga_y <= $signed(cur_cy) + $signed(offset_x);
              end
              3'd4: begin  // -x, -y
                s_vga_x <= $signed(cur_cx) - $signed(offset_x);
                s_vga_y <= $signed(cur_cy) - $signed(offset_y);
              end
              3'd5: begin  // -y, -x
                s_vga_x <= $signed(cur_cx) - $signed(offset_y);
                s_vga_y <= $signed(cur_cy) - $signed(offset_x);
              end
              3'd6: begin  // +x, -y
                s_vga_x <= $signed(cur_cx) + $signed(offset_x);
                s_vga_y <= $signed(cur_cy) - $signed(offset_y);
              end
              3'd7: begin  // +y, -x
                s_vga_x <= $signed(cur_cx) + $signed(offset_y);
                s_vga_y <= $signed(cur_cy) - $signed(offset_x);
              end
            endcase
            octant <= octant + 3'd1;
          end else begin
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
        end

        default: ;
      endcase

      //reinit offset coords for each circle
      if ((p_state != l_state) && (p_state == DRAW_C0 || p_state == DRAW_C1 || p_state == DRAW_C2)) begin
        // just entered a DRAW_Cx state -> init midpoint circle variables
        offset_y <= 8'd0;
        offset_x <= radius_reg;  // now set by draw handler
        crit <= 13'sd1 - $signed({5'd0, radius_reg});
        octant <= 4'd0;
      end
    end
  end

endmodule

