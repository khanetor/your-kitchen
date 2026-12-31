//! Cooking workbench and live feedback for each mini-game.
const std = @import("std");
const rl = @import("raylib");
const s = @import("steps.zig");
const art = @import("art.zig");
const ui = @import("ui.zig");
const kit = @import("equipment.zig");
const fx = @import("fx.zig");
const V = art.V;
const C = art.C;
const rgb = art.rgb;
const box = art.box;
const oval = art.oval;
const dot = art.dot;
const line = art.line;
const path = art.path;
const c = s.center;
const edge = 3.5;

pub fn hint(step: s.Step) [:0]const u8 {
    return switch (step) {
        .chop => "Press above the food and swipe down each dashed line.",
        .pour => "Hold to pour. Let go just before the liquid reaches the line.",
        .marinate => "Hold to speed up the clock. Release near the marked time.",
        .stir => "Hold and draw circles around the rim. Keep the pace in green.",
        .heat => "Hold to heat; release to cool. Keep the needle in green.",
        .fry => |f| if (f.sides == 1) "Tap each piece when its timer turns green." else "Tap when green to flip, then tap when green again to take it out.",
        .coat => "Drag and rub the food in each tray in numbered order.",
        .brush => "Hold and sweep over the whole piece before the brush runs dry.",
        .crack => "Tap when the needle crosses the green zone.",
        .skim => "Hold and sweep up foam. Drag to the discard bowl when full.",
        .blend => "Hold to blend; release to cool before the motor hits the red.",
        .bake => |v| if (v.on) "Tap to take it out when the needle is in the green." else "Turn the dial to the green mark, then let go.",
        .juice => "Hold the handle and press down slowly. Rushing costs points.",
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
        .plate => |v| plating(v),
    }
}

fn now() f32 {
    return @floatCast(rl.getTime());
}

fn progress(label: [:0]const u8, value: f32, color: C) void {
    ui.title(label, c.x, 546, 28, ui.white);
    ui.bar(.init(445, 581, 390, 15), value, color);
}

fn gauge(label: [:0]const u8, value: f32, zone: f32, half: f32) void {
    ui.title(label, c.x, 546, 28, ui.white);
    ui.meter(.init(445, 581, 390, 15), @min(value, 1), zone, half);
}

/// A second, smaller readout to the right of the station.
fn aside(label: [:0]const u8, value: f32, color: C) void {
    ui.bold(label, 946, 344, 25, ui.white);
    ui.bar(.init(946, 382, 190, 16), value, color);
}

fn hold(tool: kit.Tool, at: V, turn: f32, tip: C) void {
    art.push(at, 0.85, turn);
    defer art.pop();
    art.outlined(edge, kit.utensil, .{ tool, tip });
}

fn place(at: V, scale: f32, comptime paint: anytype, args: anytype) void {
    art.push(at, scale, 0);
    defer art.pop();
    art.outlined(edge, paint, args);
}

fn shade(x: f32, y: f32, w: f32, h: f32) void {
    oval(x, y, w, h, rgb(0x2a0f06).fade(0.28));
}

/// A pot or pan on the lit cooktop.
fn onCooktop(kind: kit.Tool, w: f32, surface: C, flame: f32) void {
    place(c, 1, kit.cooktop, .{});
    const base: f32 = if (kind == .pan or kind == .grill_pan) 22 else 42;
    const t = now();
    for (0..17) |i| {
        const f: f32 = @floatFromInt(i);
        const angle = 0.25 + f * 0.165;
        const size = flame * (0.75 + 0.25 * @sin(t * 14 + f * 2.3));
        if (size < 0.05) continue;
        const x = c.x + @cos(angle) * (w + 9);
        const y = c.y + base + 9 + @sin(angle) * w * s.Stir.squash;
        for ([_]f32{ 1, 0.66, 0.36 }, [_]C{ rgb(0xff6a12), rgb(0xffb01f), rgb(0xfff1a6) }) |k, color| {
            art.blob(&.{ .init(x - 12 * k, y), .init(x - 7 * k, y - 16 * size * k), .init(x, y - (12 + 30 * size) * k), .init(x + 7 * k, y - 16 * size * k), .init(x + 12 * k, y), .init(x, y + 8 * k) }, color);
        }
    }
    art.outlined(edge, kit.cookware, .{ kind, c, w, surface });
}

fn onCounter(p: V, w: f32, surface: C) void {
    shade(p.x, p.y + w * s.Stir.squash + 36, w + 16, 24);
    art.outlined(edge, kit.cookware, .{ kit.Tool.bowl, p, w, surface });
}

fn board(w: f32, h: f32) void {
    const x = c.x - w / 2;
    const y = c.y - h / 2;
    shade(c.x, y + h + 16, w * 0.52, 26);
    art.outlined(edge, box, .{ x, y, w, h + 16, 0.2, rgb(0x8a4a1f) });
    box(x, y, w, h, 0.2, board_wood);
    box(x + 14, y + 14, w - 28, h - 28, 0.16, rgb(0xb87434));
    box(x + 19, y + 19, w - 38, h - 38, 0.15, board_wood);
    for (0..5) |i| {
        const at = y + 42 + @as(f32, @floatFromInt(i)) * (h - 84) / 4;
        path(&.{ .init(x + 40, at), .init(c.x - 60, at - 5), .init(c.x + 90, at + 5), .init(x + w - 40, at) }, 3, rgb(0xcf8c45));
    }
}

const board_wood = rgb(0xe5a558);

fn chop(v: s.Chop, input: s.Input, active: bool) void {
    board(720, 312);
    place(c, 1, @TypeOf(v.food).paint, .{ v.food, v.done });
    for (0..v.cuts) |i| {
        const cut: u8 = @intCast(i);
        if (cut < v.done) {
            const span = v.food.halfHeight() / (s.Chop.size.y + 70);
            const a = v.guide(cut, 0.5 - span);
            const b = v.guide(cut, 0.5 + span);
            line(a.x + 4, a.y, b.x + 4, b.y, 4, art.mix(v.food.juice(), .white, 0.5));
            line(a.x, a.y, b.x, b.y, 6, art.ink);
        } else if (cut == v.done) {
            for (0..11) |j| {
                const t = @as(f32, @floatFromInt(j)) * 0.095;
                const a = v.guide(cut, t);
                const b = v.guide(cut, t + 0.05);
                art.outlined(3, line, .{ a.x, a.y, b.x, b.y, 6, if (t <= v.travel) ui.green else ui.white });
            }
            const top = v.guide(cut, 0);
            art.outlined(3, dot, .{ top.x, top.y, 11 + 2 * @sin(now() * 6), ui.green });
        }
    }
    if (active and input.down) hold(.knife, input.pos, 28, .white);
    var buf: [48]u8 = undefined;
    progress(ui.format(&buf, "{d} / {d} slices", .{ v.done, v.cuts }), @as(f32, @floatFromInt(v.done)) / @as(f32, @floatFromInt(v.cuts)), ui.green);
}

/// The mouth is at the origin and the bottle leans away from it.
fn bottle(color: C) void {
    box(-10, -46, 20, 44, 0.3, rgb(0xdff6fb));
    box(-27, -142, 54, 104, 0.45, rgb(0xdff6fb));
    box(-21, -130, 42, 86, 0.4, color);
    box(-27, -112, 54, 44, 0.1, ui.paper);
    box(-15, -98, 30, 16, 0.4, color);
}

fn pour(v: s.Pour) void {
    const x = c.x - 106;
    const top = c.y - 136;
    const w = 212;
    const h = 282;
    shade(c.x + 20, c.y + 158, 170, 20);
    place(c, 1, kit.jug, .{});
    var base: f32 = 0;
    for (v.tops[0..v.liquids.len], v.liquids) |level, liquid| {
        if (level <= base) break;
        box(x, top + h * (1 - level), w, h * (level - base), 0, liquid.color);
        flat(x, top + h * (1 - level), w, 5, art.mix(liquid.color, .white, 0.45));
        base = level;
    }
    art.gloss(x + 14, top + 18, 16, h - 40, 0.45);
    if (v.i == v.liquids.len) return;

    const y = top + h * (1 - v.target());
    const liquid = v.liquids[v.i];
    if (v.flow > 0) {
        line(c.x, top - 30, c.x, top + h * (1 - v.level) - 4, 8 + v.flow * 56, liquid.color);
        oval(c.x, top + h * (1 - v.level), 26, 6, art.mix(liquid.color, .white, 0.5));
    }
    art.push(.init(c.x, top - 32), 1, if (v.flow > 0) 74 else 58);
    art.outlined(edge, bottle, .{liquid.color});
    art.pop();
    art.outlined(3, line, .{ x - 16, y, x + w + 16, y, 6, ui.green });
    ui.bold("Fill to here", x - 168, y - 17, 27, ui.white);
    progress(liquid.name, v.level / v.target(), ui.green);
}

const flat = art.flat;

fn clock(v: s.Marinate) void {
    dot(0, 9, 100, rgb(0x7a3f12));
    dot(0, 0, 100, ui.gold);
    dot(0, 0, 84, ui.paper);
    const mark = v.minutes * 6 - 90;
    const half = s.Marinate.tolerance * 6;
    art.ring(.init(0, 0), 60, 84, mark - half, mark + half, ui.green);
    for (0..12) |i| {
        const a = @as(f32, @floatFromInt(i)) * std.math.pi / 6.0;
        line(@sin(a) * 68, -@cos(a) * 68, @sin(a) * 76, -@cos(a) * 76, 5, ui.ink);
    }
    const a = std.math.degreesToRadians(v.time * 6);
    line(0, 0, @sin(a) * 60, -@cos(a) * 60, 9, ui.red);
    dot(0, 0, 12, ui.ink);
}

fn marinate(v: s.Marinate) void {
    const at = V.init(520, c.y);
    onCounter(at, 213, rgb(0xa45a22));
    for ([_][3]f32{ .{ -84, 22, -14 }, .{ 66, -34, 18 }, .{ 58, 52, -8 } }) |piece| v.food.draw(at.add(.init(piece[0], piece[1])), 1.05, piece[2], 0);
    place(.init(925, 332), 1, clock, .{v});
    var buf: [48]u8 = undefined;
    progress(ui.format(&buf, "{d} / {d} min", .{ @as(u32, @intFromFloat(@round(v.time))), @as(u32, @intFromFloat(v.minutes)) }), v.time / v.minutes, ui.green);
}

fn stir(v: s.Stir, active: bool) void {
    const color = art.mix(v.from, v.to, v.progress());
    switch (v.look) {
        .pot => onCooktop(.pot, 225, color, 0.5),
        .pan => onCooktop(.pan, 235, color, 0.7),
        .bowl => onCounter(c, 225, color),
    }
    for ([_]f32{ 150, 104, 58 }, 0..) |r, i| {
        const from = v.angle + @as(f32, @floatFromInt(i)) * 2.1;
        var swirl: [6]V = undefined;
        for (&swirl, 0..) |*p, j| {
            const a = from + @as(f32, @floatFromInt(j)) * 0.4;
            p.* = c.add(.init(@cos(a) * r, @sin(a) * r * s.Stir.squash));
        }
        path(&swirl, 7, art.mix(color, .white, 0.35));
    }
    if (v.food) |food| {
        food.draw(c, 1.75, 10 * @sin(v.angle), 1);
        // Bits of sauce spread through it as it is mixed.
        for (0..@intFromFloat(v.progress() * 26)) |i| {
            const f: f32 = @floatFromInt(i);
            const r = @sqrt((f + 1) / 27) * 128;
            dot(c.x + @cos(f * 2.4 + v.angle * 0.2) * r, c.y + @sin(f * 2.4 + v.angle * 0.2) * r * 0.5, 7, if (i % 4 == 0) rgb(0x5fb52a) else v.to);
        }
    }
    for (0..16) |i| {
        const a = @as(f32, @floatFromInt(i)) * std.math.tau / 16.0;
        art.outlined(2.5, dot, .{ c.x + @cos(a) * 188, c.y + @sin(a) * 188 * s.Stir.squash, 4.5, ui.white });
    }
    const at = c.add(.init(@cos(v.angle) * 157, @sin(v.angle) * 157 * s.Stir.squash));
    if (active) hold(kit.needed(.{ .stir = v }), at, 38, .white);
    gauge("STIRRING SPEED", v.pace / 2.2, (s.Stir.fast + s.Stir.slow) / 4.4, (s.Stir.fast - s.Stir.slow) / 4.4);
    aside("MIXED", v.progress(), ui.green);
}

fn bubbles(p: V, width: f32, n: usize, color: C) void {
    const t = now();
    for (0..n) |i| {
        const f: f32 = @floatFromInt(i);
        const phase = @mod(t * (0.64 + @mod(f, 5) * 0.17) + f * 0.51, 1);
        const r = width * @sqrt(f / @as(f32, @floatFromInt(n))) * 0.85;
        const at = p.add(.init(@cos(f * 2.4) * r, @sin(f * 2.4) * r * 0.6));
        const size = 4 + phase * 11;
        dot(at.x, at.y, size, color.fade(0.45 * (1 - phase)));
        art.ring(at, size - 2.5, size, 0, 360, art.mix(color, .white, 0.5).fade(1 - phase));
    }
}

fn heat(v: s.Heat) void {
    onCooktop(.pot, 225, switch (v.look) {
        .broth => rgb(0xd9782a),
        .noodles => rgb(0xb9dbe6),
        .curry => rgb(0xb0591a),
    }, v.flame);
    if (v.food) |food| food.draw(c.add(.init(0, 3 * @sin(now() * 3) * v.heat)), 1.8, 4 * @sin(now() * 2) * v.heat, 1);
    bubbles(c, 214, @intFromFloat(v.heat * 34), if (v.look == .noodles) .white else rgb(0xffcf8a));
    if (v.heat > 0.25) fx.steam(.init(c.x, c.y - 44), 170, v.heat * 18);
    gauge("TEMPERATURE", v.heat, v.zone, s.Heat.half_zone);
    aside(if (v.look == .noodles) "BOILED" else "SIMMERED", v.held / v.seconds, ui.green);
}

fn fry(v: s.Fry, input: s.Input, active: bool) void {
    onCooktop(kit.needed(.{ .fry = v }), 240, if (v.look == .oil) rgb(0xf2a81d) else rgb(0x3d4859), 0.8);
    if (v.look == .oil and v.out < v.count) bubbles(c, 226, 30, rgb(0xffe9a0));
    for (v.pieces[0..v.count], 0..) |p, i| {
        const pos = v.position(i);
        const scale: f32 = if (v.count > 2) 0.84 else if (v.count == 1) 1.7 else 1.06;
        if (p.out) {
            if (p.flip > 0) v.food.draw(pos.add(.init(0, -(1 - p.flip) * 130)), scale * p.flip, 12, p.cook);
            continue;
        }
        const lift = @sin(p.flip * std.math.pi);
        v.food.draw(pos.add(.init(0, -lift * 35)), scale * (1 - lift * 0.37), lift * 30, if (p.side == 0) p.cook else p.first_side);

        const ready = p.cook >= s.Fry.ready and p.cook < s.Fry.burning;
        const timer = pos.add(.init(if (v.count > 2) 50 else if (v.count == 1) 160 else 108, -36));
        art.outlined(3, dot, .{ timer.x, timer.y, 19, rgb(0x5a3320) });
        rl.drawCircleSector(timer, 18, -90, -90 + @min(p.cook, s.Fry.burnt) / s.Fry.burnt * 360, 32, if (ready) ui.green else if (p.cook < s.Fry.ready) ui.orange else ui.red);
        if (ready) ui.title(if (p.side + 1 == v.sides) "TAKE OUT!" else "FLIP!", pos.x, pos.y - 26 + 4 * @sin(now() * 12), 29, rgb(0xc8ff6a));
    }
    if (active) hold(if (v.look == .pan) .spatula else .tongs, input.pos, 35, .white);
    var buf: [32]u8 = undefined;
    progress(ui.format(&buf, "{d} / {d} ready", .{ v.out, v.count }), @as(f32, @floatFromInt(v.out)) / @as(f32, @floatFromInt(v.count)), ui.green);
}

fn coat(v: s.Coat) void {
    for (v.trays, 0..) |tray, i| {
        const p = v.trayPosition(i);
        const r = s.Coat.tray_size;
        const x = p.x - r.x / 2;
        const y = p.y - r.y / 2;
        shade(p.x, y + r.y + 12, r.x * 0.52, 18);
        art.outlined(edge, box, .{ x, y, r.x, r.y + 14, 0.24, rgb(0x6f7d95) });
        box(x, y, r.x, r.y, 0.24, if (i == v.next) ui.green else rgb(0xc4cfdf));
        box(x + 12, y + 12, r.x - 24, r.y - 24, 0.22, art.mix(tray.color, rgb(0x3a1808), 0.35));
        box(x + 14, y + 18, r.x - 28, r.y - 32, 0.22, tray.color);
        for (0..26) |j| {
            const px = x + 30 + @mod(@as(f32, @floatFromInt(j)) * 0.7549, 1) * (r.x - 60);
            const py = y + 32 + @mod(@as(f32, @floatFromInt(j)) * 0.5698, 1) * (r.y - 62);
            if (tray.crumbs) line(px - 5, py, px + 5, py - 3, 6, rgb(0xffdf9a)) else oval(px, py, 9, 4, art.mix(tray.color, .white, 0.5));
        }
        var buf: [64]u8 = undefined;
        ui.tag(ui.format(&buf, "{d}. {s}", .{ i + 1, tray.name }), p.x, y + r.y + 22, 26, if (i == v.next) rgb(0x3f8f12) else if (i < v.next) rgb(0x7b6a5c) else ui.wood);
    }
    shade(s.Coat.rest.x, s.Coat.rest.y + 14, 128, 52);
    art.outlined(edge, oval, .{ s.Coat.rest.x, s.Coat.rest.y, 118, 50, rgb(0xb06a35) });
    v.food.draw(v.pos, 1, -7, 0.25);
    if (v.held) hold(.tongs, v.pos, 35, .white);
    ui.tag(v.food.name(), v.pos.x, v.pos.y + @as(f32, if (v.pos.y > 440) -106 else 56), 30, ui.teal);
    ui.bold("COATED", 897, 494, 25, ui.white);
    ui.bar(.init(897, 532, 223, 16), v.cover, ui.green);
}

fn brush(v: s.Brush, input: s.Input, active: bool) void {
    board(720, 312);
    v.food.draw(c, 2.9, 0, 0.15);
    for (v.wet, 0..) |wet, i| {
        // Pulled in a little so the glaze stays on the food.
        const p = s.Brush.cell(i).subtract(c).multiply(.init(0.9, 0.84)).add(c);
        if (wet) line(p.x - 18, p.y, p.x + 18, p.y, 50, v.glaze);
    }
    for (v.wet, 0..) |wet, i| {
        const p = s.Brush.cell(i);
        if (!wet) dot(p.x, p.y, 4, C.white.fade(0.75)) else if (i % 5 == 0) art.gloss(p.x - 20, p.y - 14, 52, 7, 0.5);
    }
    if (active and input.down) hold(.brush, input.pos, 38, v.glaze);
    progress("GLAZE LEFT", v.sauce, v.glaze);
}

fn egg() void {
    oval(0, 0, 52, 68, rgb(0xffe2bd));
    oval(-4, -6, 42, 56, rgb(0xfff2dc));
    art.gloss(-28, -44, 22, 30, 0.8);
}

fn shell() void {
    art.solid(&.{ .init(-44, 6), .init(-30, -12), .init(-16, 4), .init(0, -14), .init(16, 4), .init(30, -12), .init(44, 6), .init(38, 38), .init(18, 58), .init(-18, 58), .init(-38, 38) }, rgb(0xffe9cb));
}

fn crack(v: s.Crack) void {
    onCounter(.init(c.x, 372), 190, rgb(0xfff0b8));
    for (0..v.done) |i| {
        const x = c.x + (@as(f32, @floatFromInt(i)) - 1) * 84;
        oval(x, 390, 46, 26, rgb(0xfffbe8));
        dot(x, 382, 22, rgb(0xffa800));
        art.gloss(x - 13, 368, 15, 8, 0.8);
        if (v.results[i] < 0.9) for ([_]f32{ -26, 24 }) |chip| art.outlined(2, box, .{ x + chip, 392, 12, 9, 0.3, rgb(0xffe9cb) });
    }
    if (v.open > 0) {
        const shift = (0.9 - v.open) * 90;
        for ([_]f32{ -1, 1 }) |side| {
            art.push(.init(c.x + side * (20 + shift), 262), 0.9, side * (90 + shift * 0.4));
            defer art.pop();
            art.outlined(edge, shell, .{});
        }
        art.outlined(edge, dot, .{ c.x, 280 + shift * 1.5, 24, rgb(0xffa800) });
    } else if (v.done < v.eggs) place(.init(c.x, 262 + 5 * @sin(now() * 5)), 1, egg, .{});
    var buf: [32]u8 = undefined;
    gauge(ui.format(&buf, "{d} / {d} eggs", .{ v.done, v.eggs }), v.needle(), 0.5, s.Crack.half_zone);
}

fn foamBlob(x: f32, y: f32) void {
    for ([_][3]f32{ .{ -11, 3, 13 }, .{ 11, 4, 12 }, .{ 0, -4, 15 } }) |b| dot(x + b[0], y + b[1], b[2], rgb(0xf1dfb6));
}

fn skim(v: s.Skim) void {
    onCooktop(.pot, 228, rgb(0xc9822b), 0.4);
    bubbles(c, 210, 14, rgb(0xffd48a));
    for (v.foam, 0..) |foam, i| {
        const p = v.foamPosition(i);
        if (foam) art.outlined(2.5, foamBlob, .{ p.x, p.y });
    }
    const b = s.Skim.bin;
    shade(b.x, b.y + 46, 96, 26);
    art.outlined(edge, kit.cookware, .{ kit.Tool.bowl, b, 88, rgb(0xcaa56a) });
    ui.tag("Foam bowl", b.x, b.y + 96, 24, if (v.ladle == s.Skim.capacity) rgb(0x3f8f12) else ui.wood);
    hold(.ladle, v.pos, 38, .white);
    for (0..v.ladle) |i| dot(v.pos.x - 18 + @as(f32, @floatFromInt(i)) * 9, v.pos.y - 2, 9, rgb(0xf1dfb6));
    var buf: [72]u8 = undefined;
    progress(ui.format(&buf, "{d} foam left  ·  Ladle {d}/{d}", .{ v.left, v.ladle, s.Skim.capacity }), v.time / s.Skim.seconds, ui.orange);
}

fn blend(v: s.Blend) void {
    const at = c.add(.init(if (v.running) @sin(now() * 56) * 4 else 0, 0));
    const color = art.mix(v.from, v.to, v.smooth);
    shade(c.x, c.y + 176, 150, 20);
    place(at, 1, kit.blender, .{ color, if (v.jammed) ui.red else if (v.running) ui.green else ui.paper });
    // Lumps of fruit that shrink as the drink gets smooth.
    for (0..9) |i| {
        const f: f32 = @floatFromInt(i);
        const spin = f * 2.4 + v.smooth * 40;
        const size = 24 * (1 - v.smooth);
        if (size > 2) box(at.x + @cos(spin) * 60 - size / 2, at.y + 26 + @sin(spin * 1.3) * 52 - size / 2, size, size, 0.4, art.mix(v.from, rgb(0x3a1808), 0.18));
    }
    if (v.running) bubbles(at.add(.init(0, 20)), 86, 14, ui.white);
    aside(if (v.jammed) "COOLING DOWN" else "MOTOR HEAT", v.motor, if (v.motor >= 0.78) ui.red else ui.orange);
    progress("SMOOTHNESS", v.smooth, ui.green);
}

fn dial(v: s.Bake) void {
    dot(0, 9, 92, rgb(0x7a3f12));
    dot(0, 0, 92, rgb(0x4a566b));
    const mark = s.Bake.angle(v.setting);
    art.ring(.init(0, 0), 60, 90, mark - 8, mark + 8, ui.green);
    var stop: f32 = s.Bake.lowest;
    while (stop <= s.Bake.highest) : (stop += @max(s.Bake.notch(v.look), 20)) {
        const a = std.math.degreesToRadians(s.Bake.angle(stop));
        dot(@cos(a) * 77, @sin(a) * 77, 4.5, ui.white);
    }
    dot(0, 0, 60, rgb(0xdfe6f2));
    const a = std.math.degreesToRadians(s.Bake.angle(v.dial));
    line(@cos(a) * 14, @sin(a) * 14, @cos(a) * 50, @sin(a) * 50, 13, ui.red);
}

fn bake(v: s.Bake) void {
    const shown = 0.5 + 0.5 * v.cook;
    const on = v.on and v.score == null;
    const at = V.init(520, 342);
    shade(at.x, at.y + (if (v.look == .toaster) @as(f32, 122) else 164), 210, 22);
    switch (v.look) {
        .oven => place(at, 1.05, kit.oven, .{ v.food, shown, on }),
        .air_fryer => place(at, 1.05, kit.airFryer, .{ v.food, shown, on }),
        .toaster => place(at, 1.05, kit.toaster, .{ v.food, shown, on }),
    }
    place(s.Bake.knob, 1, dial, .{v});
    var goal_buf: [32]u8 = undefined;
    var dial_buf: [32]u8 = undefined;
    ui.title(setting(&goal_buf, "SET TO", v.look, v.setting), s.Bake.knob.x, 196, 29, ui.white);
    ui.title(setting(&dial_buf, "NOW", v.look, v.dial), s.Bake.knob.x, 442, 29, if (v.dial == v.setting) rgb(0xc8ff6a) else ui.gold);
    if (v.on) gauge("BROWNING", v.cook / s.Fry.burnt, (s.Fry.ready + s.Fry.burning) / (2.0 * s.Fry.burnt), (s.Fry.burning - s.Fry.ready) / (2.0 * s.Fry.burnt));
}

fn setting(buf: []u8, label: []const u8, look: s.Bake.Look, value: f32) [:0]const u8 {
    const step = s.Bake.notch(look);
    if (look == .toaster) return ui.format(buf, "{s} LEVEL {d}", .{ label, @as(u32, @intFromFloat((value - s.Bake.lowest) / step)) + 1 });
    return ui.format(buf, "{s} {d}°C", .{ label, @as(u32, @intFromFloat(value)) });
}

fn juice(v: s.Juice) void {
    const rushed = v.speed > s.Juice.fast;
    shade(c.x, c.y + 176, 200, 20);
    place(c.add(.init(if (rushed) @sin(now() * 60) * 4 else 0, 0)), 1, kit.slowJuicer, .{v});
    var buf: [32]u8 = undefined;
    aside(ui.format(&buf, "{d} / {d} PRESSED", .{ v.done, v.count }), (@as(f32, @floatFromInt(v.done)) + v.depth) / @as(f32, @floatFromInt(v.count)), ui.green);
    gauge(if (rushed) "TOO FAST!" else "PRESSING SPEED", v.speed / 2, s.Juice.fast / 4.0, s.Juice.fast / 4.0);
}

fn vesselShape(vessel: s.Plate.Vessel) void {
    switch (vessel) {
        .plate => {
            oval(0, 15, 247, 142, rgb(0x7f8fb8));
            oval(0, 0, 247, 142, .white);
            oval(0, 0, 234, 131, rgb(0x4d8fe0));
            oval(0, 0, 226, 125, .white);
            oval(0, 1, 190, 101, rgb(0xcfd8ec));
            oval(0, 5, 187, 98, rgb(0xf6f8fd));
        },
        .pho_bowl, .spicy_bowl => {
            const glaze = if (vessel == .pho_bowl) rgb(0x3f7fd6) else rgb(0xd8402b);
            const broth = if (vessel == .pho_bowl) rgb(0xc9832c) else rgb(0xd2481a);
            box(-92, 104, 184, 46, 0.4, rgb(0xb9c4dc));
            art.blob(&.{ .init(-236, 6), .init(-216, 60), .init(-158, 108), .init(-60, 134), .init(60, 134), .init(158, 108), .init(216, 60), .init(236, 6), .init(150, -40), .init(-150, -40) }, rgb(0xf4f7fd));
            for (0..9) |i| {
                const x = @as(f32, @floatFromInt(i)) * 46 - 184;
                const y = 116 - x * x * 0.0019;
                path(&.{ .init(x - 18, y), .init(x, y - 13), .init(x + 18, y) }, 6, glaze);
            }
            oval(0, 0, 240, 132, .white);
            oval(0, 0, 229, 123, glaze);
            oval(0, 2, 221, 116, rgb(0x5f2a10));
            oval(0, 6, 217, 111, broth);
            for (0..16) |i| {
                const f: f32 = @floatFromInt(i);
                const r = 0.72 + 0.2 * @sin(f * 5.1);
                oval(@cos(f * 0.41 * 2) * 205 * r, 6 + @sin(f * 0.41 * 2) * 100 * r, 9, 5, art.mix(broth, rgb(0xffe08a), 0.55));
            }
        },
        .slate => {
            box(-240, -130, 480, 276, 0.14, rgb(0x20283a));
            box(-240, -130, 480, 258, 0.14, rgb(0x55637d));
            for ([_][4]f32{ .{ -190, -84, 40, -92 }, .{ 40, 98, 196, 90 }, .{ -210, 60, -120, 66 } }) |crackle| line(crackle[0], crackle[1], crackle[2], crackle[3], 3, rgb(0x6f7f9c));
            art.gloss(-218, -122, 436, 10, 0.25);
        },
        .box => {
            box(-244, -132, 488, 280, 0.16, rgb(0x140a10));
            box(-244, -132, 488, 262, 0.16, rgb(0x33202c));
            box(-226, -114, 452, 226, 0.12, rgb(0x7d1410));
            box(-220, -102, 440, 210, 0.12, rgb(0xd0311f));
            for ([_]f32{ -235, 235 }) |x| dot(x, 0, 6, ui.gold);
        },
        .glass => {
            oval(0, 98, 196, 58, rgb(0x6e3a1b));
            oval(0, 86, 196, 58, rgb(0xc98242));
            oval(0, 86, 168, 46, rgb(0xb06a35));
            oval(0, 88, 164, 43, rgb(0xd9954f));
        },
    }
}

/// A dish centred on the origin. `placed` is where the player dropped each item, or null for the perfect version.
pub fn dish(vessel: s.Plate.Vessel, items: []const s.Plate.Item, placed: ?[]const V) void {
    art.outlined(edge, vesselShape, .{vessel});
    for (items, 0..) |item, i| {
        const at = if (placed) |spots| spots[i] else V.init(item.x, item.y);
        item.food.draw(at, item.scale, item.turn, 1);
    }
}

pub fn served(v: s.Plate) void {
    shade(c.x, c.y + 118, 280, 60);
    art.push(c, 1, 0);
    defer art.pop();
    dish(v.vessel, v.items, &v.placed);
}

/// Everything that goes on the dish, with the current item highlighted.
fn shoppingList(v: s.Plate) void {
    const r = ui.R.init(24, 172, 318, 66 + @as(f32, @floatFromInt(v.items.len)) * 38);
    ui.panel(r, ui.paper);
    ui.middle("Ingredients", r.x + r.width / 2, r.y + 13, 30, ui.muted);
    for (v.items, 0..) |item, i| {
        const y = r.y + 48 + @as(f32, @floatFromInt(i)) * 38;
        if (i == v.i) box(r.x + 14, y - 2, r.width - 28, 35, 0.4, ui.gold);
        if (i < v.i) {
            path(&.{ .init(r.x + 25, y + 16), .init(r.x + 31, y + 23) }, 6, rgb(0x3f8f12));
            path(&.{ .init(r.x + 31, y + 23), .init(r.x + 43, y + 8) }, 6, rgb(0x3f8f12));
        } else dot(r.x + 34, y + 16, 6, if (i == v.i) ui.red else ui.muted);
        const name = item.food.name();
        ui.text(name, r.x + 54, y + 1, @min(30, 30 * 246 / ui.width(name, 30)), if (i < v.i) ui.muted else ui.ink);
    }
}

fn plating(v: s.Plate) void {
    shade(c.x, c.y + 118, 280, 60);
    art.push(c, 1, 0);
    dish(v.vessel, v.items[0..v.i], &v.placed);
    art.pop();
    if (v.i == v.items.len) return;
    shoppingList(v);

    const item = v.items[v.i];
    const pulse = 0.5 + 0.5 * @sin(now() * 6);
    item.food.ghost(c.add(.init(item.x, item.y)), item.scale, item.turn, art.mix(ui.orange, ui.gold, pulse), art.mix(rgb(0xfff0b8), .white, pulse * 0.6));

    const tray = s.Plate.tray;
    shade(tray.x, tray.y + 24, 136, 78);
    art.outlined(edge, oval, .{ tray.x, tray.y + 10, 128, 80, rgb(0x6e3a1b) });
    oval(tray.x, tray.y, 128, 80, rgb(0xc98242));
    oval(tray.x, tray.y + 2, 110, 66, rgb(0xb06a35));
    item.food.draw(v.pos, @min(1.25, item.scale), item.turn, 1);
    const below: f32 = if (v.vessel == .glass and v.i == 0) 108 else 90;
    const y = if (v.pos.y + below > 545) v.pos.y - below - 44 else v.pos.y + below;
    ui.tag(item.food.name(), std.math.clamp(v.pos.x, 180, 1100), std.math.clamp(y, 134, 545), 35, ui.teal);
    var buf: [48]u8 = undefined;
    progress(ui.format(&buf, "{d} / {d} on the dish", .{ v.i, v.items.len }), @as(f32, @floatFromInt(v.i)) / @as(f32, @floatFromInt(v.items.len)), ui.green);
}
