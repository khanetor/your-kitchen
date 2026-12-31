//! Original food and kitchen props, drawn with raylib primitives.
const rl = @import("raylib");
const V = rl.Vector2;
const C = rl.Color;

pub fn rgb(hex: u24) C {
    return .init(@truncate(hex >> 16), @truncate(hex >> 8), @truncate(hex), 255);
}

pub fn mix(a: C, b: C, t: f32) C {
    return .init(channel(a.r, b.r, t), channel(a.g, b.g, t), channel(a.b, b.b, t), 255);
}

fn channel(a: u8, b: u8, t: f32) u8 {
    const start: f32 = @floatFromInt(a);
    return @intFromFloat(start + (@as(f32, @floatFromInt(b)) - start) * @max(0, @min(t, 1)));
}

pub fn box(x: f32, y: f32, w: f32, h: f32, rounding: f32, color: C) void {
    rl.drawRectangleRounded(.init(x, y, w, h), rounding, 12, color);
}

pub fn dot(x: f32, y: f32, r: f32, color: C) void {
    rl.drawCircleV(.init(x, y), r, color);
}

pub fn oval(x: f32, y: f32, w: f32, h: f32, color: C) void {
    rl.drawEllipseV(.init(x, y), w, h, color);
}

pub fn line(x: f32, y: f32, a: f32, b: f32, weight: f32, color: C) void {
    rl.drawLineEx(.init(x, y), .init(a, b), weight, color);
    dot(x, y, weight / 2, color);
    dot(a, b, weight / 2, color);
}

pub fn push(p: V, scale: f32, rotation: f32) void {
    rl.gl.rlPushMatrix();
    rl.gl.rlTranslatef(p.x, p.y, 0);
    rl.gl.rlRotatef(rotation, 0, 0, 1);
    rl.gl.rlScalef(scale, scale, 1);
}

pub fn pop() void {
    rl.gl.rlPopMatrix();
}

pub const Loaf = struct {
    skin: C,
    inside: C,
    detail: C,
    striped: bool = false,
};

pub const salmon: Loaf = .{ .skin = rgb(0xdd6146), .inside = rgb(0xff906b), .detail = rgb(0xffc1a3), .striped = true };
pub const beef: Loaf = .{ .skin = rgb(0xa43545), .inside = rgb(0xdf5c62), .detail = rgb(0xf79889), .striped = true };
pub const guanciale: Loaf = .{ .skin = rgb(0xa95541), .inside = rgb(0xf59583), .detail = rgb(0xffdfbe), .striped = true };
pub const lemongrass: Loaf = .{ .skin = rgb(0x7b9e48), .inside = rgb(0xccd971), .detail = rgb(0xf9e6a8) };
pub const avocado: Loaf = .{ .skin = rgb(0x3a7448), .inside = rgb(0xbdd968), .detail = rgb(0xf0ed90) };
pub const orange: Loaf = .{ .skin = rgb(0xeb7b20), .inside = rgb(0xffad37), .detail = rgb(0xffd770) };
pub const mango: Loaf = .{ .skin = rgb(0xf28c38), .inside = rgb(0xffc641), .detail = rgb(0xffe78d) };

pub const carrot: Loaf = .{ .skin = rgb(0xd9672a), .inside = rgb(0xff9a45), .detail = rgb(0xfff3dc) };

pub const Sprite = enum {
    banh_mi,
    baguette,
    pork,
    pickles,
    sashimi,
    fillet,
    cutlet,
    chicken,
    pho,
    spicy_soup,
    beef,
    curry,
    rice,
    eel,
    omelet,
    pasta,
    smoothie,
    orange_juice,
    mango_juice,
    orange,
    lemon,
    lime,
    leaf,
    chili,

    pub fn draw(self: Sprite, p: V, scale: f32, rotation: f32, cook: f32) void {
        if (scale <= 0) return;
        push(p, scale, rotation);
        defer pop();
        switch (self) {
            .sashimi, .fillet, .beef, .eel, .pork => {
                const fish = switch (self) {
                    .eel => Loaf{ .skin = rgb(0x783529), .inside = rgb(0xc9764c), .detail = rgb(0xfabb73), .striped = true },
                    .pork => Loaf{ .skin = rgb(0x7d3a22), .inside = rgb(0xbf6a34), .detail = rgb(0x6b2f1e), .striped = true },
                    .fillet => Loaf{ .skin = rgb(0xb9643a), .inside = rgb(0xf0a765), .detail = rgb(0xffdcae), .striped = true },
                    .beef => beef,
                    else => salmon,
                };
                const raw = switch (self) {
                    .pork => rgb(0xf39a8f),
                    .fillet => salmon.inside,
                    else => fish.inside,
                };
                const char = if (self == .sashimi or self == .beef) 0 else @max(0, (cook - 1) * 1.7);
                const w: f32 = if (self == .fillet or self == .eel) 176 else if (self == .pork) 124 else 112;
                const h: f32 = if (self == .sashimi or self == .pork) 58 else 72;
                box(-w / 2, -h / 2 + 10, w, h, 0.57, mix(fish.skin, rgb(0x4c2923), char));
                box(-w / 2, -h / 2, w, h, 0.57, mix(mix(raw, fish.inside, cook), rgb(0x582c21), char));
                for (0..5) |i| {
                    const x: f32 = -w * 0.34 + @as(f32, @floatFromInt(i)) * w * 0.16;
                    line(x - 7, -h * 0.34, x + 6, h * 0.3, if (self == .eel) 6 else 4, mix(mix(raw, fish.detail, 0.3 + 0.7 * cook), fish.skin, char));
                }
            },
            .baguette => {
                const crust = mix(mix(rgb(0xf6d9a0), rgb(0xdb8f3d), cook), rgb(0x4c2923), (cook - 1) * 1.7);
                const crumb = mix(rgb(0xfff4d8), rgb(0x8a5a35), (cook - 1) * 1.7);
                box(-112, -26, 224, 66, 0.9, mix(crust, rgb(0x6b3420), 0.4));
                box(-112, -36, 224, 66, 0.9, crust);
                box(-98, -19, 196, 36, 0.9, crumb);
                for (0..4) |i| {
                    const x = @as(f32, @floatFromInt(i)) * 52 - 86;
                    line(x, -29, x + 20, -25, 5, mix(crust, .white, 0.45));
                }
            },
            .pickles => {
                for (0..22) |i| {
                    const n: f32 = @floatFromInt(i);
                    const d = @sqrt(n / 22) * 40;
                    const x = @cos(n * 2.4) * d;
                    const y = @sin(n * 2.4) * d * 0.45;
                    const lean = 9 * @sin(n * 1.7);
                    line(x - 17, y + lean, x + 17, y - lean, 6, if (i % 2 == 0) rgb(0xff9238) else rgb(0xfffaf0));
                }
            },
            .banh_mi => {
                Sprite.baguette.draw(.init(0, 14), 0.86, 0, 1);
                Sprite.leaf.draw(.init(-58, -4), 0.55, -14, 1);
                Sprite.pork.draw(.init(-24, 2), 0.55, -10, 1);
                Sprite.pork.draw(.init(26, 4), 0.55, -10, 1);
                Sprite.pickles.draw(.init(10, -10), 0.75, 0, 1);
                Sprite.chili.draw(.init(66, 0), 0.42, 10, 1);
            },
            .chicken, .cutlet => {
                const w: f32 = if (self == .cutlet) 85 else 56;
                const h: f32 = if (self == .cutlet) 48 else 42;
                const tone = mix(mix(rgb(0xffa295), rgb(0xe79a35), cook), rgb(0x48251f), (cook - 1) * 1.8);
                oval(0, 10, w, h, mix(tone, rgb(0x733324), 0.44));
                oval(0, 0, w, h, tone);
                for (0..34) |i| {
                    const f: f32 = @floatFromInt(i);
                    const dist = @sqrt(f / 34) * 0.88;
                    const x = @cos(f * 2.4) * w * dist;
                    const y = @sin(f * 2.4) * h * dist;
                    dot(x, y, 2 + @mod(f, 4), mix(tone, if (i % 3 == 0) rgb(0x833e25) else rgb(0xffdf75), 0.54));
                }
            },
            .rice, .curry, .omelet => {
                const tone = switch (self) {
                    .rice => rgb(0xfff7df),
                    .curry => rgb(0xc6753a),
                    else => mix(rgb(0xffc744), rgb(0x9c5424), (cook - 1) * 2),
                };
                oval(0, 12, 86, 47, mix(tone, rgb(0xaa6a3d), 0.37));
                oval(0, 0, 86, 47, tone);
                if (self == .omelet) {
                    oval(-20, -17, 41, 11, rgb(0xffdd69));
                    rl.drawSplineBezierCubic(&.{ .init(-61, 5), .init(-14, -34), .init(19, 34), .init(64, -1) }, 8, rgb(0xdb5240));
                } else for (0..34) |i| {
                    const n: f32 = @floatFromInt(i);
                    const d = @sqrt(n / 34) * 0.91;
                    if (self == .rice) {
                        oval(77 * @cos(n * 2.4) * d, 44 * @sin(n * 2.4) * d, 7, 3, if (i % 3 == 0) rgb(0xe9d8ae) else .white);
                    } else if (i % 4 == 0) {
                        box(77 * @cos(n * 2.4) * d - 8, 42 * @sin(n * 2.4) * d - 5, 19, 13, 0.35, if (i % 8 == 0) rgb(0xffa042) else rgb(0xedd082));
                    }
                }
            },
            .pho, .spicy_soup, .pasta => {
                const tone = switch (self) {
                    .pho => rgb(0xe8a359),
                    .spicy_soup => rgb(0xd46c3e),
                    else => rgb(0xf4b53e),
                };
                oval(0, 9, 91, 53, mix(tone, rgb(0x753f32), 0.42));
                oval(0, 0, 91, 53, tone);
                for (0..9) |i| {
                    const y: f32 = @as(f32, @floatFromInt(i)) * 9 - 36;
                    const x = 67 - @abs(y) * 0.45;
                    rl.drawSplineBezierCubic(&.{ .init(-x, y + 15), .init(-15, y - 32), .init(23, y + 32), .init(x, y - 10) }, 5, if (i % 2 == 0) rgb(0xfff0ba) else rgb(0xffd888));
                }
                for (0..8) |i| {
                    const n: f32 = @floatFromInt(i);
                    dot(@cos(n * 2.4) * 72, @sin(n * 2.4) * 35, 4, if (i % 3 == 0) rgb(0xae5233) else rgb(0x5c904e));
                }
            },
            .smoothie, .orange_juice, .mango_juice => {
                const tone = switch (self) {
                    .smoothie => rgb(0xb5d96b),
                    .orange_juice => rgb(0xffa943),
                    else => rgb(0xffcf45),
                };
                line(13, -45, 38, -93, 12, rgb(0xf06c80));
                line(25, -69, 34, -86, 6, rgb(0xffc0c9));
                box(-52, -58, 104, 132, 0.39, rgb(0xd1e9e2));
                box(-44, -42, 88, 111, 0.35, tone);
                oval(0, -41, 44, 10, mix(tone, .white, 0.36));
                line(-31, -23, -31, 42, 7, mix(tone, .white, 0.55));
                dot(19, 36, 5, mix(tone, .white, 0.36));
                dot(30, 18, 3, mix(tone, .white, 0.36));
            },
            .lemon, .lime, .orange => {
                const rind = switch (self) {
                    .lemon => rgb(0xffbe37),
                    .lime => rgb(0x7eb849),
                    else => rgb(0xff8b23),
                };
                dot(0, 7, 43, mix(rind, rgb(0x78432f), 0.33));
                dot(0, 0, 43, rind);
                dot(0, 0, 35, mix(rind, .white, 0.37));
                for (0..8) |i| {
                    const angle = @as(f32, @floatFromInt(i)) * 0.7854;
                    line(0, 0, @cos(angle) * 34, @sin(angle) * 34, 2.5, rgb(0xfff2bd));
                }
                dot(0, 0, 4, rgb(0xfff2bd));
            },
            .leaf => {
                oval(-19, 6, 42, 23, rgb(0x4d9549));
                oval(17, -4, 42, 23, rgb(0x77b957));
                line(-42, 16, 45, -10, 4, rgb(0xc1d579));
            },
            .chili => {
                rl.drawSplineBezierCubic(&.{ .init(-42, 12), .init(-4, 36), .init(21, 29), .init(32, -14) }, 16, rgb(0xe94d39));
                line(32, -17, 43, -26, 7, rgb(0x5b904c));
            },
        }
    }
};

pub fn hat(p: V, scale: f32, rotation: f32) void {
    push(p, scale, rotation);
    defer pop();
    box(-48, -11, 96, 47, 0.34, rgb(0xe8c8a5));
    box(-48, -17, 96, 42, 0.32, rgb(0xfff8e7));
    dot(-38, -33, 29, rgb(0xfff8e7));
    dot(0, -46, 36, rgb(0xfff8e7));
    dot(38, -33, 29, rgb(0xfff8e7));
    line(-21, -15, -21, -1, 5, rgb(0xe8c8a5));
    line(21, -15, 21, -1, 5, rgb(0xe8c8a5));
}

pub fn star(p: V, radius: f32, color: C) void {
    for (0..10) |i| {
        const a = @as(f32, @floatFromInt(i)) * 0.62831853 - 1.5707963;
        const b = a + 0.62831853;
        const r1 = if (i % 2 == 0) radius else radius * 0.49;
        const r2 = if (i % 2 == 0) radius * 0.49 else radius;
        rl.drawTriangle(p, p.add(.init(@cos(b) * r2, @sin(b) * r2)), p.add(.init(@cos(a) * r1, @sin(a) * r1)), color);
    }
}
