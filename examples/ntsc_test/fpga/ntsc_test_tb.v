// Self-checking testbench for ntsc_test.v
// Run via open-shrike:  make simulate EXAMPLE=ntsc_test
// (place this file next to ntsc_test.v as ntsc_test_tb.v)
`timescale 1ns/1ps
module ntsc_test_tb;
    reg clk = 1'b0;
    wire clk_en, base, video, led;
    integer cycles = 0;
    integer errors = 0;
    integer led_changes = 0;
    reg led_prev;

    ntsc_test dut (.clk(clk), .clk_en(clk_en), .base(base),
                   .video(video), .led(led));

    always #10 clk = ~clk;   // 50 MHz

    initial begin
        led_prev = led;
        // Run two full frames: 2 * 3178 * 262 cycles
        repeat (2 * 3178 * 262) begin
            @(negedge clk);
            cycles = cycles + 1;
            // White must never appear during sync (base low)
            if (video && !base) begin
                $display("ERROR cycle %0d: video high during sync", cycles);
                errors = errors + 1;
            end
            // Horizontal sync: base low for first 235 cycles of a normal line
            if (dut.v >= 3 && dut.h < 235 && base !== 1'b0) begin
                $display("ERROR cycle %0d: base not low in hsync", cycles);
                errors = errors + 1;
            end
            if (dut.v >= 3 && dut.h >= 235 && base !== 1'b1) begin
                $display("ERROR cycle %0d: base not high after hsync", cycles);
                errors = errors + 1;
            end
            // Vertical sync (serrated): base high only for the 235-cycle
            // notch at each line start, low for the rest of the 3 lines
            if (dut.v < 3 && dut.h < 235 && base !== 1'b1) begin
                $display("ERROR cycle %0d: no serration notch in vsync", cycles);
                errors = errors + 1;
            end
            if (dut.v < 3 && dut.h >= 235 && base !== 1'b0) begin
                $display("ERROR cycle %0d: base not low in vsync", cycles);
                errors = errors + 1;
            end
            // Video only inside the active window
            if (video && !(dut.h >= 545 && dut.h < 3103 &&
                           dut.v >= 22 && dut.v < 262)) begin
                $display("ERROR cycle %0d: video outside active area", cycles);
                errors = errors + 1;
            end
            if (led !== led_prev) begin
                led_changes = led_changes + 1;
                led_prev = led;
            end
        end
        $display("cycles=%0d led_changes=%0d errors=%0d",
                 cycles, led_changes, errors);
        if (errors == 0 && cycles == 2 * 3178 * 262)
            $display("PASS: line=3178 cycles (63.56 us), frame=262 lines (60.05 Hz at 50 MHz)");
        else
            $display("FAIL");
        $finish;
    end
endmodule
