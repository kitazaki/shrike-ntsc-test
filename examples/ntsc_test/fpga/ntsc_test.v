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
    localparam V_END    = 262;   // visible lines: 22..261 (240 lines)

    reg [11:0] h = 12'd0;
    reg [8:0]  v = 9'd0;
    reg [5:0]  frame = 6'd0;

    always @(posedge clk) begin
        if (h == H_TOTAL - 1) begin
            h <= 12'd0;
            if (v == V_TOTAL - 1) begin
                v <= 9'd0;
                frame <= frame + 6'd1;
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
    wire border = (x < 24) || (x > 2533) || (y < 4) || (y > 235);
    wire bars   = x[8];                    // ~256-cycle bars
    wire grid   = (x[6:0] == 7'd0) || (y[4:0] == 5'd0);
    wire block  = (y > 100) && (y < 140) &&
                  (x > {frame[5], 10'd400}) && (x < {frame[5], 10'd800});

    wire pixel = border | bars | grid | block;

    // Composite sync on base: low (0 V) during sync pulses, high
    // (blanking/black level) otherwise; video adds white on top.
    // XOR gives a serrated vertical sync: during the 3 v_sync lines base
    // stays low except for a 235-cycle notch at each line start, so the
    // TV's horizontal oscillator keeps its reference through the vertical
    // interval (less bending at the top of the picture than a plain
    // 3-line broad pulse). Equalizing pulses are still omitted.
    assign base  = ~(h_sync ^ v_sync);
    assign video = active & pixel & ~v_sync;

    // Heartbeat on the FPGA LED: toggles about once a second
    assign led = frame[5];
endmodule
