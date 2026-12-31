//! One shared pool of particles: crumbs, splashes, steam and confetti.
const std = @import("std");
const rl = @import("raylib");

const Particle = struct {
    pos: rl.Vector2 = .{ .x = 0, .y = 0 },
    velocity: rl.Vector2 = .{ .x = 0, .y = 0 },
    gravity: f32 = 0,
    size: f32 = 0,
    life: f32 = 0,
    span: f32 = 1,
    color: rl.Color = .white,
};

var pool: [256]Particle = @splat(.{});
var next: usize = 0;
var random: std.Random.DefaultPrng = .init(7);

fn between(low: f32, high: f32) f32 {
    return low + random.random().float(f32) * (high - low);
}

fn add(particle: Particle) void {
    pool[next] = particle;
    next = (next + 1) % pool.len;
}

pub fn burst(at: rl.Vector2, color: rl.Color, count: usize) void {
    for (0..count) |_| add(.{
        .pos = at,
        .velocity = .{ .x = between(-260, 260), .y = between(-380, 40) },
        .gravity = 900,
        .size = between(5, 12),
        .life = between(0.4, 0.8),
        .span = 0.8,
        .color = color,
    });
}

pub fn confetti() void {
    const colors = [_]rl.Color{ .init(255, 84, 112, 255), .init(255, 205, 56, 255), .init(77, 208, 120, 255), .init(74, 171, 255, 255), .init(190, 110, 255, 255) };
    for (0..90) |i| add(.{
        .pos = .{ .x = between(150, 1130), .y = between(-160, -10) },
        .velocity = .{ .x = between(-60, 60), .y = between(120, 360) },
        .gravity = 160,
        .size = between(7, 13),
        .life = between(1.6, 2.8),
        .span = 2.8,
        .color = colors[i % colors.len],
    });
}

/// Call every frame with the chance per second of a puff.
pub fn steam(at: rl.Vector2, spread: f32, per_second: f32) void {
    if (between(0, 1) > per_second * rl.getFrameTime()) return;
    add(.{
        .pos = .{ .x = at.x + between(-spread, spread), .y = at.y },
        .velocity = .{ .x = between(-12, 12), .y = between(-95, -55) },
        .size = between(14, 30),
        .life = 1.3,
        .span = 1.3,
        .color = .init(255, 255, 255, 80),
    });
}

pub fn update(dt: f32) void {
    for (&pool) |*p| {
        if (p.life <= 0) continue;
        p.life -= dt;
        p.velocity.y += p.gravity * dt;
        p.pos = p.pos.add(p.velocity.scale(dt));
    }
}

pub fn draw() void {
    for (pool) |p| {
        if (p.life <= 0) continue;
        const fade = @min(1, p.life / p.span * 2);
        rl.drawCircleV(p.pos, p.size * (0.5 + 0.5 * fade), p.color.fade(fade * @as(f32, @floatFromInt(p.color.a)) / 255));
    }
}
