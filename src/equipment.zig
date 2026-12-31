//! Everything in the kitchen you can pick up or switch on.
const std = @import("std");
const rl = @import("raylib");
const s = @import("steps.zig");
const art = @import("art.zig");
const Sprite = @import("sprites.zig").Sprite;
const ui = @import("ui.zig");
const V = s.V;
const C = rl.Color;
const rgb = art.rgb;
const box = art.box;
const oval = art.oval;
const dot = art.dot;
const line = art.line;

const steel = rgb(0xdcebf2);
const dark = rgb(0x3a4658);
const wood = rgb(0xb5672f);
const glow = rgb(0xff9a2e);

pub const Tool = enum {
    knife,
    spoon,
    spatula,
    whisk,
    ladle,
    tongs,
    brush,
    pot,
    pan,
    grill_pan,
    wok,
    cooktop,
    oven,
    toaster,
    air_fryer,
    blender,
    slow_juicer,
    jug,
    bowl,
    plate,

    pub fn name(self: Tool) [:0]const u8 {
        return switch (self) {
            .knife => "Knife",
            .spoon => "Spoon",
            .spatula => "Spatula",
            .whisk => "Whisk",
            .ladle => "Ladle",
            .tongs => "Tongs",
            .brush => "Brush",
            .pot => "Stockpot",
            .pan => "Frying Pan",
            .grill_pan => "Grill Pan",
            .wok => "Wok",
            .cooktop => "Cooktop",
            .oven => "Oven",
            .toaster => "Toaster",
            .air_fryer => "Air Fryer",
            .blender => "Blender",
            .slow_juicer => "Slow Juicer",
            .jug => "Measuring Jug",
            .bowl => "Mixing Bowl",
            .plate => "Serving Plate",
        };
    }

    /// Where the tool is kept, as the area that can be tapped.
    pub fn area(self: Tool) ui.R {
        const n: f32 = @floatFromInt(@backingInt(self));
        return switch (self) {
            .knife, .spoon, .spatula, .whisk, .ladle, .tongs, .brush => .init(34 + n * 84, 136, 80, 192),
            .pot, .pan, .grill_pan, .wok => .init(640 + (n - 7) * 155, 170, 150, 158),
            .cooktop => .init(38, 358, 256, 72),
            .oven => .init(38, 432, 256, 172),
            else => .init(310 + (n - 13) * 138, 352, 132, 230),
        };
    }

    pub fn at(p: V) ?Tool {
        for (std.enums.values(Tool)) |tool| {
            if (rl.checkCollisionPointRec(p, tool.area())) return tool;
        }
        return null;
    }
};

pub fn needed(step: s.Step) Tool {
    return switch (step) {
        .chop => .knife,
        .pour => .jug,
        .marinate, .crack => .bowl,
        .stir => |v| switch (v.look) {
            .pot => .spoon,
            .pan => .spatula,
            .bowl => .whisk,
        },
        .heat => |v| if (v.look == .noodles) .pot else .cooktop,
        .fry => |v| switch (v.look) {
            .oil => .wok,
            .pan => .pan,
            .grill => .grill_pan,
        },
        .coat => .tongs,
        .brush => .brush,
        .skim => .ladle,
        .blend => .blender,
        .bake => |v| switch (v.look) {
            .oven => .oven,
            .air_fryer => .air_fryer,
            .toaster => .toaster,
        },
        .juice => .slow_juicer,
        .plate => .plate,
    };
}

/// The whole kitchen with every tool in its place.
pub fn shelf(hover: ?Tool, hint: ?Tool) void {
    ui.stones(120, 512);
    art.outlined(3, line, .{ 40, 152, 620, 152, 12, rgb(0x8f5127) });
    for ([_]f32{ 40, 620 }) |x| art.outlined(3, dot, .{ x, 152, 11, ui.gold });
    art.outlined(3, box, .{ 634, 286, 624, 18, 0.4, rgb(0xb5672f) });
    ui.planks(526, 607, rgb(0xb06a35));
    art.outlined(3, box, .{ ui.view.x - 20, 508, ui.view.width + 40, 24, 0, rgb(0xe9c08a) });

    for (std.enums.values(Tool)) |tool| {
        const r = tool.area();
        const x = r.x + r.width / 2;
        if (tool == hint) art.outlined(4, box, .{ r.x, r.y, r.width, r.height, 0.2, ui.gold });
        const lift: f32 = if (tool == hover) 5 else 0;
        const base: V = switch (tool) {
            .knife, .spoon, .spatula, .whisk, .ladle, .tongs, .brush => .init(x, 272),
            .pot, .pan, .grill_pan, .wok => .init(x - @as(f32, if (tool == .pot) 0 else 16), 244),
            .cooktop => .init(x, 362),
            .oven => .init(x, 510),
            .toaster => .init(x, 479),
            .air_fryer => .init(x, 453),
            .blender => .init(x, 444),
            .slow_juicer => .init(x + 2, 463),
            .jug => .init(x - 10, 460),
            .bowl => .init(x, 476),
            .plate => .init(x, 500),
        };
        const scale: f32 = switch (tool) {
            .knife, .spoon, .spatula, .whisk, .ladle, .tongs, .brush => 0.74,
            .pot, .pan, .grill_pan, .wok, .bowl => 0.24,
            .cooktop => 0.36,
            .oven => 0.63,
            .toaster, .slow_juicer => 0.34,
            else => 0.42,
        };
        art.push(base.subtract(.init(0, lift)), scale, 0);
        art.outlined(3, stored, .{tool});
        art.pop();
        const label: f32 = switch (tool) {
            .cooktop => 360,
            .oven => 583,
            .knife, .spoon, .spatula, .whisk, .ladle, .tongs, .brush, .pot, .pan, .grill_pan, .wok => 304,
            else => 548,
        };
        ui.title(tool.name(), x, label, 22, if (tool == hover) ui.gold else ui.white);
    }
}

fn stored(tool: Tool) void {
    switch (tool) {
        .knife, .spoon, .spatula, .whisk, .ladle, .tongs, .brush => utensil(tool, glow),
        .pot => cookware(.pot, .init(0, 0), 225, rgb(0x8fb4bd)),
        .pan, .grill_pan, .wok => cookware(tool, .init(0, 0), 235, rgb(0x4d5a6b)),
        .bowl => cookware(.bowl, .init(0, 0), 225, rgb(0xe8d9c4)),
        .cooktop => cooktop(),
        .oven => oven(null, 0, false),
        .toaster => toaster(null, 0, false),
        .air_fryer => airFryer(null, 0, false),
        .blender => blender(null, ui.paper),
        .slow_juicer => slowJuicer(null),
        .jug => jug(),
        .plate => for (0..4) |i| {
            const y = @as(f32, @floatFromInt(i)) * -19;
            oval(0, y + 9, 125, 34, rgb(0x8f9fc4));
            oval(0, y, 125, 34, if (i == 3) .white else rgb(0xdfe6f5));
        },
    }
}

/// Head at the origin, handle pointing up.
pub fn utensil(tool: Tool, tip: C) void {
    switch (tool) {
        .knife => {
            box(-17, -104, 34, 112, 0.3, rgb(0xa9c0c8));
            box(-17, -104, 27, 112, 0.35, steel);
            box(-12, -166, 24, 70, 0.45, ui.ink);
            dot(0, -148, 3, steel);
            dot(0, -120, 3, steel);
        },
        .spoon => {
            line(0, -8, 0, -158, 16, wood);
            oval(0, 0, 28, 20, wood);
            oval(0, -3, 23, 15, rgb(0xe8b172));
        },
        .spatula => {
            line(0, -30, 0, -158, 12, dark);
            box(-27, -40, 54, 58, 0.3, rgb(0x66758c));
            for (0..3) |i| line(@as(f32, @floatFromInt(i)) * 14 - 14, -24, @as(f32, @floatFromInt(i)) * 14 - 14, 2, 4, rgb(0xc7d6da));
        },
        .whisk => {
            for ([_]f32{ -30, -15, 0, 15, 30 }) |x| art.path(&.{ .init(x * 0.2, -74), .init(x, -38), .init(x * 0.7, -4), .init(0, 6) }, 5, rgb(0xb9cbd8));
            box(-9, -164, 18, 94, 0.6, dark);
        },
        .ladle => {
            line(0, -6, 0, -158, 13, rgb(0x708a8c));
            oval(0, 5, 32, 20, rgb(0x8aa3a5));
            oval(0, 0, 32, 19, steel);
        },
        .tongs => {
            line(-16, 0, -3, -150, 9, rgb(0x8fa7ae));
            line(16, 0, 3, -150, 9, rgb(0xb8cdd3));
            dot(-15, 2, 9, ui.teal);
            dot(15, 2, 9, ui.teal);
            dot(0, -152, 9, dark);
        },
        .brush => {
            line(0, -20, 0, -158, 17, rgb(0x965b3d));
            box(-24, -38, 48, 22, 0.3, steel);
            box(-24, -20, 48, 36, 0.35, tip);
        },
        else => unreachable,
    }
}

/// A round pot, pan or bowl seen at an angle. `w` is half its width.
pub fn cookware(kind: Tool, p: V, w: f32, surface: C) void {
    const h = w * s.Stir.squash;
    const depth: f32 = switch (kind) {
        .pan, .grill_pan => 22,
        else => 42,
    };
    const body, const rim = switch (kind) {
        .pot => .{ rgb(0x1f7f9c), rgb(0x4fc1d8) },
        .bowl => .{ rgb(0xd97b2b), rgb(0xffe9c4) },
        else => .{ rgb(0x2c3646), rgb(0x66758c) },
    };
    switch (kind) {
        .pot => {
            box(p.x - w - 44, p.y - 19, 77, 38, 0.55, rgb(0x17627a));
            box(p.x + w - 33, p.y - 19, 77, 38, 0.55, rgb(0x17627a));
        },
        .bowl => {},
        .wok => {
            line(p.x + w * 0.83, p.y - 14, p.x + w + 134, p.y - 75, 29, wood);
            art.ring(.init(p.x - w - 6, p.y), 16, 27, 0, 360, rgb(0x2c3646));
        },
        else => line(p.x + w * 0.83, p.y - 14, p.x + w + 134, p.y - 75, 29, dark),
    }
    oval(p.x, p.y + depth, w, h, body);
    oval(p.x, p.y, w, h, rim);
    oval(p.x, p.y, w - 13, h - 10, surface);
    art.gloss(p.x - w * 0.66, p.y - h * 0.62, w * 0.5, 13, 0.35);
    if (kind == .grill_pan) for (0..9) |i| {
        const y = (@as(f32, @floatFromInt(i)) - 4) * h * 0.18;
        const half = (w - 24) * @sqrt(1 - (y / h) * (y / h)) * 0.94;
        line(p.x - half, p.y + y, p.x + half, p.y + y, 5, rgb(0x687679));
    };
}

/// Three burners. The middle one is under the origin.
pub fn cooktop() void {
    box(-350, 92, 700, 104, 0.22, dark);
    box(-350, 82, 700, 96, 0.22, rgb(0x7d8ba1));
    for ([_]f32{ -278, 0, 278 }) |x| {
        oval(x, 128, 58, 19, rgb(0x252d3b));
        oval(x, 128, 38, 11, rgb(0x47546a));
        line(x - 66, 128, x + 66, 128, 6, rgb(0x252d3b));
        line(x, 107, x, 149, 6, rgb(0x252d3b));
    }
    for ([_]f32{ -190, 190 }) |x| {
        dot(x, 160, 12, rgb(0x252d3b));
        dot(x, 158, 10, steel);
    }
}

/// `heat` from 0 to 1 warms the glass behind `food`.
fn window(x: f32, y: f32, w: f32, h: f32, heat: f32) void {
    box(x - 8, y - 8, w + 16, h + 16, 0.16, dark);
    box(x, y, w, h, 0.14, art.mix(rgb(0x4a4145), glow, heat * 0.75));
}

pub fn oven(food: ?Sprite, cook: f32, on: bool) void {
    box(-198, -142, 396, 300, 0.09, rgb(0x8d9bb3));
    box(-198, -150, 396, 298, 0.09, rgb(0xe8eef6));
    box(-198, -150, 396, 54, 0.3, ui.teal);
    for ([_]f32{ -160, -112, 112, 160 }) |x| {
        dot(x, -123, 15, ui.paper);
        line(x, -123, x, -134, 4, ui.ink);
    }
    box(-46, -138, 92, 30, 0.4, if (on) glow else rgb(0x123f3b));
    art.gloss(-188, -146, 376, 14, 0.3);
    line(-130, -76, 130, -76, 12, rgb(0x8fa7ae));
    window(-150, -52, 300, 160, if (on) 1 else 0);
    for (0..9) |i| {
        const x = @as(f32, @floatFromInt(i)) * 34 - 136;
        line(x, 74, x, 96, 3, rgb(0xb8cdd3));
    }
    line(-146, 74, 146, 74, 5, rgb(0xb8cdd3));
    if (food) |f| f.draw(.init(0, 36), 1.25, 0, cook);
    line(-128, -34, -98, -34, 7, ui.white.fade(0.5));
}

pub fn airFryer(food: ?Sprite, cook: f32, on: bool) void {
    box(-140, -146, 280, 306, 0.42, rgb(0x1f2735));
    box(-140, -156, 280, 306, 0.42, dark);
    box(-82, -132, 164, 44, 0.45, rgb(0x1f292d));
    for (0..4) |i| dot(@as(f32, @floatFromInt(i)) * 36 - 54, -110, 8, if (on) glow else rgb(0x7b9096));
    box(-118, -70, 236, 196, 0.2, rgb(0x5b6a82));
    window(-90, -46, 180, 104, if (on) 1 else 0);
    if (food) |f| {
        for ([_]V{ .init(-40, -4), .init(42, -6), .init(2, 26) }) |p| f.draw(p, 0.7, p.x, cook);
    }
    box(-46, 82, 92, 32, 0.6, ui.paper);
    art.gloss(-104, -148, 208, 12, 0.35);
}

/// The food stands in the slot behind the front panel.
pub fn toaster(food: ?Sprite, cook: f32, on: bool) void {
    const red = rgb(0xf04a34);
    box(-168, -58, 336, 60, 0.5, art.mix(red, .white, 0.25));
    box(-136, -50, 272, 24, 0.8, if (on) glow else dark);
    if (food) |f| f.draw(.init(0, if (on) -46 else -78), 1.08, 0, cook);
    box(-168, -20, 336, 138, 0.3, rgb(0x9c2416));
    box(-168, -30, 336, 138, 0.3, red);
    art.gloss(-152, -24, 304, 20, 0.35);
    line(148, -10, 148, 74, 9, rgb(0x9c2416));
    box(132, if (on) 48 else -14, 46, 22, 0.6, ui.paper);
    dot(0, 40, 26, ui.paper);
    line(0, 40, 12, 24, 6, ui.ink);
    box(-140, 104, 60, 14, 0.5, dark);
    box(80, 104, 60, 14, 0.5, dark);
}

pub fn blender(liquid: ?C, light: C) void {
    box(-120, 105, 240, 70, 0.46, rgb(0x2f3b50));
    box(-109, -119, 218, 233, 0.22, rgb(0x8fd6e8));
    box(-95, -104, 190, 206, 0.19, rgb(0xdff6fb));
    if (liquid) |color| {
        box(-95, -54, 190, 155, 0.25, color);
        oval(0, -50, 94, 16, art.mix(color, .white, 0.34));
    }
    art.gloss(-86, -90, 16, 180, 0.55);
    line(-34, 92, 34, 78, 9, rgb(0x8fa7ae));
    line(-34, 78, 34, 92, 9, rgb(0xb8cdd3));
    box(-119, -134, 238, 35, 0.42, ui.teal);
    box(-44, -154, 88, 27, 0.6, ui.teal);
    dot(0, 138, 13, light);
}

/// Drawn around the middle of the station, so the handle lines up with `Juice.handle`.
pub fn slowJuicer(juice: ?s.Juice) void {
    const top = (if (juice) |j| j.handle() else s.Juice.top).y - s.center.y;
    box(-38, -75, 76, 80, 0.2, rgb(0xdff6fb));
    if (juice) |j| {
        if (j.done < j.count) j.fruit.draw(.init(0, top + 137), 0.72, 0, 1);
    }
    box(-27, top, 54, 104, 0.2, rgb(0x7d8ba1));
    box(-50, top - 14, 100, 28, 0.7, ui.teal);
    for ([_]f32{ -36, 36 }) |x| line(x, -72, x, 2, 5, rgb(0x8fd6e8));

    line(-60, 58, -128, 58, 24, rgb(0x1f7f9c));
    line(60, 70, 124, 70, 24, rgb(0x1f7f9c));
    box(-80, -10, 160, 148, 0.3, rgb(0x1f7f9c));
    box(-80, -18, 160, 148, 0.3, rgb(0x4fc1d8));
    art.gloss(-62, -2, 20, 104, 0.5);
    dot(34, 88, 16, ui.paper);
    box(-120, 124, 240, 50, 0.5, rgb(0x2f3b50));

    box(-190, 76, 92, 98, 0.2, rgb(0xdff6fb));
    box(92, 88, 84, 86, 0.2, rgb(0xc98a55));
    if (juice) |j| {
        const full = (@as(f32, @floatFromInt(j.done)) + j.depth) / @as(f32, @floatFromInt(j.count));
        box(-182, 168 - 82 * full, 76, 82 * full, 0.1, j.color);
        oval(134, 90, 36, 6 + 10 * full, art.mix(j.color, wood, 0.35));
    }
}

/// An empty measuring jug, 212 by 282 inside.
pub fn jug() void {
    box(96, -92, 89, 136, 0.46, rgb(0x8fd6e8));
    box(112, -75, 55, 101, 0.42, ui.paper);
    box(-116, -146, 232, 302, 0.23, rgb(0x8fd6e8));
    box(-106, -136, 212, 282, 0.16, rgb(0xdff6fb));
    for (1..10) |i| {
        const y = -136 + 282 * @as(f32, @floatFromInt(i)) / 10;
        line(-96, y, -68, y, 3, ui.teal.fade(0.5));
    }
}
