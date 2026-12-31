const std = @import("std");
const s = @import("steps.zig");
const art = @import("sprites.zig");
const recipes = @import("recipes.zig").book;
const expect = std.testing.expect;
const dt = 1.0 / 60.0;

fn drag(at: s.V) s.Input {
    return .{ .pos = at, .down = true };
}

fn tap(at: s.V) s.Input {
    return .{ .pos = at, .down = true, .pressed = true };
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
    var step = s.Step{ .blend = .{ .from = art.rgb(0xffa154), .to = art.rgb(0xffcc55) } };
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
    var step = s.Step{ .chop = .{ .food = art.salmon, .cuts = 1 } };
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
