//! Cooking workbench and live feedback for each mini-game.
const std = @import("std");
const rl = @import("raylib");
const s = @import("steps.zig");
const art = @import("sprites.zig");
const ui = @import("ui.zig");
const kit = @import("equipment.zig");
const fx = @import("fx.zig");
const V = s.V;
const C = rl.Color;
const rgb = art.rgb;
const box = art.box;
const oval = art.oval;
const dot = art.dot;
const line = art.line;
const c = s.center;

pub fn hint(step: s.Step) [:0]const u8 {
    return switch (step) {
        .chop => "Press above the food and swipe down each dashed line.",
        .pour => "Hold to pour. Let go just before the liquid reaches the line.",
        .marinate => "Hold to speed up the clock. Release near the marked time.",
        .stir => "Hold and draw circles around the rim. Keep the pace in green.",
        .heat => "Hold to heat; release to cool. Keep the needle in green.",
        .fry => |f| if (f.sides == 1) "Tap each piece when its ring turns green to take it out." else "Tap when green to flip, then tap when green again to take it out.",
        .coat => "Drag and rub the food in each tray in numbered order.",
        .brush => "Hold and sweep over the whole piece before the brush runs dry.",
        .crack => "Tap when the needle crosses the green zone.",
        .skim => "Hold and sweep up foam. Drag to the discard bowl when full.",
        .blend => "Hold to blend; release to cool before the motor hits the red.",
        .bake => |v| if (v.on) "Tap to take it out when the needle is in the green." else "Turn the dial to the green mark, then let go.",
        .juice => "Hold the handle and press down slowly. Rushing clogs the juicer.",
        .plate => "Drag each ingredient from the tray onto the marked spot.",
    };
}

pub fn draw(step: s.Step, input: s.Input, active: bool) void {
    switch (step) {
        .chop => |v| chop(v, input, active),
        .pour => |v| pour(v),
        .marinate => |v| marinate(v),
        .stir => |v| stir(v, active),
        .heat => |v| heat(v),
        .fry => |v| fry(v, input, active),
        .coat => |v| coat(v),
        .brush => |v| brush(v, input, active),
        .crack => |v| crack(v),
        .skim => |v| skim(v),
        .blend => |v| blend(v),
        .bake => |v| bake(v),
        .juice => |v| juice(v),
        .plate => |v| plating(v, true),
    }
}

fn progress(label: [:0]const u8, value: f32, color: C) void {
    ui.middle(label, c.x, 546, 23, ui.ink);
    ui.bar(.init(445, 580, 390, 12), value, color);
}

fn hold(tool: kit.Tool, at: V, turn: f32, tip: C) void {
    art.push(at, 0.8, turn);
    kit.utensil(tool, tip);
    art.pop();
}

/// A pot or pan on the lit cooktop.
fn onCooktop(kind: kit.Tool, w: f32, surface: C, flame: f32) void {
    art.push(c, 1, 0);
    kit.cooktop();
    art.pop();
    kit.cookware(kind, c, w, surface);
    const base: f32 = if (kind == .pan or kind == .grill_pan) 22 else 42;
    const t: f32 = @floatCast(rl.getTime());
    for (0..15) |i| {
        const f: f32 = @floatFromInt(i);
        const angle = 0.4 + f * 0.167;
        const size = flame * (0.7 + 0.3 * @sin(t * 16 + f * 2));
        if (size < 0.05) continue;
        const x = c.x + @cos(angle) * w * 0.97;
        const y = c.y + base + @sin(angle) * w * s.Stir.squash;
        oval(x, y - size * 6, 9, 5 + size * 15, art.mix(rgb(0x4b8fe0), rgb(0xff8f2e), size));
        oval(x, y - size * 2, 4, 3 + size * 7, rgb(0xffe08a));
    }
}

fn onCounter(p: V, w: f32, surface: C) void {
    oval(p.x, p.y + w * s.Stir.squash + 34, w + 22, 22, rgb(0xb67d58).fade(0.23));
    kit.cookware(.bowl, p, w, surface);
}

fn board(w: f32, h: f32) void {
    const x = c.x - w / 2;
    const y = c.y - h / 2;
    box(x, y + 12, w, h, 0.17, rgb(0xa76343));
    box(x, y, w, h, 0.17, rgb(0xe9aa6f));
    rl.drawRectangleRoundedLinesEx(.init(x + 12, y + 12, w - 24, h - 24), 0.14, 12, 3, rgb(0xfbd3a0));
    for (0..4) |i| {
        const d: f32 = @floatFromInt(i);
        line(x + 28, y + 34 + d * (h - 65) / 3, x + w - 28, y + 31 + d * (h - 65) / 3, 2, rgb(0xce8c5b));
    }
}

fn chop(v: s.Chop, input: s.Input, active: bool) void {
    board(690, 304);
    const x = c.x - s.Chop.size.x / 2;
    const y = c.y - s.Chop.size.y / 2;
    box(x, y + 10, s.Chop.size.x, s.Chop.size.y, 0.24, v.food.skin);
    box(x, y, s.Chop.size.x, s.Chop.size.y, 0.24, v.food.inside);
    for (0..12) |i| {
        const d: f32 = @floatFromInt(i);
        if (v.food.striped) {
            rl.drawSplineBezierQuadratic(&.{ .init(x + 28 + d * 40, y + 13), .init(x + 50 + d * 40, y + 85), .init(x + 23 + d * 40, y + 185) }, 6, v.food.detail);
        } else {
            line(x + 21, y + 20 + d * 14.5, x + 498, y + 18 + d * 14.5, 4, v.food.detail.fade(0.64));
        }
    }
    for (0..v.cuts) |i| {
        const index: u8 = @intCast(i);
        const top = v.guide(index, 0);
        const end = v.guide(index, 1);
        if (index < v.done) {
            const a = v.guide(index, 0.13);
            const b = v.guide(index, 0.87);
            line(a.x, a.y, b.x, b.y, 7, v.food.skin);
        } else if (index == v.done) {
            for (0..13) |j| {
                const t: f32 = @as(f32, @floatFromInt(j)) / 13;
                const a = v.guide(index, t);
                const b = v.guide(index, t + 0.042);
                line(a.x, a.y, b.x, b.y, 5, if (t <= v.travel) ui.teal else ui.white);
            }
            dot(top.x, top.y, 10, ui.teal);
            dot(end.x, end.y, 7, ui.white);
        } else {
            const a = v.guide(index, 0.13);
            const b = v.guide(index, 0.87);
            line(a.x, a.y, b.x, b.y, 2, v.food.detail);
        }
    }
    if (active and input.down) {
        hold(.knife, input.pos, 28, .white);
    }
    var buf: [48]u8 = undefined;
    progress(ui.format(&buf, "{d} / {d} slices", .{ v.done, v.cuts }), @as(f32, @floatFromInt(v.done)) / @as(f32, @floatFromInt(v.cuts)), ui.teal);
}

fn pour(v: s.Pour) void {
    const x = 534;
    const top = 209;
    const w = 212;
    const h = 282;
    art.push(c, 1, 0);
    kit.jug();
    art.pop();
    var base: f32 = 0;
    for (v.tops[0..v.liquids.len], v.liquids) |level, liquid| {
        if (level <= base) break;
        box(x, top + h * (1 - level), w, h * (level - base), 0, liquid.color);
        base = level;
    }
    if (v.i < v.liquids.len) {
        const y = top + h * (1 - v.target());
        const liquid = v.liquids[v.i];
        line(x - 22, y, x + w + 22, y, 5, ui.teal);
        ui.text("FILL TO HERE", x + w + 36, y - 16, 23, ui.teal);
        if (v.flow > 0) {
            line(c.x, top - 36, c.x, top + h * (1 - v.level), 5 + v.flow * 52, liquid.color);
            oval(c.x, top + h * (1 - v.level), 24, 6, art.mix(liquid.color, .white, 0.5));
        }
        progress(liquid.name, v.level / v.target(), ui.teal);
    }
    oval(c.x, top, w / 2 + 10, 12, rgb(0xa5d5d0));
    oval(c.x, top, w / 2 - 4, 7, rgb(0xe3f2e4));
}

fn marinate(v: s.Marinate) void {
    onCounter(.init(537, c.y), 213, rgb(0xbb763e));
    v.food.draw(.init(459, c.y + 15), 1, -14, 0);
    v.food.draw(.init(605, c.y - 24), 1, 18, 0);
    const pos = V.init(923, 332);
    dot(pos.x, pos.y + 9, 97, rgb(0x985d3f));
    dot(pos.x, pos.y, 97, ui.teal);
    dot(pos.x, pos.y, 81, ui.paper);
    for (0..12) |i| {
        const a = @as(f32, @floatFromInt(i)) * 0.5236;
        dot(pos.x + @sin(a) * 68, pos.y - @cos(a) * 68, 4, ui.muted);
    }
    const mark = v.minutes / 60 * 6.28318;
    const half = s.Marinate.tolerance * 6;
    rl.drawRing(pos, 72, 81, mark * 57.29578 - 90 - half, mark * 57.29578 - 90 + half, 18, ui.green);
    const angle = v.time / 60 * 6.28318;
    line(pos.x, pos.y, pos.x + @sin(angle) * 58, pos.y - @cos(angle) * 58, 7, ui.pink);
    dot(pos.x, pos.y, 10, ui.ink);
    var buf: [48]u8 = undefined;
    progress(ui.format(&buf, "{d} / {d} min", .{ @as(u32, @intFromFloat(@round(v.time))), @as(u32, @intFromFloat(v.minutes)) }), v.time / v.minutes, ui.teal);
}

fn stir(v: s.Stir, active: bool) void {
    const color = art.mix(v.from, v.to, v.progress());
    switch (v.look) {
        .pot => onCooktop(.pot, 225, color, 0.4),
        .pan => onCooktop(.pan, 235, color, 0.6),
        .bowl => onCounter(c, 225, color),
    }
    rl.drawEllipseLinesEx(c, 188, 188 * s.Stir.squash, 3, ui.white.fade(0.7));
    for (0..8) |i| {
        const angle = @as(f32, @floatFromInt(i)) * 0.7854;
        dot(c.x + @cos(angle) * 188, c.y + @sin(angle) * 188 * s.Stir.squash, 5, ui.white);
    }
    const at = c.add(.init(@cos(v.angle) * 157, @sin(v.angle) * 157 * s.Stir.squash));
    if (active) hold(kit.needed(.{ .stir = v }), at, 38, .white);
    ui.middle("STIRRING SPEED", c.x, 546, 22, ui.ink);
    ui.meter(.init(445, 580, 390, 14), @min(1, v.pace / 2.2), (s.Stir.fast + s.Stir.slow) / 4.4, (s.Stir.fast - s.Stir.slow) / 4.4);
    ui.text("MIXED", 943, 368, 22, ui.ink);
    ui.bar(.init(943, 404, 166, 14), v.progress(), ui.teal);
}

fn bubbles(p: V, width: f32, n: usize, color: C) void {
    const t: f32 = @floatCast(rl.getTime());
    for (0..n) |i| {
        const f: f32 = @floatFromInt(i);
        const a = f * 2.4;
        const phase = @mod(t * (0.64 + @mod(f, 5) * 0.17) + f * 0.51, 1);
        const r = width * @sqrt(f / @as(f32, @floatFromInt(n))) * 0.85;
        const at = p.add(.init(@cos(a) * r, @sin(a) * r * 0.6));
        const size = 3 + phase * 9;
        rl.drawRing(at, size - 2, size, 0, 360, 16, color.fade(1 - phase));
    }
}

fn heat(v: s.Heat) void {
    const surface = switch (v.look) {
        .broth => rgb(0xce7849),
        .noodles => rgb(0xe3c996),
        .curry => rgb(0xb66a37),
    };
    onCooktop(.pot, 225, surface, v.flame);
    bubbles(c, 224, @intFromFloat(v.heat * 32), rgb(0xffe3b4));
    if (v.heat > 0.25) fx.steam(.init(c.x, c.y - 44), 170, v.heat * 18);
    ui.middle("TEMPERATURE", c.x, 546, 22, ui.ink);
    ui.meter(.init(445, 580, 390, 14), v.heat, v.zone, s.Heat.half_zone);
    ui.text(if (v.look == .noodles) "BOILED" else "SIMMERED", 944, 367, 22, ui.ink);
    ui.bar(.init(944, 402, 165, 14), v.held / v.seconds, ui.teal);
}

fn fry(v: s.Fry, input: s.Input, active: bool) void {
    const surface = switch (v.look) {
        .oil => rgb(0xe9ac4c),
        .pan => rgb(0x4a575b),
        .grill => rgb(0x3c494c),
    };
    onCooktop(kit.needed(.{ .fry = v }), 240, surface, 0.6);
    if (v.look == .oil and v.out < v.count) bubbles(c, 226, 28, rgb(0xffefb0));
    for (v.pieces[0..v.count], 0..) |p, i| {
        const pos = v.position(i);
        const scale: f32 = if (v.count > 2) 0.84 else 1.06;
        if (p.out) {
            if (p.flip > 0) v.food.draw(pos.add(.init(0, -(1 - p.flip) * 130)), scale * p.flip, 12, p.cook);
            continue;
        }
        const tone = if (p.side == 0) p.cook else p.first_side;
        const lift = @sin(p.flip * 3.14159);
        v.food.draw(pos.add(.init(0, -lift * 35)), scale * (1 - lift * 0.37), lift * 30, tone);
        const color = if (p.cook < s.Fry.ready) ui.orange else if (p.cook < s.Fry.burning) rgb(0x84e68e) else rgb(0xff8065);
        const size: f32 = if (v.count > 2) 56 else 55;
        rl.drawRing(pos, size, size + 4, -90, 270, 38, ui.white.fade(0.28));
        rl.drawRing(pos, size, size + 6, -90, -90 + @min(p.cook, s.Fry.burnt) / s.Fry.burnt * 360, 38, color);
        if (v.sides > 1) dot(pos.x + 48, pos.y - 41, 8, if (p.side == 0) ui.paper else ui.teal);
    }
    if (active) hold(if (v.look == .pan) .spatula else .tongs, input.pos, 35, .white);
    var buf: [32]u8 = undefined;
    progress(ui.format(&buf, "{d} / {d} ready", .{ v.out, v.count }), @as(f32, @floatFromInt(v.out)) / @as(f32, @floatFromInt(v.count)), ui.teal);
}

fn coat(v: s.Coat) void {
    for (v.trays, 0..) |tray, i| {
        const p = v.trayPosition(i);
        const r = s.Coat.tray_size;
        box(p.x - r.x / 2, p.y - r.y / 2 + 10, r.x, r.y, 0.23, rgb(0xb97f65));
        box(p.x - r.x / 2, p.y - r.y / 2, r.x, r.y, 0.23, if (i == v.next) ui.teal else rgb(0xe4c0a1));
        box(p.x - r.x / 2 + 10, p.y - r.y / 2 + 10, r.x - 20, r.y - 20, 0.22, tray.color);
        if (tray.crumbs) for (0..37) |j| {
            const x = @mod(@as(f32, @floatFromInt(j)) * 0.7549, 1) * 226;
            const y = @mod(@as(f32, @floatFromInt(j)) * 0.5698, 1) * 155;
            oval(p.x - 112 + x, p.y - 77 + y, 5, 3, rgb(0xffdb93));
        };
        var buf: [64]u8 = undefined;
        ui.middle(ui.format(&buf, "{d}. {s}", .{ i + 1, tray.name }), p.x, p.y + r.y / 2 + 15, 27, if (i == v.next) ui.teal else ui.ink);
        if (i < v.next) dot(p.x + 106, p.y - 66, 10, ui.teal);
    }
    oval(s.Coat.rest.x, s.Coat.rest.y + 7, 115, 52, rgb(0xdab08b));
    oval(s.Coat.rest.x, s.Coat.rest.y, 115, 52, ui.paper);
    v.food.draw(v.pos, 1, -7, 0.25);
    if (v.held) hold(.tongs, v.pos, 35, .white);
    ui.text("COATING", 897, 509, 22, ui.ink);
    ui.bar(.init(897, 543, 223, 13), v.cover, ui.teal);
}

fn brush(v: s.Brush, input: s.Input, active: bool) void {
    board(662, 292);
    const w = s.Brush.size.x;
    const h = s.Brush.size.y;
    box(c.x - w / 2, c.y - h / 2 + 9, w, h, 0.2, rgb(0xa9573d));
    box(c.x - w / 2, c.y - h / 2, w, h, 0.2, if (v.food == .eel) rgb(0xc9764c) else rgb(0xf19a77));
    for (v.wet, 0..) |wet, i| {
        const p = s.Brush.cell(i);
        if (wet) {
            box(p.x - 21, p.y - 22, 42, 44, 0.48, v.glaze);
            line(p.x - 12, p.y - 9, p.x + 10, p.y - 9, 3, art.mix(v.glaze, .white, 0.4));
        } else dot(p.x, p.y, 4, rgb(0xffd1a3));
    }
    if (active and input.down) {
        hold(.brush, input.pos, 38, v.glaze);
    }
    progress("GLAZE LEFT", v.sauce, v.glaze);
}

fn crack(v: s.Crack) void {
    onCounter(.init(c.x, 385), 185, rgb(0xffcd62));
    for (0..v.done) |i| {
        const x = c.x + (@as(f32, @floatFromInt(i)) - 1) * 72;
        oval(x, 392, 39, 23, rgb(0xffe6a0));
        dot(x, 384, 18, rgb(0xffaa33));
        if (v.results[i] < 0.9) dot(x + 21, 398, 5, ui.paper);
    }
    if (v.open > 0) {
        const shift = (0.9 - v.open) * 88;
        oval(c.x - shift, 275, 37, 51, rgb(0xfff1d3));
        oval(c.x + shift, 275, 37, 51, rgb(0xffe0b5));
        dot(c.x, 296 + shift * 1.4, 20, rgb(0xffad35));
    } else if (v.done < v.eggs) {
        oval(c.x, 278, 53, 69, rgb(0xe2b58e));
        oval(c.x - 5, 266, 48, 64, rgb(0xffeccd));
        oval(c.x - 21, 243, 11, 22, rgb(0xfffff1));
    }
    var buf: [32]u8 = undefined;
    ui.middle(ui.format(&buf, "{d} / {d} eggs", .{ v.done, v.eggs }), c.x, 546, 23, ui.ink);
    ui.meter(.init(445, 580, 390, 14), v.needle(), 0.5, s.Crack.half_zone);
}

fn skim(v: s.Skim) void {
    onCooktop(.pot, 228, rgb(0xbe8047), 0.3);
    for (v.foam, 0..) |foam, i| {
        if (!foam) continue;
        const p = v.foamPosition(i);
        oval(p.x, p.y, 19, 13, rgb(0xffe4ae));
        dot(p.x + 7, p.y - 6, 8, rgb(0xfff4cf));
    }
    const b = s.Skim.bin;
    oval(b.x, b.y + 21, 87, 48, rgb(0xa46a57));
    oval(b.x, b.y, 87, 48, ui.paper);
    oval(b.x, b.y, 75, 36, rgb(0xe7c5a6));
    ui.middle("DISCARD", b.x, b.y + 80, 22, ui.ink);
    hold(.ladle, v.pos, 38, .white);
    for (0..v.ladle) |i| dot(v.pos.x - 18 + @as(f32, @floatFromInt(i)) * 9, v.pos.y, 8, rgb(0xffe4ae));
    var buf: [72]u8 = undefined;
    progress(ui.format(&buf, "{d} foam left  ·  Ladle {d}/{d}", .{ v.left, v.ladle, s.Skim.capacity }), v.time / s.Skim.seconds, ui.teal);
}

fn blend(v: s.Blend) void {
    const t: f32 = @floatCast(rl.getTime());
    const at = c.add(.init(if (v.running) @sin(t * 56) * 4 else 0, 0));
    art.push(at, 1, 0);
    kit.blender(art.mix(v.from, v.to, v.smooth), if (v.jammed) ui.pink else if (v.running) ui.green else ui.cream);
    art.pop();
    if (v.running) bubbles(at.subtract(.init(0, 6)), 95, 14, ui.white);
    ui.text(if (v.jammed) "COOLING DOWN" else "MOTOR HEAT", 901, 335, 23, if (v.jammed) rgb(0xa43532) else ui.ink);
    ui.bar(.init(901, 372, 200, 15), v.motor, if (v.motor >= 0.78) ui.pink else ui.orange);
    progress("SMOOTHNESS", v.smooth, ui.teal);
}

fn bake(v: s.Bake) void {
    art.push(.init(520, 340), 1.05, 0);
    const shown = 0.5 + 0.5 * v.cook;
    const on = v.on and v.score == null;
    switch (v.look) {
        .oven => kit.oven(v.food, shown, on),
        .air_fryer => kit.airFryer(v.food, shown, on),
        .toaster => kit.toaster(v.food, shown, on),
    }
    art.pop();

    const knob = s.Bake.knob;
    const step = s.Bake.notch(v.look);
    dot(knob.x, knob.y + 9, 88, rgb(0x985d3f));
    dot(knob.x, knob.y, 88, ui.teal);
    dot(knob.x, knob.y, 60, ui.paper);
    const mark = s.Bake.angle(v.setting);
    rl.drawRing(knob, 62, 86, mark - 7, mark + 7, 12, ui.green);
    var stop: f32 = s.Bake.lowest;
    while (stop <= s.Bake.highest) : (stop += @max(step, 20)) {
        const a = std.math.degreesToRadians(s.Bake.angle(stop));
        dot(knob.x + @cos(a) * 74, knob.y + @sin(a) * 74, 4, ui.cream);
    }
    const a = std.math.degreesToRadians(s.Bake.angle(v.dial));
    line(knob.x, knob.y, knob.x + @cos(a) * 50, knob.y + @sin(a) * 50, 13, ui.pink);
    dot(knob.x, knob.y, 14, ui.ink);
    var goal_buf: [32]u8 = undefined;
    var dial_buf: [32]u8 = undefined;
    ui.middle(setting(&goal_buf, "SET TO", v.look, v.setting), knob.x, 196, 27, ui.ink);
    ui.middle(setting(&dial_buf, "NOW", v.look, v.dial), knob.x, 436, 27, if (v.dial == v.setting) ui.teal else ui.muted);
    if (!v.on) return;
    ui.middle("BROWNING", c.x, 546, 22, ui.ink);
    ui.meter(.init(445, 580, 390, 14), @min(1, v.cook / s.Fry.burnt), (s.Fry.ready + s.Fry.burning) / (2.0 * s.Fry.burnt), (s.Fry.burning - s.Fry.ready) / (2.0 * s.Fry.burnt));
}

fn setting(buf: []u8, label: []const u8, look: s.Bake.Look, value: f32) [:0]const u8 {
    const step = s.Bake.notch(look);
    if (look == .toaster) return ui.format(buf, "{s} LEVEL {d}", .{ label, @as(u32, @intFromFloat((value - s.Bake.lowest) / step)) + 1 });
    return ui.format(buf, "{s} {d}°C", .{ label, @as(u32, @intFromFloat(value)) });
}

fn juice(v: s.Juice) void {
    const shake: f32 = if (v.speed > s.Juice.fast) @sin(@as(f32, @floatCast(rl.getTime())) * 60) * 4 else 0;
    art.push(c.add(.init(shake, 0)), 1, 0);
    kit.slowJuicer(v);
    art.pop();
    var buf: [32]u8 = undefined;
    ui.text(ui.format(&buf, "{d} / {d} pressed", .{ v.done, v.count }), 901, 335, 25, ui.ink);
    ui.bar(.init(901, 372, 200, 14), (@as(f32, @floatFromInt(v.done)) + v.depth) / @as(f32, @floatFromInt(v.count)), ui.teal);
    ui.middle(if (v.speed > s.Juice.fast) "TOO FAST!" else "PRESSING SPEED", c.x, 546, 22, if (v.speed > s.Juice.fast) rgb(0xa43532) else ui.ink);
    ui.meter(.init(445, 580, 390, 14), @min(1, v.speed / 2), s.Juice.fast / 4.0, s.Juice.fast / 4.0);
}

pub fn plating(v: s.Plate, interactive: bool) void {
    switch (v.vessel) {
        .plate, .bowl => {
            const tone = if (v.vessel == .plate) ui.paper else rgb(0xf1caab);
            oval(c.x, c.y + 13, 247, 142, rgb(0xc0886e));
            oval(c.x, c.y, 247, 142, tone);
            oval(c.x, c.y, 209, 116, art.mix(tone, rgb(0xc99d84), 0.3));
            oval(c.x, c.y - 3, 199, 108, tone);
        },
        .slate, .box => {
            const tone = if (v.vessel == .slate) rgb(0x4e626c) else rgb(0x81443c);
            box(c.x - 236, c.y - 129 + 12, 472, 258, 0.18, art.mix(tone, ui.ink, 0.55));
            box(c.x - 236, c.y - 129, 472, 258, 0.18, tone);
            box(c.x - 218, c.y - 111, 436, 222, 0.14, art.mix(tone, .white, 0.12));
        },
        .glass => {
            oval(c.x, c.y + 90, 192, 58, rgb(0xd9a980));
            oval(c.x, c.y + 83, 192, 58, rgb(0xefc49c));
            oval(c.x, c.y + 81, 164, 46, rgb(0xffd7ae));
        },
    }
    for (v.items[0..v.i], v.placed[0..v.i]) |item, p| item.food.draw(c.add(p), item.scale, item.turn, 1);
    if (!interactive or v.i == v.items.len) return;
    const item = v.items[v.i];
    const target = c.add(.init(item.x, item.y));
    for (0..16) |i| {
        const angle = @as(f32, @floatFromInt(i)) * 0.3927;
        dot(target.x + @cos(angle) * 62, target.y + @sin(angle) * 44, 4, ui.orange);
    }
    dot(target.x, target.y, 7, ui.orange);
    const tray = s.Plate.tray;
    oval(tray.x, tray.y + 9, 109, 71, rgb(0xbd805f));
    oval(tray.x, tray.y, 109, 71, ui.paper);
    ui.middle("INGREDIENT", tray.x, tray.y + 79, 21, ui.muted);
    item.food.draw(v.pos, @min(1.1, item.scale), item.turn, 1);
    var buf: [48]u8 = undefined;
    progress(ui.format(&buf, "{d} / {d} plated", .{ v.i, v.items.len }), @as(f32, @floatFromInt(v.i)) / @as(f32, @floatFromInt(v.items.len)), ui.teal);
}
