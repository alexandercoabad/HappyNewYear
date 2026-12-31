/*
 * New Year fireworks + HAPPY NEW YEAR! text, 640x480 VGA, one tile.
 * SPDX-License-Identifier: Apache-2.0
 * Developed by Alexander Co Abad
 *
 * Two fireworks go off half a cycle apart, one in each half of the screen. Each rocket climbs, flashes, and opens into
 * a ring of sixteen spark streaks with a second inner ring, sags a little, fades and twinkles out. Position, height and
 * colour change with every launch. The two halves of the screen never overlap, so one set of geometry hardware draws
 * both fireworks. There is no frame buffer and no particle memory: every pixel is computed from the frame counter.
 * "HAPPY NEW YEAR!" is drawn with a 7 x 7 block font, revealed letter by letter, with a white shine sweeping over it.
 *
 * Pipeline (kept short for timing):
 *   t0  pix_x, pix_y      -> which firework, pixel position relative to its centre, font lookup
 *   t1  registers         -> absolute distances
 *   t2  registers         -> octagonal radius and spark directions
 *   t3  output registers  -> ring test and colour (the syncs are delayed to stay aligned)
 */

`default_nettype none

module tt_um_NewYear_fireworks_1x1 (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);

    // ------------------------------------------------------------------ VGA timing
    wire        hsync_raw, vsync_raw, video_active;
    wire [9:0]  pix_x, pix_y;

    vga_sync_generator vga_sync_gen (
        .clk(clk),
        .reset(~rst_n),
        .hsync(hsync_raw),
        .vsync(vsync_raw),
        .display_on(video_active),
        .hpos(pix_x),
        .vpos(pix_y)
    );

    // hsync/vsync are already one clock behind the counters, so two more registers line them up with the pixels
    reg [1:0] hs_d, vs_d;
    always @(posedge clk) begin
        hs_d <= {hs_d[0], hsync_raw};
        vs_d <= {vs_d[0], vsync_raw};
    end

    // ------------------------------------------------------------------ frame counter (steps in vertical blanking)
    wire frame_tick = (pix_x == 10'd0) & (pix_y == 10'd480);

    reg [10:0] t;
    always @(posedge clk) begin
        if (!rst_n)          t <= 11'd48;
        else if (frame_tick) t <= t + 11'd1;
    end

    // ------------------------------------------------------------------ firework parameters
    // One cycle is 128 frames (about 2 s): 32 frames of rocket, 88 of burst, 8 dark.
    // tb[6:0] = phase in the cycle, tb[10:7] = launch number (selects place and colour).
    wire        band = (pix_x >= 10'd320);                // 0 = left firework, 1 = right firework
    wire [10:0] tb   = t + {4'd0, band, 6'd0};
    wire [6:0]  ph   = tb[6:0];
    wire [3:0]  k    = tb[10:7];

    wire       launch = (ph[6:5] == 2'd0);
    wire [6:0] age    = ph - 7'd32;                       // burst age in frames

    wire [2:0] hx = {k[0], k[2], k[1]} ^ {band, 2'b00};
    wire [9:0] cx = (band ? 10'd416 : 10'd96) + {3'd0, hx, 4'd0};
    wire [9:0] cy = 10'd112 + {3'd0, k[1] ^ band, k[0] ^ k[2], 5'd0};

    // rocket: climbs 6 pixels per frame up to cy; burst: the centre sags slowly
    wire [4:0] togo = ~ph[4:0];
    wire [9:0] drop = launch ? {3'd0, togo, 2'd0} + {4'd0, togo, 1'd0} : {6'd0, age[6:3]};

    // ---- t0 -> t1
    wire [10:0] dxs = {1'b0, pix_x} - {1'b0, cx};
    wire [10:0] dys = {1'b0, pix_y} - {1'b0, cy + drop};

    reg [10:0] dx1, dy1;
    reg        band1, vis1;
    always @(posedge clk) begin
        dx1   <= dxs;
        dy1   <= dys;
        band1 <= band;
        vis1  <= video_active;
    end

    // ---- t1 -> t2: absolute distance (one's complement is close enough), octagonal radius, spark directions
    wire [10:0] axf = dx1[10] ? ~dx1 : dx1;
    wire [10:0] ayf = dy1[10] ? ~dy1 : dy1;
    wire        near = (axf[10:7] == 4'd0) & (ayf[10:7] == 4'd0);
    wire [6:0]  ax = axf[6:0];
    wire [6:0]  ay = ayf[6:0];

    wire       swap = (ay > ax);
    wire [6:0] hi = swap ? ay : ax;
    wire [6:0] lo = swap ? ax : ay;
    wire [7:0] rad = {1'b0, hi} + {3'd0, lo[6:2]} + {4'd0, lo[6:3]};

    wire [7:0] skew = {1'b0, hi} - {lo, 1'b0};                              // zero on the 26.6 degree rays
    wire       ray_main = (lo < 7'd2) | ((hi - lo) < 7'd3);                 // 8 rays: axes and diagonals
    wire       ray_half = (skew[7:2] == 6'd0) | (skew[7:2] == 6'h3f);       // 8 rays in between

    // rocket trail: a thin streak below the rocket head
    wire trail = (dx1[10:1] == 10'd0 || &dx1[10:1]) & (dy1[10:5] == 6'd0);

    reg [7:0] rad2;
    reg       main2, half2, near2, trail2, band2, vis2;
    always @(posedge clk) begin
        rad2   <= rad;
        main2  <= ray_main;
        half2  <= ray_half;
        near2  <= near & vis1;
        trail2 <= trail & vis1;
        band2  <= band1;
        vis2   <= vis1;
    end

    // ---- t2: rings and colour (recomputed for the band of this pixel; t is constant during a frame)
    wire [10:0] tc    = t + {4'd0, band2, 6'd0};
    wire        rise2 = (tc[6:5] == 2'd0);
    wire [6:0]  a2    = tc[6:0] - 7'd32;
    wire        alive = ~rise2 & (a2 < 7'd88);

    // ring radius: opens fast for 16 frames (4 pixels per frame), then drifts out at half a pixel per frame
    wire [7:0] r  = (a2[6:4] == 3'd0) ? {2'd0, a2[3:0], 2'd0} : {2'b0, a2[6:1]} + 8'd56;
    wire [8:0] d1 = {1'b0, r} - {1'b0, rad2};
    wire [8:0] d2 = {2'b0, r[7:1]} - {1'b0, rad2};
    wire       ring1 = (d1[8:4] == 5'd0);                                   // outer streak heads, 16 long
    wire       tail  = (d1[8:4] == 5'd1) | (d1[8:4] == 5'd2);               // dim glowing tails, 32 long
    wire       ring2 = (d2[8:3] == 6'd0);                                   // inner streaks,  8 long

    wire flash = alive & near2 & (a2 < 7'd4) & (rad2 < 8'd20);
    wire outer = alive & near2 & ring1 & (main2 | half2);
    wire glow  = alive & near2 & tail  & (main2 | half2);
    wire inner = alive & near2 & ring2 & main2;

    wire fading  = (a2 >= 7'd52);
    wire dying   = (a2 >= 7'd68);
    wire twinkle = pix_x[1] ^ pix_y[1] ^ t[1];
    wire gate    = ~dying | twinkle;

    wire [2:0] hue = tc[9:7] + {1'b0, band2, 1'b0};
    reg  [5:0] col;                                                         // {R, G, B}, 2 bits each
    always @(*) begin
        case (hue)
            3'd0: col = 6'b11_00_00;   // red
            3'd1: col = 6'b11_10_00;   // gold
            3'd2: col = 6'b00_11_00;   // green
            3'd3: col = 6'b00_11_11;   // cyan
            3'd4: col = 6'b11_00_11;   // magenta
            3'd5: col = 6'b01_10_11;   // sky blue
            3'd6: col = 6'b11_01_00;   // orange
            3'd7: col = 6'b11_11_10;   // warm white
        endcase
    end
    wire [5:0] col_dim = {1'b0, col[5], 1'b0, col[3], 1'b0, col[1]};

    wire rocket = rise2 & trail2;

    // ------------------------------------------------------------------ sparse background stars
    wire star = (pix_x[3:0] == (pix_y[7:4] ^ {pix_y[5:4], pix_x[8:7]})) &
                (pix_y[3:0] == (pix_x[7:4] ^ {pix_x[5:4], pix_y[6:5]})) &
                (pix_x[4] ^ pix_y[5] ^ pix_x[6]) & (pix_y[9:6] < 4'd6);
    reg star1, star2;
    always @(posedge clk) begin
        star1 <= star & video_active;
        star2 <= star1;
    end

    // ------------------------------------------------------------------ HAPPY NEW YEAR!
    // 15 cells of 32 x 32 pixels from x = 80, y = 416; 7 x 7 block font drawn at 4 x scale.
    wire [5:0] xs   = pix_x[9:4] + 6'd1;            // (pix_x + 16) / 16
    wire [4:0] cell_n = xs[5:1];                    // 3 .. 17 over the text
    wire [3:0] idx  = cell_n[3:0] - 4'd3;
    wire [2:0] gx   = {xs[0], pix_x[3:2]};
    wire [2:0] gy   = pix_y[4:2];
    wire       win_t = (cell_n >= 5'd3) & (cell_n <= 5'd17) & (pix_y[9:5] == 5'd13);

    localparam [3:0] CH_H = 4'd0, CH_A = 4'd1, CH_P = 4'd2, CH_Y = 4'd3, CH_N = 4'd4,
                     CH_E = 4'd5, CH_W = 4'd6, CH_R = 4'd7, CH_X = 4'd8, CH_SP = 4'd9;
    reg [3:0] ch;
    always @(*) begin
        case (idx)
            4'd0:           ch = CH_H;
            4'd1, 4'd12:    ch = CH_A;
            4'd2, 4'd3:     ch = CH_P;
            4'd4, 4'd10:    ch = CH_Y;
            4'd6:           ch = CH_N;
            4'd7, 4'd11:    ch = CH_E;
            4'd8:           ch = CH_W;
            4'd13:          ch = CH_R;
            4'd14:          ch = CH_X;
            default:        ch = CH_SP;
        endcase
    end

    reg [6:0] bits;                                 // one font row, bit 6 = leftmost column
    always @(*) begin
        case ({ch, gy})
            {CH_H, 3'd0}, {CH_H, 3'd1}, {CH_H, 3'd2}, {CH_H, 3'd4}, {CH_H, 3'd5}, {CH_H, 3'd6}: bits = 7'b1100011;
            {CH_H, 3'd3}: bits = 7'b1111111;

            {CH_A, 3'd0}: bits = 7'b0011100;
            {CH_A, 3'd1}: bits = 7'b0110110;
            {CH_A, 3'd2}, {CH_A, 3'd3}, {CH_A, 3'd5}, {CH_A, 3'd6}: bits = 7'b1100011;
            {CH_A, 3'd4}: bits = 7'b1111111;

            {CH_P, 3'd0}, {CH_P, 3'd3}: bits = 7'b1111110;
            {CH_P, 3'd1}, {CH_P, 3'd2}: bits = 7'b1100011;
            {CH_P, 3'd4}, {CH_P, 3'd5}, {CH_P, 3'd6}: bits = 7'b1100000;

            {CH_Y, 3'd0}, {CH_Y, 3'd1}: bits = 7'b1100011;
            {CH_Y, 3'd2}: bits = 7'b0110110;
            {CH_Y, 3'd3}, {CH_Y, 3'd4}, {CH_Y, 3'd5}, {CH_Y, 3'd6}: bits = 7'b0011100;

            {CH_N, 3'd0}, {CH_N, 3'd5}, {CH_N, 3'd6}: bits = 7'b1100011;
            {CH_N, 3'd1}: bits = 7'b1110011;
            {CH_N, 3'd2}: bits = 7'b1111011;
            {CH_N, 3'd3}: bits = 7'b1101111;
            {CH_N, 3'd4}: bits = 7'b1100111;

            {CH_E, 3'd0}, {CH_E, 3'd6}: bits = 7'b1111111;
            {CH_E, 3'd1}, {CH_E, 3'd2}, {CH_E, 3'd4}, {CH_E, 3'd5}: bits = 7'b1100000;
            {CH_E, 3'd3}: bits = 7'b1111110;

            {CH_W, 3'd0}, {CH_W, 3'd1}, {CH_W, 3'd2}: bits = 7'b1100011;
            {CH_W, 3'd3}, {CH_W, 3'd4}: bits = 7'b1101011;
            {CH_W, 3'd5}: bits = 7'b1111111;
            {CH_W, 3'd6}: bits = 7'b0110110;

            {CH_R, 3'd0}, {CH_R, 3'd3}: bits = 7'b1111110;
            {CH_R, 3'd1}, {CH_R, 3'd2}: bits = 7'b1100011;
            {CH_R, 3'd4}: bits = 7'b1101100;
            {CH_R, 3'd5}: bits = 7'b1100110;
            {CH_R, 3'd6}: bits = 7'b1100011;

            {CH_X, 3'd0}, {CH_X, 3'd1}, {CH_X, 3'd2}, {CH_X, 3'd3}, {CH_X, 3'd5}, {CH_X, 3'd6}: bits = 7'b0011100;

            default: bits = 7'd0;
        endcase
    end

    // letters appear one by one (8 frames each), stay lit, and start over every 512 frames
    wire shown = (t[8:7] != 2'd0) | (t[6:3] >= idx);

    reg [6:0] bits1;
    reg [2:0] gx1;
    reg       win1, shine1;
    always @(posedge clk) begin
        bits1  <= shown ? bits : 7'd0;
        gx1    <= gx;
        win1   <= win_t & video_active;
        shine1 <= (pix_x[9:3] == t[6:0]);
    end

    wire [7:0] bits_ext = {1'b0, bits1};
    wire       text_px  = win1 & bits_ext[3'd6 - gx1];

    reg tp2, sh2;
    always @(posedge clk) begin
        tp2 <= text_px;
        sh2 <= shine1;
    end

    // ------------------------------------------------------------------ output (t3)
    reg [5:0] rgb;
    always @(posedge clk) begin
        if (tp2)                 rgb <= sh2 ? 6'b11_11_11 : 6'b11_10_00;
        else if (flash)          rgb <= 6'b11_11_11;
        else if (outer & gate)   rgb <= fading ? col_dim : col;
        else if (inner & gate)   rgb <= fading ? 6'b01_01_01 : 6'b11_11_10;
        else if (glow & gate)    rgb <= col_dim;
        else if (rocket)         rgb <= 6'b11_10_00;
        else if (star2 & vis2)   rgb <= 6'b10_10_10;
        else                     rgb <= 6'b00_00_00;
    end

    // TinyVGA PMOD: {HSync, B0, G0, R0, VSync, B1, G1, R1}
    assign uo_out  = {hs_d[1], rgb[0], rgb[2], rgb[4], vs_d[1], rgb[1], rgb[3], rgb[5]};
    assign uio_out = 8'b00000000;
    assign uio_oe  = 8'b00000000;

    wire _unused_ok = &{ena, ui_in, uio_in, 1'b0};

endmodule
