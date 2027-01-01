// NTSC monochrome composite test pattern for Shrike Lite (SLG47910)
//
// Clock: 50 MHz on-chip oscillator (nominal).
//   H total 3178 cycles = 63.56 us  (15.73 kHz)
//   V total  262 lines  = 16.65 ms  (60.1 Hz, progressive "240p" style)
//
// Outputs drive a 2-resistor DAC (see README.md):
//   base  --[620 ohm]--+-- composite out (RCA centre)
//   video --[270 ohm]--+
//   GND ----------------- RCA shield
// Levels into a 75 ohm TV input: sync tip 0 V, blanking/black ~0.29 V,
// white ~0.94 V.
//
// NOTE: the on-chip oscillator is only nominally 50 MHz. If the TV does
// not lock, feed a precise clock from the RP2040 into FPGA GPIO2 and use
// it as the PLL reference (see README.md, "Clock accuracy").

module ntsc_test (
    input  wire clk,
    output wire clk_en,
    output wire base,
    output wire video,
    output wire led
);
    assign clk_en = 1'b1;

    localparam H_TOTAL  = 3178;  // cycles per line
    localparam H_SYNC   = 235;   // 4.7 us sync pulse
    localparam H_ACTIVE = 545;   // active video starts (10.9 us)
    localparam H_END    = 3103;  // active video ends, front porch after
    localparam V_TOTAL  = 262;   // lines per field (progressive)
    localparam V_SYNC   = 3;     // broad vertical sync lines
    localparam V_ACTIVE = 22;    // first visible line
    localparam V_END    = 246;   // visible lines: 22..261 (240 lines)

    reg [11:0] h = 12'd0;
    reg [8:0]  v = 9'd0;
    reg [5:0]  frame = 6'd0;
    reg [7:0]  frame_count = 8'd0;

    always @(posedge clk) begin
        if (h == H_TOTAL - 1) begin
            h <= 12'd0;
            if (v == V_TOTAL - 1) begin
                v <= 9'd0;
                frame <= frame + 6'd1;
                frame_count <= frame_count + 8'd1;
                // position update once per frame
                if (!dir_x) begin
                    if (pos_x >= 12'd1450) dir_x <= 1'b1;
                    else pos_x <= pos_x + 12'd12;
                end else begin
                    if (pos_x <= 12'd0) dir_x <= 1'b0;
                    else pos_x <= pos_x - 12'd12;
                end
                if (!dir_y) begin
                    if (pos_y >= 9'd92) dir_y <= 1'b1;
                    else pos_y <= pos_y + 9'd1;
                end else begin
                    if (pos_y <= 9'd4) dir_y <= 1'b0;
                    else pos_y <= pos_y - 9'd1;
                end
            end else begin
                v <= v + 9'd1;
            end
        end else begin
            h <= h + 12'd1;
        end
    end

    wire h_sync  = (h < H_SYNC);
    wire v_sync  = (v < V_SYNC);
    wire active  = (h >= H_ACTIVE) && (h < H_END) &&
                   (v >= V_ACTIVE) && (v < V_END);

    // Pixel coordinates inside the active area
    wire [11:0] x = h - H_ACTIVE;          // 0..2557
    wire [8:0]  y = v - V_ACTIVE;          // 0..239

    // Test pattern: border, 8 vertical bars (alternating), crosshatch,
    // and a small block that steps sideways once per ~1 s (frame[5]).
    wire border = (x < 24) || (x > 2533) || (y < 4) || (y > 219);
    wire bars   = x[8];                    // ~256-cycle bars
    wire grid   = (x[6:0] == 7'd0) || (y[4:0] == 5'd0);
    wire block  = (y > 100) && (y < 140) &&
                  (x > {frame[5], 10'd400}) && (x < {frame[5], 10'd800});


    // Muse icon: 64x64 1-bit bitmap, scaled x16 horizontally, x2 vertically.
    // Bounces vertically with a triangle wave (period 128 frames ~2.1 s).
    // DVD-style bounce: independent x/y velocity, reflect at walls.
    reg [11:0] pos_x = 12'd300;
    reg [8:0]  pos_y = 9'd40;
    reg dir_x = 1'b0;  // 0: right, 1: left
    reg dir_y = 1'b0;  // 0: down, 1: up
    wire [8:0] icon_top = pos_y;
    wire [11:0] icon_left = pos_x;
    wire in_icon_x = (x >= icon_left) && (x < icon_left + 12'd1024);
    wire in_icon_y = (y >= icon_top) && (y < icon_top + 9'd128);
    wire [5:0] icon_col = (x - icon_left) >> 4;
    wire [5:0] icon_row = (y - icon_top) >> 1;
    reg [63:0] row_bits;
    always @* begin
        case (icon_row)
            6'd0: row_bits = 64'b0000000000000000000000000000000000000000000000000000000000000000;
            6'd1: row_bits = 64'b0000000000000000000000000000000000000000000000000000000000000000;
            6'd2: row_bits = 64'b0000000000000000000000000000000111111111100000000000000000000000;
            6'd3: row_bits = 64'b0000000000000000000000000001111111111111111110000000000000000000;
            6'd4: row_bits = 64'b0000000000000000000000001111111111111111111111100000000000000000;
            6'd5: row_bits = 64'b0000000000000000000000111111111111111111111111111000000000000000;
            6'd6: row_bits = 64'b0000000000000000000001111111111111111111111111111110000000000000;
            6'd7: row_bits = 64'b0000000000000000000111111111111111111111111111111111000000000000;
            6'd8: row_bits = 64'b0000000000000000001111111111111111111111111111111111100000000000;
            6'd9: row_bits = 64'b0000000000000000011111111111111111111111111111111111110000000000;
            6'd10: row_bits = 64'b0000000000000000011111111111111111111111111111111111110000000000;
            6'd11: row_bits = 64'b0000000000000000111111111111111111111111111111111111111000000000;
            6'd12: row_bits = 64'b0000000000000001111111111111111111111111111111111111111000000000;
            6'd13: row_bits = 64'b0000000000000001111111111111111111111111111111111111111100000000;
            6'd14: row_bits = 64'b0000000000000011111111111111111111111111111111111111111100000000;
            6'd15: row_bits = 64'b0000000000000011111111111111111111111111111111111111111110000000;
            6'd16: row_bits = 64'b0000000000000011111111111111111111111111111111111111111110000000;
            6'd17: row_bits = 64'b0000000000000111111111111111111111111111111111111111111110000000;
            6'd18: row_bits = 64'b0000000000000111111111111111111111111111111111111111111111000000;
            6'd19: row_bits = 64'b0000000000000111111111111111111111111111111111111111111111000000;
            6'd20: row_bits = 64'b0000000000000111111111111111111111111111111111111111111111000000;
            6'd21: row_bits = 64'b0000000000000111111111111111111000111111111111110001111111000000;
            6'd22: row_bits = 64'b0000000000001111111111111111110000011111111111100000111111100000;
            6'd23: row_bits = 64'b0000000000001111111111111111110000011111111111100000111111100000;
            6'd24: row_bits = 64'b0000000000001111111111111111110000011111111111100000111111100000;
            6'd25: row_bits = 64'b0000000000001111111111111111111000111111111111110001111111100000;
            6'd26: row_bits = 64'b0000000000001111111111111111111111111111111111111111111111100000;
            6'd27: row_bits = 64'b0000000000001111111111111111111111111111111111111111111111100000;
            6'd28: row_bits = 64'b0000000000001111111111111111111111111111111111111111111111100000;
            6'd29: row_bits = 64'b0000000000001111111111111111111111111000000011111111111111100000;
            6'd30: row_bits = 64'b0000000000001111111111111111111111111111111111111111111111100000;
            6'd31: row_bits = 64'b0000000000001111111111111111111111111111111111111111111111110000;
            6'd32: row_bits = 64'b0000000000001111111111111111111111111111111111111111111111110000;
            6'd33: row_bits = 64'b0000000000001111111111111111111111111111111111111111111111110000;
            6'd34: row_bits = 64'b0000000000011111111111111111111111111111111111111111111111110000;
            6'd35: row_bits = 64'b0000000000011111111111111111111111111111111111111111111111110000;
            6'd36: row_bits = 64'b0000000000011111111111111111111111111111111111111111111111110000;
            6'd37: row_bits = 64'b0000000000011111111111111111111111111111111111111111111111110000;
            6'd38: row_bits = 64'b0000000000011111111111111111111111111111111111111111111111110000;
            6'd39: row_bits = 64'b0000000000011111111111111111111111111111111111111111111111110000;
            6'd40: row_bits = 64'b0000000000111111111111111111111111111111111111111111111111111000;
            6'd41: row_bits = 64'b0000000000111111111111111111111111111111111111111111111111111000;
            6'd42: row_bits = 64'b0000000001111111111111111111111111111111111111111111111111111100;
            6'd43: row_bits = 64'b0000000001111111111111111111111111111111111111111111111111111100;
            6'd44: row_bits = 64'b0000000011111111111111111111111111111111111111111111111111111110;
            6'd45: row_bits = 64'b0000000111111111111111111111111111111111111111111111111110000000;
            6'd46: row_bits = 64'b0000000111111111111111111111111111111111111111111111111110000000;
            6'd47: row_bits = 64'b0000001111111111111111111111111111111111111111111111111110000000;
            6'd48: row_bits = 64'b0000001111111111111111111111111111111111111111111111111110000000;
            6'd49: row_bits = 64'b0000001111111111111111111111111111111111111111111111111110000000;
            6'd50: row_bits = 64'b0000001111111111111111111111111111111111111111111111111110000000;
            6'd51: row_bits = 64'b0000000111111111111111111111111111111111111111111111111110000000;
            6'd52: row_bits = 64'b0000000011111111111111111111111111111111111111111111111100000000;
            6'd53: row_bits = 64'b0000000011111111111111111111111111111111111111111111111000000000;
            6'd54: row_bits = 64'b0000000001111111111111111111111111111111111111111111111000000000;
            6'd55: row_bits = 64'b0000000000111111111111111111111111111111111111111111110000000000;
            6'd56: row_bits = 64'b0000000000011111111111111111111111111111111111111111110000000000;
            6'd57: row_bits = 64'b0000000000001111111111111111111111111111111111111111100000000000;
            6'd58: row_bits = 64'b0000000000000111111111111111111111111111111111111111100000000000;
            6'd59: row_bits = 64'b0000000000000011111111111111111111111111111111111111100000000000;
            6'd60: row_bits = 64'b0000000000000001111111111111111111111111111111111111100000000000;
            6'd61: row_bits = 64'b0000000000000000111111111111111111111111111111111111100000000000;
            6'd62: row_bits = 64'b0000000000000000001111111111111111111111111111111111100000000000;
            6'd63: row_bits = 64'b0000000000000000000111111111111111111111111111111111000000000000;
            default: row_bits = 64'b0;
        endcase
    end
    // Flip horizontally every 64 frames (~1.07 s): facing left/right.
    wire flip = dir_x;
    wire [5:0] icon_col_f = flip ? (6'd63 - icon_col) : icon_col;
    wire icon_pixel = in_icon_x && in_icon_y && row_bits[6'd63 - icon_col_f];
    wire pixel = icon_pixel;


    // Composite sync on base: low (0 V) during sync pulses, high
    // (blanking/black level) otherwise; video adds white on top.
    // XOR gives a serrated vertical sync: during the 3 v_sync lines base
    // stays low except for a 235-cycle notch at each line start, so the
    // TV's horizontal oscillator keeps its reference through the vertical
    // interval (less bending at the top of the picture than a plain
    // 3-line broad pulse). Equalizing pulses are still omitted.
    wire eq_line = (v >= 259) || ((v >= 3) && (v < 6));
    wire eq_sync = (h < 117) || ((h >= 1589) && (h < 1706));
    assign base  = eq_line ? ~eq_sync : ~(h_sync ^ v_sync);
    assign video = active & pixel & ~v_sync;

    // Heartbeat on the FPGA LED: toggles about once a second
    assign led = frame[5];
endmodule
