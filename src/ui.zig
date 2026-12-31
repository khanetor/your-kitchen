//! Text, buttons and the wooden kitchen they sit in.
const rl = @import("raylib");
const std = @import("std");
const art = @import("art.zig");
const rgb = art.rgb;
const box = art.box;
const flat = art.flat;
pub const V = art.V;
pub const R = rl.Rectangle;
pub const C = art.C;

pub const ink = rgb(0x4a2413);
pub const muted = rgb(0x84583a);
pub const paper = rgb(0xfff3d6);
pub const wood = rgb(0x9b5a2c);
pub const gold = rgb(0xffc928);
pub const orange = rgb(0xffa21f);
pub const green = rgb(0x7ccf1f);
pub const red = rgb(0xe9452f);
pub const teal = rgb(0x1f8f86);
pub const white = rgb(0xffffff);

/// The part of the world the window shows. The stage is 0, 0, 1280, 720; the rest is scenery.
pub var view: R = .init(0, 0, 1280, 720);

var font: rl.Font = undefined;

pub fn load() !void {
    font = try rl.loadFontFromMemory(".ttf", @embedFile("assets/Baloo2-ExtraBold.ttf"), 96, &codepoints);
    rl.genTextureMipmaps(&font.texture);
    rl.setTextureFilter(font.texture, .trilinear);
    rl.gl.rlDisableBackfaceCulling();
}

pub fn unload() void {
    rl.unloadFont(font);
}

pub const codepoints = blk: {
    const extra = [_]i32{ 'ú', 'ò', 'ế', 'ở', 'á', 'ì', 'ị', 'ư', 'ớ', '·', '°' };
    var chars: [95 + extra.len]i32 = undefined;
    for (0..95) |i| chars[i] = @as(i32, @intCast(i)) + 32;
    for (extra, 95..) |ch, i| chars[i] = ch;
    break :blk chars;
};

pub fn text(label: [:0]const u8, x: f32, y: f32, size: f32, color: C) void {
    rl.drawTextEx(font, label, .init(x, y), size, 0, color);
}

pub fn width(label: [:0]const u8, size: f32) f32 {
    return rl.measureTextEx(font, label, size, 0).x;
}

pub fn middle(label: [:0]const u8, x: f32, y: f32, size: f32, color: C) void {
    text(label, x - width(label, size) / 2, y, size, color);
}

/// Bright text with a dark edge, readable on any background.
pub fn bold(label: [:0]const u8, x: f32, y: f32, size: f32, color: C) void {
    const edge = 1.2 + size * 0.045;
    for (0..12) |i| {
        const angle = @as(f32, @floatFromInt(i)) * std.math.tau / 12.0;
        text(label, x + @cos(angle) * edge, y + @sin(angle) * edge + edge * 0.6, size, art.ink);
    }
    text(label, x, y, size, color);
}

pub fn title(label: [:0]const u8, x: f32, y: f32, size: f32, color: C) void {
    bold(label, x - width(label, size) / 2, y, size, color);
}

pub fn format(buffer: []u8, comptime fmt: []const u8, args: anytype) [:0]const u8 {
    return std.fmt.bufPrintSentinel(buffer, fmt, args, 0) catch unreachable;
}

/// Parchment in a wooden frame.
pub fn panel(r: R, color: C) void {
    const round = 30 / @min(r.width, r.height);
    box(r.x, r.y + 6, r.width, r.height, round, rgb(0x1c0e0c).fade(0.35));
    art.outlined(3, box, .{ r.x, r.y, r.width, r.height, round, rgb(0xb06a35) });
    box(r.x + 7, r.y + 7, r.width - 14, r.height - 14, round * 0.8, rgb(0x6e3a1b));
    box(r.x + 9, r.y + 10, r.width - 18, r.height - 19, round * 0.8, color);
}

/// A name on a small dark plate, centred on `x`.
pub fn tag(label: [:0]const u8, x: f32, y: f32, size: f32, color: C) void {
    const w = width(label, size) + size * 1.1;
    art.outlined(3, box, .{ x - w / 2, y, w, size * 1.3, 0.5, color });
    art.gloss(x - w / 2 + 6, y + 4, w - 12, size * 0.36, 0.3);
    title(label, x, y + size * 0.12, size, white);
}

pub fn button(r: R, label: [:0]const u8, hover: bool, color: C) void {
    const y = r.y - @as(f32, if (hover) 3 else 0);
    art.outlined(3.5, box, .{ r.x, r.y, r.width, r.height + 7, 0.45, art.mix(color, rgb(0x2b1005), 0.5) });
    box(r.x, y, r.width, r.height, 0.45, if (hover) art.mix(color, .white, 0.18) else color);
    art.gloss(r.x + 6, y + 4, r.width - 12, r.height * 0.36, 0.38);
    const size = @min(31, r.height * 0.64);
    title(label, r.x + r.width / 2, y + (r.height - size) / 2, size, white);
}

pub fn bar(r: R, value: f32, color: C) void {
    art.outlined(3, box, .{ r.x, r.y, r.width, r.height, 1, rgb(0x5a3320) });
    const w = r.width * std.math.clamp(value, 0, 1);
    if (w < 2) return;
    box(r.x, r.y, w, r.height, 1, color);
    art.gloss(r.x + 4, r.y + 2, w - 8, r.height * 0.34, 0.5);
}

pub fn meter(r: R, value: f32, zone: f32, half: f32) void {
    bar(r, 1, orange);
    box(r.x + (zone - half) * r.width, r.y, half * 2 * r.width, r.height, 0.3, green);
    art.gloss(r.x + 4, r.y + 2, r.width - 8, r.height * 0.34, 0.4);
    const x = r.x + r.width * value;
    art.outlined(3, needle, .{ x, r.y, r.height });
}

fn needle(x: f32, y: f32, h: f32) void {
    box(x - 4, y - 7, 8, h + 14, 1, white);
    art.dot(x, y - 8, 8, red);
}

pub fn stars(p: V, n: u8, size: f32) void {
    for (0..3) |i| {
        const at = V.init(p.x + (@as(f32, @floatFromInt(i)) - 1) * size * 2.2, p.y);
        art.outlined(3, art.star, .{ at, size, if (i < n) gold else rgb(0xb79468) });
        if (i < n) art.gloss(at.x - size * 0.3, at.y - size * 0.45, size * 0.5, size * 0.2, 0.7);
    }
}

/// Every tile column or row of `size` that is in view.
fn tiles(from: f32, length: f32, size: f32) struct { i32, i32 } {
    return .{ @intFromFloat(@floor(from / size)), @intFromFloat(@ceil((from + length) / size) + 1) };
}

/// A checkered lawn for the recipe book.
pub fn grass() void {
    flat(view.x, view.y, view.width, view.height, rgb(0x8fcb35));
    const left, const right = tiles(view.x, view.width, 80);
    const top, const bottom = tiles(view.y, view.height, 80);
    var row = top;
    while (row < bottom) : (row += 1) {
        var col = left;
        while (col < right) : (col += 1) {
            const x: f32 = @floatFromInt(col * 80);
            const y: f32 = @floatFromInt(row * 80);
            if (@mod(col + row, 2) == 0) flat(x, y, 80, 80, rgb(0x86c22d));
            const seed = @mod(col * 7 + row * 13, 11);
            if (seed > 2) continue;
            const at = V.init(x + 20 + @as(f32, @floatFromInt(seed)) * 17, y + 52);
            for ([_]f32{ -7, 0, 7 }) |lean| art.line(at.x, at.y, at.x + lean, at.y - 13 + @abs(lean) * 0.6, 4, rgb(0x68a51c));
            if (seed != 0) continue;
            art.dot(at.x + 18, at.y - 4, 5, if (@mod(col, 2) == 0) white else rgb(0xffe14a));
            art.dot(at.x + 18, at.y - 4, 2, orange);
        }
    }
}

/// Planks from `top` to `bottom`, as wide as the window.
pub fn planks(top: f32, bottom: f32, color: C) void {
    const thick = 58;
    const dark = rgb(0x3a1808);
    const left, const right = tiles(view.x, view.width, 260);
    const first, const last = tiles(@max(top, view.y) - top, @min(bottom, view.y + view.height) - @max(top, view.y), thick);
    var row = first;
    while (row < last) : (row += 1) {
        const y = top + @as(f32, @floatFromInt(row)) * thick;
        const h = @min(thick, bottom - y);
        if (h <= 0) break;
        const odd: f32 = @floatFromInt(@mod(row, 2));
        flat(view.x, y, view.width, h, art.mix(color, dark, odd * 0.07));
        flat(view.x, y, view.width, 3, art.mix(color, .white, 0.22));
        flat(view.x, y + h - 4, view.width, 4, art.mix(color, dark, 0.42));
        if (h < 30) continue;
        var col = left - 1;
        while (col < right) : (col += 1) {
            const x = @as(f32, @floatFromInt(col)) * 260 + 100 + odd * 130;
            flat(x, y, 4, h, art.mix(color, dark, 0.42));
            art.line(x + 60, y + h * 0.42, x + 128, y + h * 0.45, 3, art.mix(color, dark, 0.14));
            art.line(x + 150, y + h * 0.68, x + 196, y + h * 0.66, 3, art.mix(color, dark, 0.14));
            for ([_]f32{ 14, -10 }) |nail| art.dot(x + nail, y + h / 2, 3.5, art.mix(color, dark, 0.5));
        }
    }
}

/// A wall of rounded stones from `top` to `bottom`.
pub fn stones(top: f32, bottom: f32) void {
    flat(view.x, top, view.width, bottom - top, rgb(0x6d6474));
    const tones = [_]C{ rgb(0xb3a9b0), rgb(0xa69ba6), rgb(0xbdb3b4), rgb(0x9e94a1) };
    const left, const right = tiles(view.x, view.width, 116);
    var y = top + 3;
    var row: i32 = 0;
    while (y < bottom) : (y += 58) {
        var col = left;
        while (col < right) : (col += 1) {
            const x: f32 = @floatFromInt(col * 116 - 58 * @mod(row, 2));
            const squeeze: f32 = @floatFromInt(@mod(col * 7 + row * 5, 3));
            box(x + 2, y, 111 - squeeze * 3, @min(53, bottom - y), 0.42, tones[@intCast(@mod(col * 5 + row * 3, @as(i32, tones.len)))]);
            art.gloss(x + 14, y + 6, 46 + squeeze * 8, 5, 0.22);
        }
        row += 1;
    }
}

pub fn header() void {
    if (view.y < 0) planks(-58 * 60, 0, rgb(0x7c4520));
    planks(0, 116, rgb(0x8f5127));
    box(view.x, 112, view.width, 13, 0, rgb(0x54290f));
    flat(view.x, 125, view.width, 9, rgb(0x1c0e0c).fade(0.25));
}

pub fn footer() void {
    planks(607, @max(723, view.y + view.height), rgb(0x8f5127));
    box(view.x, 602, view.width, 12, 0, rgb(0x54290f));
}
