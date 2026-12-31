const rl = @import("raylib");
const std = @import("std");
const art = @import("sprites.zig");
const rgb = art.rgb;
const box = art.box;
pub const V = rl.Vector2;
pub const R = rl.Rectangle;
pub const ink = rgb(0x472c30);
pub const muted = rgb(0x70514f);
pub const paper = rgb(0xfff8eb);
pub const cream = rgb(0xffeacb);
pub const orange = rgb(0xffb64b);
pub const teal = rgb(0x256b60);
pub const green = rgb(0x83c16e);
pub const pink = rgb(0xe46f60);
pub const white = rgb(0xffffff);

var font: rl.Font = undefined;

pub fn load() !void {
    font = try rl.loadFontFromMemory(".ttf", @embedFile("assets/Baloo2-ExtraBold.ttf"), 64, &codepoints);
    rl.setTextureFilter(font.texture, .bilinear);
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

pub fn text(label: [:0]const u8, x: f32, y: f32, size: f32, color: rl.Color) void {
    rl.drawTextEx(font, label, .init(x, y), size, 0.65, color);
}

pub fn width(label: [:0]const u8, size: f32) f32 {
    return rl.measureTextEx(font, label, size, 0.65).x;
}

pub fn middle(label: [:0]const u8, x: f32, y: f32, size: f32, color: rl.Color) void {
    text(label, x - width(label, size) / 2, y, size, color);
}

pub fn format(buffer: []u8, comptime fmt: []const u8, args: anytype) [:0]const u8 {
    return std.fmt.bufPrintSentinel(buffer, fmt, args, 0) catch unreachable;
}

pub fn panel(r: R, color: rl.Color) void {
    box(r.x, r.y + 7, r.width, r.height, 0.16, rgb(0xa65e46).fade(0.23));
    box(r.x, r.y, r.width, r.height, 0.16, color);
}

pub fn button(r: R, label: [:0]const u8, hover: bool, primary: bool) void {
    const y = r.y - @as(f32, if (hover) 3 else 0);
    box(r.x, r.y + 5, r.width, r.height, 0.45, if (primary) rgb(0x164f44) else rgb(0xd5aa81));
    box(r.x, y, r.width, r.height, 0.45, if (primary) teal else paper);
    middle(label, r.x + r.width / 2, y + (r.height - 30) / 2 - 1, 30, if (primary) white else ink);
}

pub fn bar(r: R, value: f32, fill: rl.Color) void {
    box(r.x, r.y, r.width, r.height, 1, rgb(0xe4c5aa));
    const w = r.width * @min(1, @max(0, value));
    if (w > 0) box(r.x, r.y, w, r.height, 1, fill);
}

pub fn meter(r: R, value: f32, zone: f32, half: f32) void {
    bar(r, 1, orange);
    box(r.x + (zone - half) * r.width, r.y, half * 2 * r.width, r.height, 0.4, green);
    const x = r.x + r.width * value;
    box(x - 4, r.y - 6, 8, r.height + 12, 1, ink);
    art.dot(x, r.y - 6, 7, ink);
}

pub fn stars(p: V, n: u8, size: f32) void {
    for (0..3) |i| {
        const d: f32 = @floatFromInt(i);
        const x = p.x + (d - 1) * size * 2.3;
        art.star(.init(x, p.y + 3), size, if (i < n) rgb(0xc97628) else rgb(0xb68973));
        art.star(.init(x, p.y), size, if (i < n) rgb(0xffbc3e) else rgb(0xe4c5aa));
    }
}
