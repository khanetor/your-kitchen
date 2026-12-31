//! The food. Every sprite is drawn around the origin, about 100 to 220 units wide.
const std = @import("std");
const art = @import("art.zig");
const V = art.V;
const C = art.C;
const rgb = art.rgb;
const mix = art.mix;
const box = art.box;
const dot = art.dot;
const oval = art.oval;
const line = art.line;
const path = art.path;
const blob = art.blob;

const burnt = rgb(0x3b1f1a);

pub const Sprite = enum {
    sashimi,
    fillet,
    cutlet,
    tonkatsu,
    chicken,
    beef,
    shank,
    pork,
    eel,
    guanciale,
    yolk,
    rice,
    curry,
    omelet,
    ketchup_omelet,
    noodles,
    spaghetti,
    baguette,
    pickles,
    lettuce,
    shiso,
    basil,
    coriander,
    parsley,
    mint,
    chili,
    lemon,
    lime,
    orange,
    smoothie,
    orange_juice,
    mango_juice,

    /// What the player sees while carrying it.
    pub fn name(self: Sprite) [:0]const u8 {
        return switch (self) {
            .sashimi => "Salmon Slice",
            .fillet => "Salmon Fillet",
            .cutlet => "Pork Cutlet",
            .tonkatsu => "Crispy Pork",
            .chicken => "Chicken",
            .beef => "Rare Beef",
            .shank => "Beef Shank",
            .pork => "Grilled Pork",
            .eel => "Grilled Eel",
            .guanciale => "Crispy Guanciale",
            .yolk => "Egg Yolk",
            .rice => "Rice",
            .curry => "Curry Sauce",
            .omelet => "Omelet",
            .ketchup_omelet => "Omelet with Ketchup",
            .noodles => "Rice Noodles",
            .spaghetti => "Spaghetti",
            .baguette => "Baguette",
            .pickles => "Pickled Carrot & Daikon",
            .lettuce => "Lettuce",
            .shiso => "Shiso Leaf",
            .basil => "Thai Basil",
            .coriander => "Coriander",
            .parsley => "Parsley",
            .mint => "Mint",
            .chili => "Red Chili",
            .lemon => "Lemon Slice",
            .lime => "Lime Slice",
            .orange => "Orange Slice",
            .smoothie => "Avocado Smoothie",
            .orange_juice => "Orange Drink",
            .mango_juice => "Mango Juice",
        };
    }

    /// `cook` is 0 when raw, 1 when done and higher when burning.
    pub fn draw(self: Sprite, p: V, scale: f32, rotation: f32, cook: f32) void {
        if (scale <= 0) return;
        art.push(p, scale, rotation);
        defer art.pop();
        art.outlined(3.5, paint, .{ self, cook });
    }

    /// The bare shape with a coloured rim, to show where it belongs.
    pub fn ghost(self: Sprite, p: V, scale: f32, rotation: f32, rim: C, inside: C) void {
        art.push(p, scale, rotation);
        defer art.pop();
        art.silhouette(7, rim, paint, .{ self, 1 });
        art.silhouette(1.5, inside, paint, .{ self, 1 });
    }

    fn paint(self: Sprite, cook: f32) void {
        const char = (cook - 1) * 1.7;
        switch (self) {
            .sashimi => {
                slab(116, 58, rgb(0xe2552f), rgb(0xff8552));
                for (0..5) |i| {
                    const x = @as(f32, @floatFromInt(i)) * 21 - 44;
                    path(&.{ .init(x - 6, -22), .init(x + 5, -4), .init(x - 1, 20) }, 4.5, rgb(0xffd2b5));
                }
                art.gloss(-46, -25, 70, 8, 0.5);
            },
            .fillet => {
                const top = mix(mix(rgb(0xff7f50), rgb(0xf2a04a), cook), burnt, char);
                const shape = [_]V{ .init(-90, 6), .init(-76, -28), .init(-24, -40), .init(44, -36), .init(88, -18), .init(92, 10), .init(60, 34), .init(0, 40), .init(-62, 34) };
                lower(&shape, 11, mix(rgb(0x8b99a3), burnt, char));
                blob(&shape, top);
                for (0..6) |i| {
                    const x = @as(f32, @floatFromInt(i)) * 28 - 66;
                    path(&.{ .init(x - 7, -24), .init(x + 9, 0), .init(x - 5, 26) }, 5, mix(mix(rgb(0xffc7a6), rgb(0xffdf9e), cook), burnt, char));
                }
                if (cook > 0.75) for (0..3) |i| {
                    const x = @as(f32, @floatFromInt(i)) * 44 - 58;
                    line(x, 24, x + 24, -24, 7, mix(top, rgb(0x7a3b16), 0.75));
                };
                art.gloss(-58, -32, 96, 8, 0.45);
            },
            .cutlet => {
                const crust = mix(mix(rgb(0xf6cf92), rgb(0xe08a26), cook), burnt, char);
                const shape = [_]V{ .init(-86, 4), .init(-74, -34), .init(-26, -48), .init(30, -44), .init(76, -30), .init(88, 6), .init(62, 38), .init(6, 46), .init(-54, 40) };
                lower(&shape, 11, mix(crust, rgb(0x6b2f12), 0.55));
                blob(&shape, crust);
                crumbs(76, 38, 46, crust);
            },
            .tonkatsu => {
                for (0..5) |i| {
                    const x = @as(f32, @floatFromInt(i)) * 33 - 82;
                    const tall = 74 - @abs(@as(f32, @floatFromInt(i)) - 2) * 9;
                    box(x, -tall / 2 + 12, 30, tall, 0.4, rgb(0x9c5213));
                    box(x, -tall / 2, 30, tall, 0.4, rgb(0xe39127));
                    // The cut face shows juicy pork under the crust.
                    box(x + 4, tall / 2 - 17, 22, 21, 0.4, rgb(0xffe1cf));
                    for (0..5) |j| {
                        const n: f32 = @floatFromInt(j);
                        line(x + 7 + @mod(n * 7, 15), -tall / 2 + 9 + n * 8, x + 12 + @mod(n * 7, 15), -tall / 2 + 7 + n * 8, 4, if (j % 2 == 0) rgb(0xffcf6b) else rgb(0xb7651a));
                    }
                }
            },
            .chicken => {
                const crust = mix(mix(rgb(0xffb09c), rgb(0xdd7f20), cook), burnt, char);
                const shape = [_]V{ .init(-60, 6), .init(-54, -22), .init(-30, -40), .init(-2, -36), .init(22, -46), .init(50, -28), .init(60, 2), .init(46, 28), .init(16, 34), .init(-14, 44), .init(-46, 32) };
                lower(&shape, 9, mix(crust, rgb(0x6b2f12), 0.55));
                blob(&shape, crust);
                crumbs(46, 28, 24, crust);
                art.gloss(-34, -30, 34, 9, 0.35);
            },
            .beef, .shank => {
                const meat = if (self == .beef) rgb(0xe5495a) else rgb(0xa8633f);
                const fat = if (self == .beef) rgb(0xffd9d2) else rgb(0xf0cfa0);
                for ([_][3]f32{ .{ -34, 8, -16 }, .{ 2, -6, 4 }, .{ 38, 6, 18 } }) |slice| {
                    art.push(.init(slice[0], slice[1]), 1, slice[2]);
                    defer art.pop();
                    const shape = [_]V{ .init(-34, 4), .init(-28, -28), .init(4, -36), .init(32, -22), .init(36, 10), .init(14, 34), .init(-20, 28) };
                    lower(&shape, 5, mix(meat, burnt, 0.6));
                    blob(&shape, fat);
                    art.push(.init(1, 1), 0.84, 0);
                    blob(&shape, meat);
                    art.pop();
                    path(&.{ .init(-18, -12), .init(-4, -4), .init(12, -14) }, 3.5, fat);
                    path(&.{ .init(-14, 12), .init(2, 8), .init(18, 16) }, 3.5, fat);
                }
            },
            .pork => {
                const top = mix(mix(rgb(0xf58d86), rgb(0xc4611f), cook), burnt, char);
                const shape = [_]V{ .init(-62, 4), .init(-54, -24), .init(-12, -32), .init(34, -28), .init(62, -10), .init(58, 18), .init(20, 30), .init(-34, 28) };
                lower(&shape, 8, mix(top, rgb(0x4a1c12), 0.6));
                blob(&shape, top);
                for (0..4) |i| {
                    const x = @as(f32, @floatFromInt(i)) * 27 - 44;
                    line(x - 5, 17, x + 9, -18, 6, mix(top, rgb(0x3d160d), 0.2 + 0.55 * @min(cook, 1)));
                }
                art.gloss(-36, -26, 52, 7, 0.5);
            },
            .eel => {
                const top = mix(mix(rgb(0xb7a27a), rgb(0x9c4a1a), cook), burnt, char);
                slab(180, 66, mix(top, rgb(0x2f1710), 0.7), top);
                line(-80, 0, 80, 0, 4, mix(top, burnt, 0.45));
                for (0..8) |i| {
                    const x = @as(f32, @floatFromInt(i)) * 21 - 74;
                    path(&.{ .init(x + 8, -26), .init(x, 0), .init(x + 8, 26) }, 4, mix(top, rgb(0xffb45c), 0.6));
                }
                for (0..14) |i| {
                    const n: f32 = @floatFromInt(i);
                    oval(@sin(n * 2.7) * 70, @cos(n * 4.1) * 20, 4.5, 3, rgb(0xfff0c9));
                }
                art.gloss(-72, -29, 110, 8, 0.45);
            },
            .guanciale => for ([_][3]f32{ .{ -36, 10, -14 }, .{ 30, 14, 10 }, .{ -6, -14, 24 }, .{ 46, -16, -20 }, .{ -48, -20, 8 } }) |chunk| {
                art.push(.init(chunk[0], chunk[1]), 1, chunk[2]);
                defer art.pop();
                box(-22, -9, 44, 32, 0.35, rgb(0x7d2f1c));
                box(-22, -16, 44, 32, 0.35, rgb(0xd2603c));
                box(-22, -7, 44, 9, 0.2, rgb(0xffe3bd));
                art.gloss(-15, -14, 26, 5, 0.45);
            },
            .yolk => {
                oval(0, 6, 36, 30, rgb(0xd97a00));
                oval(0, 0, 36, 31, rgb(0xffb400));
                art.push(.init(-12, -14), 1, -24);
                art.gloss(-11, -5, 22, 10, 0.8);
                art.pop();
            },
            .rice => {
                const shape = [_]V{ .init(-88, 16), .init(-78, -14), .init(-42, -40), .init(4, -48), .init(50, -38), .init(80, -12), .init(88, 18), .init(56, 42), .init(0, 48), .init(-56, 42) };
                lower(&shape, 8, rgb(0xb9b4c4));
                blob(&shape, rgb(0xfbf8f2));
                for (0..44) |i| {
                    const p = scatter(i, 44, 76, 38);
                    const lean = @sin(@as(f32, @floatFromInt(i)) * 3.7) * 4;
                    line(p.x - 5, p.y - lean, p.x + 5, p.y + lean, 7, rgb(0xd5cfd9));
                    line(p.x - 5, p.y - lean - 1.5, p.x + 5, p.y + lean - 1.5, 5, .white);
                }
            },
            .curry => {
                const shape = [_]V{ .init(-86, 2), .init(-70, -32), .init(-20, -44), .init(36, -42), .init(80, -20), .init(88, 12), .init(54, 38), .init(4, 44), .init(-54, 36) };
                lower(&shape, 5, rgb(0x5c2608));
                blob(&shape, rgb(0xb0591a));
                for ([_][3]f32{ .{ -40, -8, 0 }, .{ 8, 14, 1 }, .{ 44, -10, 0 }, .{ -14, -26, 1 }, .{ -48, 18, 1 }, .{ 40, 22, 0 } }) |chunk| {
                    const color = if (chunk[2] == 0) rgb(0xff8a1f) else rgb(0xffd977);
                    box(chunk[0] - 13, chunk[1] - 4, 27, 20, 0.5, mix(color, rgb(0x5c2608), 0.55));
                    box(chunk[0] - 13, chunk[1] - 9, 27, 20, 0.5, color);
                }
                art.gloss(-56, -34, 60, 7, 0.4);
            },
            .omelet, .ketchup_omelet => {
                const egg = mix(rgb(0xffc71f), burnt, char);
                const shape = [_]V{ .init(-96, 6), .init(-66, -28), .init(-10, -44), .init(48, -36), .init(96, -4), .init(62, 32), .init(4, 44), .init(-58, 34) };
                lower(&shape, 9, mix(egg, rgb(0xa65300), 0.65));
                blob(&shape, egg);
                path(&.{ .init(-66, 16), .init(-6, 30), .init(58, 18) }, 5, mix(egg, rgb(0xd98a00), 0.7));
                art.gloss(-48, -34, 80, 10, 0.55);
                if (self == .omelet) return;
                const zigzag = [_]V{ .init(-60, 0), .init(-40, -16), .init(-22, 10), .init(-2, -18), .init(18, 10), .init(38, -14), .init(58, 6) };
                path(&zigzag, 14, rgb(0x9f160f));
                path(&zigzag, 10, rgb(0xee3524));
            },
            .noodles => nest(rgb(0xfff6e0), rgb(0xcbb48c)),
            .spaghetti => {
                nest(rgb(0xffd65c), rgb(0xb9791a));
                for (0..12) |i| {
                    const p = scatter(i, 12, 70, 36);
                    dot(p.x, p.y, 2.5, art.ink);
                }
            },
            .baguette => {
                const crust = mix(mix(rgb(0xf5cf86), rgb(0xd9822b), cook), burnt, char);
                box(-114, -22, 228, 66, 0.95, mix(crust, rgb(0x6b2f12), 0.55));
                box(-114, -36, 228, 68, 0.95, crust);
                box(-99, -17, 198, 36, 0.95, mix(crust, rgb(0x6b2f12), 0.4));
                box(-97, -14, 194, 32, 0.95, mix(rgb(0xfff2cf), burnt, char));
                for (0..5) |i| {
                    const x = @as(f32, @floatFromInt(i)) * 42 - 92;
                    line(x, -25, x + 22, -29, 6, mix(crust, rgb(0xfff0c4), 0.65));
                }
            },
            .pickles => for (0..26) |i| {
                const p = scatter(i, 26, 44, 22);
                const lean = 11 * @sin(@as(f32, @floatFromInt(i)) * 1.9);
                const color = if (i % 2 == 0) rgb(0xff7d14) else rgb(0xfffdf6);
                line(p.x - 18, p.y + lean, p.x + 18, p.y - lean, 9, mix(color, rgb(0x7a3a1c), 0.5));
                line(p.x - 18, p.y + lean - 1, p.x + 18, p.y - lean - 1, 6, color);
            },
            .lettuce => {
                var ruffle: [22]V = undefined;
                for ([_]f32{ 1, 0.8, 0.58 }, [_]C{ rgb(0x4f9a1c), rgb(0x86cc2f), rgb(0xc2ea6a) }) |size, color| {
                    for (&ruffle, 0..) |*p, i| {
                        const angle = @as(f32, @floatFromInt(i)) * std.math.tau / 22.0;
                        const r = size * (if (i % 2 == 0) @as(f32, 1) else 0.84);
                        p.* = .init(@cos(angle) * 70 * r, @sin(angle) * 46 * r);
                    }
                    blob(&ruffle, color);
                }
                for ([_]f32{ -26, 0, 26 }) |y| path(&.{ .init(-34, 2), .init(0, y * 0.5), .init(36, y) }, 4, rgb(0xf0ffc0));
            },
            .shiso => {
                var teeth: [36]V = undefined;
                for (&teeth, 0..) |*p, i| {
                    const angle = @as(f32, @floatFromInt(i)) * std.math.tau / 36.0;
                    const jag: f32 = if (i % 2 == 0) 1.06 else 0.92;
                    const wide = 40 * (1 - 0.32 * @cos(angle));
                    p.* = .init(@cos(angle) * 60 * jag, @sin(angle) * wide * jag);
                }
                art.solid(&teeth, rgb(0x3f9428));
                line(-78, 0, 50, 0, 5, rgb(0xa9dc6a));
                for ([_]f32{ -34, -12, 10, 30 }) |x| {
                    const reach = 26 - @abs(x + 12) * 0.32;
                    line(x, 0, x + 15, -reach, 3.5, rgb(0x8acb52));
                    line(x, 0, x + 15, reach, 3.5, rgb(0x8acb52));
                }
            },
            .basil => {
                path(&.{ .init(-58, 22), .init(-14, 8), .init(40, -6) }, 6, rgb(0x7d3a78));
                leaf(-26, 12, 118, 44, rgb(0x3f9a2f));
                leaf(-16, 4, -98, 46, rgb(0x57b53a));
                leaf(14, 2, 78, 42, rgb(0x3f9a2f));
                leaf(18, -4, -62, 42, rgb(0x57b53a));
                leaf(36, -6, -4, 46, rgb(0x6cc948));
            },
            .mint => {
                line(-6, 44, 0, 0, 6, rgb(0x5aa04a));
                leaf(0, 14, 24, 46, rgb(0x2fa55c));
                leaf(0, 14, 156, 46, rgb(0x2fa55c));
                leaf(0, 0, -38, 48, rgb(0x44c777));
                leaf(0, 0, -142, 48, rgb(0x44c777));
                leaf(0, -4, -90, 44, rgb(0x6fe39a));
            },
            .coriander => for ([_][3]f32{ .{ -30, 6, -48 }, .{ 32, 8, 46 }, .{ 0, -12, 0 } }) |sprig| {
                path(&.{ .init(0, 52), .init(sprig[0] * 0.35, 30), .init(sprig[0], sprig[1]) }, 5, rgb(0x8fce4a));
                frond(sprig[0], sprig[1], sprig[2], 34, rgb(0x4fb233));
            },
            .parsley => {
                line(0, 50, 0, 0, 6, rgb(0x6fb23a));
                for ([_][3]f32{ .{ -6, 20, -72 }, .{ 6, 20, 72 }, .{ 0, 2, 0 } }) |sprig| frond(sprig[0], sprig[1], sprig[2], 46, rgb(0x2f9a2a));
            },
            .chili => {
                const bend = [_]V{ .init(-50, 6), .init(-22, 22), .init(10, 18), .init(34, -8) };
                path(&bend, 22, rgb(0x9f160f));
                path(&bend, 16, rgb(0xf0321f));
                path(&.{ .init(-34, 10), .init(-10, 17), .init(14, 9) }, 4, C.white.fade(0.6));
                line(34, -10, 40, -20, 15, rgb(0x4d9a2a));
                line(40, -20, 50, -32, 7, rgb(0x6cc03c));
            },
            .lemon, .lime, .orange => citrus(switch (self) {
                .lemon => rgb(0xffcf1f),
                .lime => rgb(0x6cbd2a),
                else => rgb(0xff8a14),
            }),
            .smoothie, .orange_juice, .mango_juice => {
                const drink = switch (self) {
                    .smoothie => rgb(0xa5d84c),
                    .orange_juice => rgb(0xff971f),
                    else => rgb(0xffc21a),
                };
                line(14, -40, 40, -98, 13, rgb(0xf2415c));
                for ([_]f32{ 0.45, 0.65, 0.85 }) |t| line(14 + 26 * t - 4, -40 - 58 * t + 2, 14 + 26 * t + 4, -40 - 58 * t - 2, 6, .white);
                box(-54, -60, 108, 136, 0.34, rgb(0xcdeff2));
                box(-46, -40, 92, 108, 0.32, drink);
                oval(0, -40, 46, 11, mix(drink, .white, 0.45));
                for ([_][3]f32{ .{ 20, 34, 6 }, .{ 30, 12, 4 }, .{ 6, 50, 4 } }) |b| dot(b[0], b[1], b[2], mix(drink, .white, 0.5));
                art.gloss(-40, -46, 13, 100, 0.65);
            },
        }
    }
};

/// The side of a thick piece: the same shape, further down.
fn lower(shape: []const V, by: f32, color: C) void {
    art.push(.init(0, by), 1, 0);
    blob(shape, color);
    art.pop();
}

fn slab(w: f32, h: f32, side: C, top: C) void {
    box(-w / 2, -h / 2 + 10, w, h, 0.5, side);
    box(-w / 2, -h / 2, w, h, 0.5, top);
}

/// Spreads `n` points evenly over an ellipse.
fn scatter(i: usize, n: usize, w: f32, h: f32) V {
    const f: f32 = @floatFromInt(i);
    const r = @sqrt((f + 0.5) / @as(f32, @floatFromInt(n)));
    return .init(@cos(f * 2.4) * w * r, @sin(f * 2.4) * h * r);
}

fn crumbs(w: f32, h: f32, n: usize, crust: C) void {
    for (0..n) |i| {
        const p = scatter(i, n, w, h);
        const lean = @sin(@as(f32, @floatFromInt(i)) * 5.3) * 4;
        line(p.x - 4, p.y + lean, p.x + 4, p.y - lean, 5, if (i % 3 == 0) mix(crust, rgb(0x6b2f12), 0.45) else mix(crust, rgb(0xfff0b0), 0.55));
    }
}

fn leaf(x: f32, y: f32, turn: f32, length: f32, color: C) void {
    art.push(.init(x, y), 1, turn);
    defer art.pop();
    blob(&.{ .init(0, 0), .init(length * 0.3, -length * 0.3), .init(length * 0.72, -length * 0.22), .init(length * 1.08, 0), .init(length * 0.72, length * 0.22), .init(length * 0.3, length * 0.3) }, color);
    line(4, 0, length * 0.86, 0, 3, mix(color, rgb(0xeaffc0), 0.6));
}

/// A flat leaf with frilly lobes, growing up from its stem.
fn frond(x: f32, y: f32, turn: f32, size: f32, color: C) void {
    art.push(.init(x, y), 1, turn);
    defer art.pop();
    const reach = [_]f32{ 0.55, 0.9, 0.62, 1, 0.66, 1.12, 0.66, 1, 0.62, 0.9, 0.55 };
    var edge: [reach.len + 1]V = undefined;
    edge[reach.len] = .init(0, 4);
    for (reach, 0..) |r, i| {
        const angle = std.math.degreesToRadians(@as(f32, @floatFromInt(i)) * 20 - 190);
        edge[i] = .init(@cos(angle) * size * r * 0.9, @sin(angle) * size * r - 6);
    }
    blob(&edge, color);
    for ([_]f32{ -0.7, 0, 0.7 }) |lean| line(0, 0, lean * size * 0.62, -size * (0.86 - @abs(lean) * 0.35), 3, mix(color, rgb(0xeaffc0), 0.55));
}

/// Loops of noodle, each with a dark edge so the strands stay apart.
fn nest(strand: C, edge: C) void {
    oval(0, 6, 90, 52, edge);
    for (0..9) |i| {
        const n: f32 = @floatFromInt(i);
        const r = 1 - n * 0.1;
        var loop: [9]V = undefined;
        for (&loop, 0..) |*p, j| {
            const angle = n * 1.9 + @as(f32, @floatFromInt(j)) * 0.56;
            const wobble = r * (1 + 0.06 * @sin(angle * 3 + n));
            p.* = .init(@cos(angle) * 82 * wobble, @sin(angle) * 46 * wobble);
        }
        path(&loop, 12, edge);
        path(&loop, 7.5, strand);
    }
}

fn citrus(rind: C) void {
    dot(0, 7, 44, mix(rind, rgb(0x6b2f12), 0.45));
    dot(0, 0, 44, rind);
    dot(0, 0, 37, rgb(0xfff8dc));
    for (0..8) |i| {
        const angle = @as(f32, @floatFromInt(i)) * std.math.pi / 4.0;
        art.push(.init(@cos(angle) * 5, @sin(angle) * 5), 1, @as(f32, @floatFromInt(i)) * 45);
        defer art.pop();
        blob(&.{ .init(0, 0), .init(23, -9), .init(28, 0), .init(23, 9) }, mix(rind, .white, 0.22));
    }
    art.gloss(-22, -32, 28, 8, 0.5);
}

/// Food on the cutting board, drawn to fill a 520 by 200 area.
pub const Produce = enum {
    salmon,
    beef,
    guanciale,
    lemongrass,
    carrot_daikon,
    avocado,
    oranges,
    mango,

    /// The colour that flies off the knife.
    pub fn juice(self: Produce) C {
        return switch (self) {
            .salmon => rgb(0xff8552),
            .beef => rgb(0xe5495a),
            .guanciale => rgb(0xf0816c),
            .lemongrass => rgb(0xc9dc73),
            .carrot_daikon => rgb(0xff8a1f),
            .avocado => rgb(0xb9dc4a),
            .oranges => rgb(0xff971f),
            .mango => rgb(0xffc21a),
        };
    }

    /// How far a cut goes above and below the middle.
    pub fn halfHeight(self: Produce) f32 {
        return if (self == .oranges) 60 else 94;
    }

    pub fn paint(self: Produce, cuts_done: u8) void {
        switch (self) {
            .salmon => {
                const shape = [_]V{ .init(-256, 4), .init(-226, -66), .init(-120, -94), .init(40, -98), .init(180, -84), .init(250, -36), .init(256, 24), .init(200, 78), .init(60, 96), .init(-100, 94), .init(-220, 66) };
                lower(&shape, 14, rgb(0x8b99a3));
                blob(&shape, rgb(0xff7f50));
                for (0..11) |i| {
                    const x = @as(f32, @floatFromInt(i)) * 43 - 212;
                    const reach = 78 - @abs(x) * 0.12;
                    path(&.{ .init(x - 12, -reach), .init(x + 16, 0), .init(x - 8, reach) }, 8, rgb(0xffc7a6));
                }
                art.gloss(-180, -84, 260, 14, 0.4);
            },
            .beef => {
                const shape = [_]V{ .init(-254, 0), .init(-232, -70), .init(-130, -96), .init(10, -90), .init(150, -98), .init(244, -60), .init(256, 10), .init(214, 78), .init(80, 94), .init(-70, 88), .init(-206, 76) };
                lower(&shape, 14, rgb(0x7d1f2c));
                blob(&shape, rgb(0xffdcd2));
                art.push(.init(0, 6), 0.92, 0);
                blob(&shape, rgb(0xdd4152));
                art.pop();
                for (0..15) |i| {
                    const p = scatter(i, 15, 200, 62);
                    const bend = @sin(@as(f32, @floatFromInt(i)) * 2.1) * 16;
                    path(&.{ .init(p.x - 30, p.y - bend), .init(p.x, p.y + bend * 0.4), .init(p.x + 30, p.y + bend) }, 6, rgb(0xffc4bd));
                }
                art.gloss(-170, -76, 220, 12, 0.35);
            },
            .guanciale => {
                box(-256, -82, 512, 190, 0.25, rgb(0x6f2d1a));
                box(-256, -96, 512, 190, 0.25, rgb(0xc9553c));
                for ([_]f32{ -64, -8, 48 }) |y| path(&.{ .init(-242, y), .init(-90, y - 9), .init(80, y + 8), .init(242, y - 2) }, 25, rgb(0xffe9cf));
                for (0..60) |i| {
                    const n: f32 = @floatFromInt(i);
                    dot(@mod(n * 0.7549, 1) * 484 - 242, -90 + @mod(n * 0.5698, 1) * 15, 3.5, art.ink);
                }
                art.gloss(-220, -76, 300, 10, 0.35);
            },
            .lemongrass => for ([_]f32{ -62, 2, 66 }, [_]f32{ 0, -14, 8 }) |y, shift| {
                box(-250 + shift, y - 22, 500, 50, 1, rgb(0x5f7a2a));
                box(-250 + shift, y - 27, 500, 50, 1, rgb(0x93bd3f));
                box(-250 + shift, y - 27, 360, 50, 1, rgb(0xc9dc73));
                box(-250 + shift, y - 27, 190, 50, 1, rgb(0xf4efc6));
                box(-250 + shift, y - 27, 70, 50, 1, rgb(0xe6b7c4));
                for ([_]f32{ -12, 2, 13 }) |fibre| line(-200 + shift, y + fibre - 2, 226 + shift, y + fibre - 2, 3, rgb(0x7f9a3a).fade(0.6));
                art.gloss(-226 + shift, y - 22, 420, 7, 0.45);
            },
            .carrot_daikon => {
                for ([_]f32{ -50, 52 }) |y| {
                    for ([_]f32{ 150, 180, 210 }) |turn| leaf(-218, y, turn, 74, if (turn == 180) rgb(0x6cc948) else rgb(0x3f9a2f));
                }
                const carrot = [_]V{ .init(-232, -50), .init(-214, -86), .init(-90, -90), .init(90, -76), .init(226, -58), .init(250, -48), .init(226, -38), .init(90, -22), .init(-90, -8), .init(-214, -14) };
                lower(&carrot, 7, rgb(0xa8420a));
                blob(&carrot, rgb(0xff8a1f));
                for ([_]f32{ -170, -110, -30, 50, 130 }, 0..) |x, i| line(x, if (i % 2 == 0) -76 else -34, x + 26, if (i % 2 == 0) -75 else -33, 5, rgb(0xd0600c));
                art.gloss(-196, -80, 260, 10, 0.45);
                const daikon = [_]V{ .init(-236, 52), .init(-216, 12), .init(-60, 6), .init(130, 12), .init(228, 34), .init(252, 52), .init(228, 66), .init(130, 88), .init(-60, 96), .init(-216, 92) };
                lower(&daikon, 7, rgb(0x9b98ac));
                blob(&daikon, rgb(0xfaf8f4));
                for ([_]f32{ -150, -50, 60 }) |x| line(x, 70, x + 34, 71, 4, rgb(0xcfcbd8));
                box(-226, 22, 44, 60, 1, rgb(0xc3e59a));
                art.gloss(-190, 18, 260, 9, 0.8);
            },
            .avocado => {
                const shape = [_]V{ .init(-256, 0), .init(-226, -44), .init(-110, -62), .init(30, -92), .init(160, -96), .init(246, -44), .init(256, 6), .init(240, 52), .init(160, 96), .init(30, 92), .init(-110, 62), .init(-226, 44) };
                lower(&shape, 14, rgb(0x1f3d16));
                blob(&shape, rgb(0x3d6b22));
                art.push(.init(2, 0), 0.92, 0);
                blob(&shape, rgb(0x9ccc33));
                art.pop();
                art.push(.init(8, 2), 0.78, 0);
                blob(&shape, rgb(0xeef08a));
                art.pop();
                oval(118, 4, 62, 50, rgb(0xa9b84a));
                oval(118, 10, 54, 41, rgb(0xd6dc78));
                art.gloss(-190, -34, 180, 10, 0.5);
            },
            .oranges => for (0..3) |i| {
                const x = @as(f32, @floatFromInt(i)) * 130 - 130;
                art.push(.init(x, 0), 1.42, 0);
                defer art.pop();
                if (i < cuts_done) {
                    citrus(rgb(0xff8a14));
                    continue;
                }
                dot(0, 6, 43, rgb(0xb34f00));
                dot(0, 0, 43, rgb(0xff8a14));
                for (0..14) |j| {
                    const p = scatter(j, 14, 32, 32);
                    dot(p.x, p.y, 1.8, rgb(0xd96a00));
                }
                art.gloss(-24, -30, 26, 12, 0.55);
                leaf(2, -38, -24, 24, rgb(0x57b53a));
            },
            .mango => {
                const shape = [_]V{ .init(-252, 14), .init(-226, -52), .init(-110, -90), .init(50, -96), .init(190, -70), .init(254, -8), .init(228, 54), .init(110, 90), .init(-60, 94), .init(-200, 74) };
                lower(&shape, 14, rgb(0x9c3d12));
                blob(&shape, rgb(0xf2662b));
                art.push(.init(0, 2), 0.93, 0);
                blob(&shape, rgb(0xffb114));
                art.pop();
                art.push(.init(0, 4), 0.82, 0);
                blob(&shape, rgb(0xffd23f));
                art.pop();
                for (0..9) |i| {
                    const p = scatter(i, 9, 160, 44);
                    path(&.{ .init(p.x - 34, p.y), .init(p.x, p.y - 5), .init(p.x + 34, p.y) }, 4, rgb(0xffe88f));
                }
                art.gloss(-160, -66, 220, 12, 0.5);
            },
        }
    }
};
