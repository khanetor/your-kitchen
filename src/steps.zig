//! The rules of every cooking step. No drawing here, so tests can play the game without a window.
const std = @import("std");
const rl = @import("raylib");
const Sprite = @import("sprites.zig").Sprite;
const Produce = @import("sprites.zig").Produce;
const fx = @import("fx.zig");

pub const V = rl.Vector2;
const Color = rl.Color;

/// Middle of the play area in virtual screen units.
pub const center: V = .{ .x = 640, .y = 345 };

pub const Input = struct {
    pos: V = .{ .x = 0, .y = 0 },
    down: bool = false,
    pressed: bool = false,
    released: bool = false,
};

/// 1 inside the tolerance, falling to 0 once `off` is `fade` beyond it.
fn grade(off: f32, tolerance: f32, fade: f32) f32 {
    return 1 - std.math.clamp((off - tolerance) / fade, 0, 1);
}

fn approach(value: f32, target: f32, step: f32) f32 {
    return if (value < target) @min(value + step, target) else @max(value - step, target);
}

pub fn stars(score: f32) u8 {
    return if (score >= 0.9) 3 else if (score >= 0.6) 2 else 1;
}

pub const Step = union(enum) {
    chop: Chop,
    pour: Pour,
    marinate: Marinate,
    stir: Stir,
    heat: Heat,
    fry: Fry,
    coat: Coat,
    brush: Brush,
    crack: Crack,
    skim: Skim,
    blend: Blend,
    bake: Bake,
    juice: Juice,
    plate: Plate,

    pub fn update(self: *Step, in: Input, dt: f32) void {
        switch (self.*) {
            inline else => |*s| s.update(in, dt),
        }
    }

    /// The result from 0 to 1, or null while the player is still working.
    pub fn score(self: *const Step) ?f32 {
        return switch (self.*) {
            inline else => |s| s.score,
        };
    }
};

/// Swipe the knife down along each guide line.
pub const Chop = struct {
    food: Produce,
    cuts: u8 = 5,
    slant: f32 = 0,

    done: u8 = 0,
    travel: f32 = 0,
    miss: f32 = 0,
    total: f32 = 0,
    last: ?V = null,
    score: ?f32 = null,

    pub const size: V = .{ .x = 520, .y = 200 };
    const reach = 90;
    /// The guide runs a little past the food, so the last bit is optional.
    const through = 0.92;

    pub fn guide(self: Chop, cut: u8, t: f32) V {
        const across = @as(f32, @floatFromInt(cut + 1)) / @as(f32, @floatFromInt(self.cuts + 1));
        return .{
            .x = center.x + size.x * (across - 0.5) + self.slant * (0.5 - t),
            .y = center.y + (size.y + 70) * (t - 0.5),
        };
    }

    pub fn update(self: *Chop, in: Input, _: f32) void {
        if (self.score != null) return;
        defer self.last = if (in.down) in.pos else null;
        const last = self.last orelse return;
        if (!in.down and !in.released) return;

        const from = self.along(last);
        const to = @min(self.along(in.pos), 1);
        const off = (self.offset(last) + self.offset(in.pos)) / 2;
        if (from > self.travel + 0.25 or to <= self.travel or off > reach) return;
        self.miss += off * (to - self.travel);
        self.travel = to;
        if (to < through) return;

        self.total += grade(self.miss, 9, 45);
        fx.burst(self.guide(self.done, 0.5), self.food.juice(), 14);
        self.done += 1;
        self.travel = 0;
        self.miss = 0;
        self.last = null;
        if (self.done == self.cuts) self.score = self.total / @as(f32, @floatFromInt(self.cuts));
    }

    fn along(self: Chop, p: V) f32 {
        const top = self.guide(self.done, 0).y;
        return (p.y - top) / (self.guide(self.done, 1).y - top);
    }

    fn offset(self: Chop, p: V) f32 {
        return @abs(p.x - self.guide(self.done, std.math.clamp(self.along(p), 0, 1)).x);
    }
};

/// Hold to pour each liquid, let go on its mark.
pub const Pour = struct {
    liquids: []const Liquid,

    i: usize = 0,
    level: f32 = 0,
    base: f32 = 0,
    flow: f32 = 0,
    tops: [4]f32 = @splat(0),
    total: f32 = 0,
    score: ?f32 = null,

    pub const Liquid = struct { name: [:0]const u8, color: Color, amount: f32 };
    pub const tolerance = 0.025;

    pub fn target(self: Pour) f32 {
        const remaining = self.liquids[self.i..];
        if (remaining.len == 0) return self.level;
        var wanted: f32 = 0;
        for (remaining) |liquid| wanted += liquid.amount;
        return self.base + remaining[0].amount * @min(1, (1 - self.base) / wanted);
    }

    pub fn update(self: *Pour, in: Input, dt: f32) void {
        if (self.score != null) return;
        self.flow = approach(self.flow, if (in.down) 0.2 else 0, dt * (if (in.down) @as(f32, 0.4) else 2));
        const reserve = @as(f32, @floatFromInt(self.liquids.len - self.i - 1)) * 0.05;
        self.level = @min(self.level + self.flow * dt, 1 - reserve);
        self.tops[self.i] = self.level;

        const off = self.level - self.target();
        const stopped = !in.down and self.flow == 0 and off >= -tolerance;
        if (!stopped and off < 0.12 and self.level < 1 - reserve) return;

        self.total += grade(@abs(off), tolerance, 0.09);
        self.base = self.level;
        self.flow = 0;
        self.i += 1;
        if (self.i == self.liquids.len) self.score = self.total / @as(f32, @floatFromInt(self.liquids.len));
    }
};

/// Hold to run the clock forward, let go when the time is right.
pub const Marinate = struct {
    food: Sprite,
    minutes: f32,

    time: f32 = 0,
    speed: f32 = 0,
    score: ?f32 = null,

    pub const tolerance = 1.5;

    pub fn update(self: *Marinate, in: Input, dt: f32) void {
        if (self.score != null) return;
        self.speed = approach(self.speed, if (in.down) 14 else 0, dt * (if (in.down) @as(f32, 10) else 120));
        self.time += self.speed * dt;
        const off = self.time - self.minutes;
        if ((!in.down and self.speed == 0 and off >= -tolerance) or off > 8) self.score = grade(@abs(off), tolerance, 6);
    }
};

/// Draw circles at a steady pace.
pub const Stir = struct {
    look: Look,
    from: Color,
    to: Color,
    turns: f32 = 7,
    food: ?Sprite = null,

    angle: f32 = 0,
    turned: f32 = 0,
    good: f32 = 0,
    pace: f32 = 0,
    last: ?V = null,
    score: ?f32 = null,

    pub const Look = enum { pot, pan, bowl };
    pub const slow = 0.5;
    pub const fast = 1.7;
    /// The pot is seen at an angle, so circles on it look squashed by this much.
    pub const squash = 0.62;

    pub fn update(self: *Stir, in: Input, dt: f32) void {
        if (self.score != null) return;
        var moved: f32 = 0;
        if (in.down) {
            if (self.last) |last| moved = turnBetween(last, in.pos);
            self.angle = angleOf(in.pos);
        }
        self.last = if (in.down) in.pos else null;

        self.pace += (@abs(moved) / dt - self.pace) * (1 - @exp(-7 * dt));
        self.turned += @abs(moved);
        if (self.pace > slow and self.pace < fast) self.good += @abs(moved);
        if (self.turned >= self.turns) self.score = @min(1, 1.15 * self.good / self.turned);
    }

    pub fn progress(self: Stir) f32 {
        return @min(self.turned / self.turns, 1);
    }

    fn angleOf(p: V) f32 {
        return std.math.atan2((p.y - center.y) / squash, p.x - center.x);
    }

    fn turnBetween(a: V, b: V) f32 {
        if (a.distance(center) < 25 or b.distance(center) < 25) return 0;
        const turn = (angleOf(b) - angleOf(a)) / std.math.tau;
        return turn - @round(turn);
    }
};

/// Hold for more flame, let go for less. Keep the needle in the moving green zone.
pub const Heat = struct {
    look: Look,
    seconds: f32 = 7,
    food: ?Sprite = null,

    heat: f32 = 0,
    flame: f32 = 0,
    zone: f32 = 0.6,
    held: f32 = 0,
    elapsed: f32 = 0,
    score: ?f32 = null,

    pub const Look = enum { broth, noodles, curry };
    pub const half_zone = 0.13;

    pub fn inZone(self: Heat) bool {
        return @abs(self.heat - self.zone) <= half_zone;
    }

    pub fn update(self: *Heat, in: Input, dt: f32) void {
        if (self.score != null) return;
        self.flame = approach(self.flame, if (in.down) 1 else 0, dt * 4);
        self.heat = std.math.clamp(self.heat + (self.flame * 0.85 - 0.4) * dt, 0, 1);
        if (self.inZone()) self.held += dt;
        if (self.held == 0) return;

        self.elapsed += dt;
        self.zone = 0.6 + 0.16 * @sin(self.elapsed * 0.8);
        if (self.held >= self.seconds or self.elapsed > self.seconds * 3)
            self.score = @min(1, 1.1 * self.held / self.elapsed);
    }
};

/// Tap each piece when its ring turns green.
pub const Fry = struct {
    look: Look,
    food: Sprite,
    count: u8,
    sides: u8 = 1,
    seconds: f32 = 4,

    pieces: [6]Piece = @splat(.{}),
    out: u8 = 0,
    total: f32 = 0,
    score: ?f32 = null,

    pub const Look = enum { oil, pan, grill };
    pub const Piece = struct {
        /// 0 is raw, `ready` to `burning` is the green zone, `burnt` is lost.
        cook: f32 = 0,
        first_side: f32 = 0,
        side: u8 = 0,
        out: bool = false,
        /// Counts down from 1 after a flip, for the animation.
        flip: f32 = 0,
    };
    pub const ready = 0.8;
    pub const burning = 1.1;
    pub const burnt = 1.5;

    fn doneness(cook: f32) f32 {
        return grade(ready - cook, 0, 0.5) * grade(cook - burning, 0, burnt - burning);
    }

    pub fn position(self: Fry, i: usize) V {
        const spots: []const V = switch (self.count) {
            1 => &.{.{ .x = 0, .y = 0 }},
            2 => &.{ .{ .x = 0, .y = -58 }, .{ .x = 0, .y = 58 } },
            3 => &.{ .{ .x = -120, .y = -20 }, .{ .x = 120, .y = -20 }, .{ .x = 0, .y = 60 } },
            else => &.{ .{ .x = -140, .y = -45 }, .{ .x = 0, .y = -70 }, .{ .x = 140, .y = -45 }, .{ .x = -80, .y = 55 }, .{ .x = 80, .y = 55 }, .{ .x = 0, .y = 0 } },
        };
        return center.add(spots[i]);
    }

    pub fn update(self: *Fry, in: Input, dt: f32) void {
        if (self.score != null) return;
        const tapped = if (in.pressed) self.nearest(in.pos) else null;
        for (self.pieces[0..self.count], 0..) |*piece, i| {
            piece.flip = @max(0, piece.flip - dt * 2.5);
            if (piece.out) continue;
            piece.cook += dt / (self.seconds * (1 + 0.28 * @as(f32, @floatFromInt(i))));
            if (tapped != i and piece.cook < burnt) continue;

            self.total += doneness(piece.cook);
            fx.burst(self.position(i), .init(255, 214, 120, 255), 10);
            piece.flip = 1;
            piece.side += 1;
            if (piece.side == self.sides) {
                piece.out = true;
                self.out += 1;
            } else {
                piece.first_side = piece.cook;
                piece.cook = 0;
            }
        }
        if (self.out == self.count) self.score = self.total / @as(f32, @floatFromInt(self.count * self.sides));
    }

    fn nearest(self: Fry, p: V) ?usize {
        var best: ?usize = null;
        var best_distance: f32 = switch (self.count) {
            1 => 170,
            2 => 110,
            else => 85,
        };
        for (self.pieces[0..self.count], 0..) |piece, i| {
            const distance = p.distance(self.position(i));
            if (piece.out or distance >= best_distance) continue;
            best = i;
            best_distance = distance;
        }
        return best;
    }
};

/// Drag the food through the trays in the right order and rub it in each.
pub const Coat = struct {
    food: Sprite,
    trays: []const Tray,

    pos: V = rest,
    held: bool = false,
    next: usize = 0,
    cover: f32 = 0,
    over: ?usize = null,
    mistakes: f32 = 0,
    score: ?f32 = null,

    pub const Tray = struct { name: [:0]const u8, color: Color, crumbs: bool = false };
    pub const tray_size: V = .{ .x = 270, .y = 190 };
    pub const rest: V = .{ .x = 640, .y = 530 };

    /// Trays are laid out shuffled, so the order has to be read, not guessed.
    pub fn trayPosition(self: Coat, i: usize) V {
        const slot: f32 = @floatFromInt((i + 1) % self.trays.len);
        const middle = @as(f32, @floatFromInt(self.trays.len - 1)) / 2;
        return .{ .x = center.x + (slot - middle) * 310, .y = 265 };
    }

    pub fn update(self: *Coat, in: Input, _: f32) void {
        if (self.score != null) return;
        if (in.pressed and in.pos.distance(self.pos) < 110) self.held = true;
        if (!self.held) return;
        if (!in.down) {
            self.held = false;
            if (self.trayAt(self.pos) == null) self.pos = rest;
            self.over = null;
            return;
        }

        const moved = in.pos.distance(self.pos);
        self.pos = in.pos;
        const over = self.trayAt(in.pos);
        defer self.over = over;
        const tray = over orelse return;
        if (tray > self.next and self.over != over) self.mistakes += 1;
        if (tray != self.next or self.over != over) return;

        self.cover += moved / 700;
        if (self.cover < 1) return;
        fx.burst(self.pos, self.trays[tray].color, 20);
        self.cover = 0;
        self.next += 1;
        if (self.next == self.trays.len) self.score = @max(0, 1 - 0.25 * self.mistakes);
    }

    fn trayAt(self: Coat, p: V) ?usize {
        for (0..self.trays.len) |i| {
            const d = p.subtract(self.trayPosition(i));
            if (@abs(d.x) < tray_size.x / 2 and @abs(d.y) < tray_size.y / 2) return i;
        }
        return null;
    }
};

/// Paint the whole piece before the brush runs dry.
pub const Brush = struct {
    food: Sprite,
    glaze: Color,

    wet: [columns * rows]bool = @splat(false),
    sauce: f32 = 1,
    last: ?V = null,
    score: ?f32 = null,

    pub const columns = 12;
    pub const rows = 4;
    pub const size: V = .{ .x = 500, .y = 180 };
    pub const radius = 48;
    const budget = 2600;

    pub fn cell(i: usize) V {
        const x: f32 = @floatFromInt(i % columns);
        const y: f32 = @floatFromInt(i / columns);
        return center.add(.{ .x = size.x * ((x + 0.5) / columns - 0.5), .y = size.y * ((y + 0.5) / rows - 0.5) });
    }

    pub fn coverage(self: Brush) f32 {
        var n: f32 = 0;
        for (self.wet) |wet| n += @floatFromInt(@intFromBool(wet));
        return n / @as(f32, @floatFromInt(self.wet.len));
    }

    pub fn update(self: *Brush, in: Input, _: f32) void {
        if (self.score != null) return;
        defer self.last = if (in.down) in.pos else null;
        const last = self.last orelse return;
        if (!in.down and !in.released) return;

        for (&self.wet, 0..) |*wet, i| {
            if (rl.checkCollisionCircleLine(cell(i), radius, last, in.pos)) wet.* = true;
        }
        self.sauce = @max(0, self.sauce - in.pos.distance(last) / budget);
        const covered = self.coverage();
        if (covered == 1 or self.sauce == 0) self.score = covered;
    }
};

/// Tap when the needle is in the green to crack each egg cleanly.
pub const Crack = struct {
    eggs: u8 = 3,

    done: u8 = 0,
    phase: f32 = 0,
    /// Counts down after a tap while the egg opens.
    open: f32 = 0,
    results: [4]f32 = @splat(0),
    score: ?f32 = null,

    pub const half_zone = 0.1;

    /// Swings between 0 and 1 at a constant speed.
    pub fn needle(self: Crack) f32 {
        return 1 - @abs(1 - @mod(self.phase, 2));
    }

    pub fn update(self: *Crack, in: Input, dt: f32) void {
        if (self.score != null) return;
        if (self.open > 0) {
            self.open -= dt;
            if (self.open > 0) return;
            self.done += 1;
            self.phase = 0;
            if (self.done < self.eggs) return;
            var total: f32 = 0;
            for (self.results[0..self.eggs]) |r| total += r;
            self.score = total / @as(f32, @floatFromInt(self.eggs));
            return;
        }
        if (in.pressed) {
            self.results[self.done] = grade(@abs(self.needle() - 0.5), half_zone, 0.3);
            self.open = 0.9;
            return;
        }
        self.phase += dt * (0.8 + 0.25 * @as(f32, @floatFromInt(self.done)));
    }
};

/// Scoop the foam off the broth. The ladle fills up and has to be emptied.
pub const Skim = struct {
    foam: [count]bool = @splat(true),
    ladle: u8 = 0,
    left: u8 = count,
    time: f32 = seconds,
    started: bool = false,
    pos: V = .{ .x = 960, .y = 470 },
    score: ?f32 = null,

    pub const count = 14;
    pub const capacity = 5;
    pub const seconds = 25;
    pub const bin: V = .{ .x = 1050, .y = 390 };

    pub fn foamPosition(self: Skim, i: usize) V {
        const n: f32 = @floatFromInt(i);
        const drift = (seconds - self.time) * 0.25;
        const angle = n * 2.4 + drift;
        const r = 40 + 165 * @sqrt(n / count);
        return center.add(.{ .x = @cos(angle) * r, .y = @sin(angle) * r * Stir.squash });
    }

    pub fn update(self: *Skim, in: Input, dt: f32) void {
        if (self.score != null) return;
        if (in.pressed) self.started = true;
        if (!self.started) return;
        self.time = @max(0, self.time - dt);
        if (in.down) {
            self.pos = in.pos;
            if (in.pos.distance(bin) < 95) self.ladle = 0;
            for (&self.foam, 0..) |*foam, i| {
                if (!foam.* or self.ladle == capacity or in.pos.distance(self.foamPosition(i)) > 44) continue;
                foam.* = false;
                self.ladle += 1;
                self.left -= 1;
            }
        }
        if (self.left == 0 or self.time == 0)
            self.score = @as(f32, @floatFromInt(count - self.left)) / count;
    }
};

/// Hold to blend, but let the motor rest before it overheats.
pub const Blend = struct {
    from: Color,
    to: Color,

    smooth: f32 = 0,
    motor: f32 = 0,
    jammed: bool = false,
    jams: f32 = 0,
    running: bool = false,
    score: ?f32 = null,

    pub fn update(self: *Blend, in: Input, dt: f32) void {
        if (self.score != null) return;
        self.running = in.down and !self.jammed;
        if (self.running) {
            self.smooth = @min(1, self.smooth + dt * 0.2);
            self.motor += dt * 0.55;
        } else self.motor = @max(0, self.motor - dt * 0.6);

        if (self.running and self.motor >= 1) {
            self.jammed = true;
            self.jams += 1;
        } else if (self.motor < 0.3) self.jammed = false;
        if (self.smooth == 1) {
            self.running = false;
            self.score = @max(0, 1 - 0.3 * self.jams);
        }
    }
};

/// Set the dial, then take the food out while it is golden.
pub const Bake = struct {
    look: Look,
    food: Sprite,
    /// Must be a setting the dial can stop at.
    setting: f32,
    seconds: f32 = 4,

    dial: f32 = lowest,
    held: bool = false,
    on: bool = false,
    cook: f32 = 0,
    score: ?f32 = null,

    pub const Look = enum { oven, air_fryer, toaster };
    pub const knob: V = .{ .x = 965, .y = 335 };
    pub const lowest = 60;
    pub const highest = 260;

    /// Degrees between dial stops. A toaster has six browning levels instead of temperatures.
    pub fn notch(look: Look) f32 {
        return if (look == .toaster) 40 else 10;
    }

    /// Clockwise from pointing right, in degrees. The gap in the dial is at the bottom.
    pub fn angle(setting: f32) f32 {
        return 135 + 270 * (setting - lowest) / (highest - lowest);
    }

    pub fn update(self: *Bake, in: Input, dt: f32) void {
        if (self.score != null) return;
        if (!self.on) {
            if (in.pressed and in.pos.distance(knob) < 130) self.held = true;
            if (!self.held) return;
            if (in.down or in.released) self.dial = self.read(in.pos);
            if (in.down) return;
            self.held = false;
            self.on = self.dial == self.setting;
            return;
        }
        self.cook += dt / self.seconds;
        // A tap this early would score nothing, so it is treated as an accident.
        const taken = in.pressed and self.cook > 0.3;
        if (taken or self.cook >= Fry.burnt) self.score = Fry.doneness(self.cook);
    }

    fn read(self: Bake, p: V) f32 {
        const from = p.subtract(knob);
        const turn = @mod(std.math.radiansToDegrees(std.math.atan2(from.y, from.x)) - 135, 360);
        const sweep: f32 = if (turn <= 270) turn else if (turn < 315) 270 else 0;
        const step = notch(self.look);
        return lowest + @round(sweep / 270 * (highest - lowest) / step) * step;
    }
};

/// Push each piece down the chute slowly.
pub const Juice = struct {
    fruit: Sprite,
    color: Color,
    count: u8 = 3,

    done: u8 = 0,
    depth: f32 = 0,
    speed: f32 = 0,
    clean: f32 = 0,
    /// Pointer height that matches an unpressed handle.
    grab: ?f32 = null,
    score: ?f32 = null,

    pub const top: V = .{ .x = 640, .y = 166 };
    pub const travel = 90;
    /// Chute lengths per second before a press counts as rushed.
    pub const fast = 0.8;

    pub fn handle(self: Juice) V {
        return top.add(.{ .x = 0, .y = travel * self.depth });
    }

    pub fn update(self: *Juice, in: Input, dt: f32) void {
        if (self.score != null) return;
        if (in.pressed and in.pos.distance(self.handle()) < 90) self.grab = in.pos.y - travel * self.depth;
        const before = self.depth;
        if (self.grab) |grab| self.depth = std.math.clamp((in.pos.y - grab) / travel, before, 1);
        if (!in.down) self.grab = null;

        const moved = self.depth - before;
        // Averaged over about a quarter second: small touchscreens move in whole-pixel jumps.
        self.speed += (moved / dt - self.speed) * (1 - @exp(-4 * dt));
        if (self.speed < fast) self.clean += moved;
        if (self.depth < 1) return;

        fx.burst(center.add(.{ .x = -145, .y = 95 }), self.color, 12);
        self.depth = 0;
        self.grab = null;
        self.done += 1;
        if (self.done == self.count) self.score = @min(1, 1.15 * self.clean / @as(f32, @floatFromInt(self.count)));
    }
};

/// Drag every item onto its outline.
pub const Plate = struct {
    vessel: Vessel,
    items: []const Item,

    placed: [max_items]V = undefined,
    i: usize = 0,
    pos: V = tray,
    held: bool = false,
    total: f32 = 0,
    score: ?f32 = null,

    pub const Vessel = enum { plate, slate, pho_bowl, spicy_bowl, box, glass };
    pub const Item = struct { food: Sprite, x: f32 = 0, y: f32 = 0, scale: f32 = 1, turn: f32 = 0 };
    pub const max_items = 12;
    pub const tray: V = .{ .x = 1085, .y = 350 };

    pub fn update(self: *Plate, in: Input, dt: f32) void {
        if (self.score != null) return;
        if (in.pressed and in.pos.distance(self.pos) < 160) self.held = true;
        if (self.held and (in.down or in.released)) self.pos = in.pos;
        if (in.down) return;
        if (!self.held) {
            const back = 1 - @exp(-12 * dt);
            self.pos = self.pos.add(tray.subtract(self.pos).scale(back));
            return;
        }

        self.held = false;
        const item = self.items[self.i];
        const spot = self.pos.subtract(center);
        const off = spot.distance(.{ .x = item.x, .y = item.y });
        const points = grade(off, 16, 90);
        if (points == 0) return;
        self.placed[self.i] = spot;
        self.total += points;
        fx.burst(self.pos, .init(255, 236, 150, 255), 10);
        self.i += 1;
        self.pos = tray;
        if (self.i == self.items.len) self.score = self.total / @as(f32, @floatFromInt(self.items.len));
    }
};
