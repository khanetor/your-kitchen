const std = @import("std");
const rl = @import("raylib");
const s = @import("steps.zig");
const rgb = @import("art.zig").rgb;
const kit = @import("equipment.zig");
const ui = @import("ui.zig");
const recipes = @import("recipes.zig").book;
const expect = std.testing.expect;
const dt = 1.0 / 60.0;

fn drag(at: s.V) s.Input {
    return .{ .pos = at, .down = true };
}

fn tap(at: s.V) s.Input {
    return .{ .pos = at, .down = true, .pressed = true };
}

fn dialAt(setting: f32) s.V {
    const angle = std.math.degreesToRadians(s.Bake.angle(setting));
    return s.Bake.knob.add(.init(@cos(angle) * 70, @sin(angle) * 70));
}

fn move(step: *s.Step, frame: usize) void {
    switch (step.*) {
        .chop => |v| {
            const progress = @as(f32, @floatFromInt(frame % 21)) / 20;
            step.update(drag(v.guide(v.done, progress)), dt);
        },
        .pour => |v| step.update(.{ .down = v.level + v.flow * 0.042 < v.target() }, dt),
        .marinate => |v| step.update(.{ .down = v.time + v.speed * 0.05 < v.minutes }, dt),
        .stir => {
            const angle = @as(f32, @floatFromInt(frame)) * std.math.tau * dt;
            step.update(drag(s.center.add(.init(172 * @cos(angle), 172 * s.Stir.squash * @sin(angle)))), dt);
        },
        .heat => |v| step.update(.{ .down = v.heat < v.zone }, dt),
        .fry => |v| {
            for (v.pieces[0..v.count], 0..) |p, i| {
                if (!p.out and p.cook >= 0.88) return step.update(tap(v.position(i)), dt);
            }
            step.update(.{}, dt);
        },
        .coat => |v| {
            if (!v.held) return step.update(tap(v.pos), dt);
            const angle = @as(f32, @floatFromInt(frame)) * 0.22;
            step.update(drag(v.trayPosition(v.next).add(.init(66 * @cos(angle), 66 * @sin(angle)))), dt);
        },
        .brush => {
            const row = (frame / 24) % s.Brush.rows;
            const col = frame % 24 / 2;
            const i = row * s.Brush.columns + if (row % 2 == 0) col else s.Brush.columns - 1 - col;
            step.update(drag(s.Brush.cell(i)), dt);
        },
        .crack => |v| step.update(.{ .pressed = @abs(v.needle() - 0.5) < 0.07 }, dt),
        .skim => |v| {
            if (v.ladle == s.Skim.capacity or v.left == 0) return step.update(drag(s.Skim.bin), dt);
            for (v.foam, 0..) |foam, i| {
                if (foam) return step.update(tap(v.foamPosition(i)), dt);
            }
        },
        .blend => |v| step.update(.{ .down = frame == 0 or if (v.running) v.motor < 0.76 else v.motor < 0.14 }, dt),
        .bake => |v| step.update(if (v.on)
            .{ .pressed = v.cook >= 0.9 }
        else if (v.dial != v.setting)
            tap(dialAt(v.setting))
        else
            .{ .released = true, .pos = dialAt(v.setting) }, dt),
        .juice => |v| step.update(if (v.grab != null) drag(v.handle().add(.init(0, 1))) else tap(v.handle()), dt),
        .plate => |v| {
            const item = v.items[v.i];
            const at = s.center.add(.init(item.x, item.y));
            step.update(switch (frame % 3) {
                0 => tap(s.Plate.tray),
                1 => drag(at),
                else => .{ .pos = at, .released = true },
            }, dt);
        },
    }
}

test "play through every recipe and earn three stars" {
    for (recipes) |recipe| {
        var total: f32 = 0;
        for (recipe.steps) |course| {
            var step = course.step;
            for (0..3600) |frame| {
                move(&step, frame);
                if (step.score() != null) break;
            }
            const score = step.score() orelse {
                std.debug.print("Step stalled: {s} / {s}\n", .{ recipe.title, course.title });
                return error.StepStalled;
            };
            if (score < 0.9 or score > 1) std.debug.print("{s} / {s}: score {d}\n", .{ recipe.title, course.title, score });
            try expect(score >= 0.9 and score <= 1);
            total += score;
        }
        try std.testing.expectEqual(@as(u8, 3), s.stars(total / @as(f32, @floatFromInt(recipe.steps.len))));
    }
}

test "pouring past the marks lowers the score without trapping later liquids" {
    var step = s.Step{ .pour = .{ .liquids = &.{
        .{ .name = "Water", .color = .blue, .amount = 0.3 },
        .{ .name = "Juice", .color = .orange, .amount = 0.45 },
        .{ .name = "Syrup", .color = .gold, .amount = 0.2 },
    } } };
    for (0..900) |_| step.update(.{ .down = true }, dt);
    try expect(step.score() != null and step.score().? < 0.9);
    try expect(step.pour.level <= 1);
    try expect(step.pour.tops[2] > step.pour.tops[1]);
}

test "undercooked and burnt pieces both score poorly" {
    var step = s.Step{ .fry = .{ .look = .pan, .food = .fillet, .count = 2, .sides = 1 } };
    step.update(tap(step.fry.position(0)), dt);
    for (0..720) |_| step.update(.{}, dt);
    try std.testing.expectEqual(@as(?f32, 0), step.score());
}

test "blender overheating loses points but can recover" {
    var step = s.Step{ .blend = .{ .from = rgb(0xffa154), .to = rgb(0xffcc55) } };
    for (0..140) |_| step.update(.{ .down = true }, dt);
    try expect(step.blend.jammed);
    try std.testing.expectEqual(@as(f32, 1), step.blend.jams);
    for (0..900) |i| move(&step, i);
    try std.testing.expectApproxEqAbs(@as(f32, 0.7), step.score().?, 0.001);
}

test "a far-off plating drop can be retried" {
    var step = s.Step{ .plate = .{ .vessel = .plate, .items = &.{.{ .food = .rice }} } };
    step.update(tap(s.Plate.tray), dt);
    step.update(.{ .released = true, .pos = s.center.add(.init(150, 0)) }, dt);
    try expect(step.score() == null);
    for (0..60) |_| step.update(.{}, dt);
    for (0..3) |i| move(&step, i);
    try std.testing.expectEqual(@as(?f32, 1), step.score());
}

test "a knife swipe can end on release" {
    var step = s.Step{ .chop = .{ .food = .salmon, .cuts = 1 } };
    step.update(tap(step.chop.guide(0, 0)), dt);
    step.update(.{ .pos = step.chop.guide(0, 1), .released = true }, dt);
    try std.testing.expectEqual(@as(?f32, 1), step.score());
}

test "coating counts only movement inside a tray and recovers offscreen drops" {
    var step = s.Step{ .coat = .{ .food = .cutlet, .trays = &.{
        .{ .name = "Flour", .color = .white }, .{ .name = "Panko", .color = .orange },
    } } };
    const first = step.coat.trayPosition(0);
    try expect(first.distance(step.coat.trayPosition(1)) >= s.Coat.tray_size.x);
    step.update(tap(s.Coat.rest), dt);
    step.update(drag(first), dt);
    try std.testing.expectEqual(@as(f32, 0), step.coat.cover);
    step.update(drag(first.add(.init(60, 0))), dt);
    try expect(step.coat.cover > 0);
    step.update(drag(.init(-180, 200)), dt);
    step.update(.{ .released = true, .pos = .init(-180, 200) }, dt);
    try std.testing.expectEqual(s.Coat.rest, step.coat.pos);
    try expect(step.coat.cover > 0);
}

test "star rating boundaries" {
    try std.testing.expectEqual(@as(u8, 1), s.stars(0.59));
    try std.testing.expectEqual(@as(u8, 2), s.stars(0.6));
    try std.testing.expectEqual(@as(u8, 2), s.stars(0.89));
    try std.testing.expectEqual(@as(u8, 3), s.stars(0.9));
}

test "every tool has its own place and at least one recipe that needs it" {
    var used: std.EnumSet(kit.Tool) = .empty;
    for (recipes) |recipe| {
        for (recipe.steps) |course| used.insert(kit.needed(course.step));
    }
    for (std.enums.values(kit.Tool)) |tool| {
        const r = tool.area();
        try std.testing.expectEqual(tool, kit.Tool.at(.init(r.x + r.width / 2, r.y + r.height / 2)).?);
        try expect(r.x >= 0 and r.x + r.width <= 1280 and r.y >= 124 and r.y + r.height <= 607);
        for (std.enums.values(kit.Tool)) |other| {
            if (tool != other) try expect(!rl.checkCollisionRecs(r, other.area()));
        }
        if (!used.contains(tool)) {
            std.debug.print("Nothing uses the {s}\n", .{tool.name()});
            return error.UnusedTool;
        }
    }
}

test "the font covers every recipe title" {
    for (recipes) |recipe| {
        var letters = (try std.unicode.Utf8View.init(recipe.title)).iterator();
        while (letters.nextCodepoint()) |letter| {
            if (std.mem.indexOfScalar(i32, &ui.codepoints, letter) == null) {
                std.debug.print("No glyph for {u} in {s}\n", .{ letter, recipe.title });
                return error.MissingGlyph;
            }
        }
    }
}

test "the dial waits for the right setting, ignores early taps and burns forgotten food" {
    var step = s.Step{ .bake = .{ .look = .oven, .food = .fillet, .setting = 200 } };
    step.update(tap(dialAt(120)), dt);
    step.update(.{ .released = true, .pos = dialAt(120) }, dt);
    try std.testing.expectEqual(@as(f32, 120), step.bake.dial);
    try expect(!step.bake.on);
    step.update(tap(dialAt(200)), dt);
    step.update(.{ .released = true, .pos = dialAt(200) }, dt);
    try expect(step.bake.on);
    step.update(tap(s.center), dt);
    try expect(step.score() == null);
    for (0..600) |_| step.update(.{}, dt);
    try std.testing.expectEqual(@as(?f32, 0), step.score());
}

test "slamming the slow juicer scores poorly but still finishes" {
    var step = s.Step{ .juice = .{ .fruit = .orange, .color = .orange } };
    for (0..200) |frame| {
        const y = @as(f32, @floatFromInt(frame % 6)) * 40;
        const at = s.Juice.top.add(.init(0, y));
        step.update(if (frame % 6 == 0) tap(at) else drag(at), dt);
    }
    try expect(step.score() != null and step.score().? < 0.6);
}

test "a steady press earns full marks even when a small touchscreen rounds the position" {
    // Game units per pixel: a large monitor, then a phone 320 pixels wide.
    for ([_]f32{ 0.5, 4 }) |pixel| {
        var step = s.Step{ .juice = .{ .fruit = .orange, .color = .orange, .count = 1 } };
        step.update(tap(s.Juice.top), dt);
        for (0..95) |frame| {
            const y = s.Juice.travel * @as(f32, @floatFromInt(frame)) / 90;
            step.update(drag(s.Juice.top.add(.init(0, @floor(y / pixel) * pixel))), dt);
        }
        try std.testing.expectEqual(@as(?f32, 1), step.score());
    }
}

test "wiggling the juicer handle is not a full press" {
    var step = s.Step{ .juice = .{ .fruit = .orange, .color = .orange } };
    step.update(tap(s.Juice.top), dt);
    for (0..300) |frame| {
        const y: f32 = if (frame % 60 < 30) 30 else 0;
        step.update(drag(s.Juice.top.add(.init(0, y))), dt);
    }
    try expect(step.juice.done == 0 and step.juice.depth < 0.4);
}

test "dial and juicer use the position where the finger lifts" {
    var bake = s.Step{ .bake = .{ .look = .oven, .food = .fillet, .setting = 200 } };
    bake.update(tap(dialAt(190)), dt);
    bake.update(.{ .released = true, .pos = dialAt(200) }, dt);
    try expect(bake.bake.on);

    var juice = s.Step{ .juice = .{ .fruit = .orange, .color = .orange } };
    juice.update(tap(s.Juice.top), dt);
    juice.update(.{ .released = true, .pos = s.Juice.top.add(.init(0, s.Juice.travel / 2.0)) }, dt);
    try std.testing.expectApproxEqAbs(@as(f32, 0.5), juice.juice.depth, 0.001);
}

test "food can be tapped and picked up by its visible edge" {
    var fry = s.Step{ .fry = .{ .look = .pan, .food = .omelet, .count = 1 } };
    while (fry.fry.pieces[0].cook < 0.9) fry.update(.{}, dt);
    fry.update(tap(s.center.add(.init(150, 0))), dt);
    try std.testing.expectEqual(@as(?f32, 1), fry.score());

    var plate = s.Step{ .plate = .{ .vessel = .plate, .items = &.{.{ .food = .baguette }} } };
    plate.update(tap(s.Plate.tray.add(.init(-140, 0))), dt);
    try expect(plate.plate.held);
}

test "a cut counts once the knife is through the food" {
    var step = s.Step{ .chop = .{ .food = .salmon, .cuts = 1 } };
    step.update(tap(step.chop.guide(0, 0.05)), dt);
    step.update(drag(step.chop.guide(0, 0.94)), dt);
    try std.testing.expectEqual(@as(?f32, 1), step.score());
}
