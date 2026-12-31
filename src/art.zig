//! Shapes lit from above, with optional outlines. Everything on screen is built from these.
const std = @import("std");
const rl = @import("raylib");
const gl = rl.gl;
pub const V = rl.Vector2;
pub const C = rl.Color;

pub const ink = rgb(0x2e1a1c);
const shadow = rgb(0x3a1636);

/// Set while drawing an outline: solid shapes grow by `width` and all get `color`.
var outline: ?struct { width: f32, color: C } = null;
var scales: [16]f32 = @splat(1);
var depth: usize = 0;

pub fn rgb(hex: u24) C {
    return .init(@truncate(hex >> 16), @truncate(hex >> 8), @truncate(hex), 255);
}

pub fn mix(a: C, b: C, t: f32) C {
    return .init(channel(a.r, b.r, t), channel(a.g, b.g, t), channel(a.b, b.b, t), a.a);
}

fn channel(a: u8, b: u8, t: f32) u8 {
    const start: f32 = @floatFromInt(a);
    return @intFromFloat(start + (@as(f32, @floatFromInt(b)) - start) * std.math.clamp(t, 0, 1));
}

pub fn push(p: V, scale: f32, rotation: f32) void {
    gl.rlPushMatrix();
    gl.rlTranslatef(p.x, p.y, 0);
    gl.rlRotatef(rotation, 0, 0, 1);
    gl.rlScalef(scale, scale, 1);
    depth += 1;
    scales[depth] = scales[depth - 1] * scale;
}

pub fn pop() void {
    gl.rlPopMatrix();
    depth -= 1;
}

/// Calls `paint` twice: once as a fat dark shape, then normally on top. Nested calls keep the outer outline.
pub fn outlined(width: f32, comptime paint: anytype, args: anytype) void {
    if (outline == null) silhouette(width, ink, paint, args);
    @call(.auto, paint, args);
}

/// Only the shape of `paint`, in one colour and `width` bigger all round.
pub fn silhouette(width: f32, color: C, comptime paint: anytype, args: anytype) void {
    outline = .{ .width = width, .color = color };
    @call(.auto, paint, args);
    outline = null;
}

fn grow() f32 {
    return if (outline) |o| o.width / scales[depth] else 0;
}

fn segments(radius: f32) usize {
    return @intFromFloat(std.math.clamp(8 + radius * scales[depth] * 0.6, 10, 64));
}

/// Fills a shape that can be seen whole from `middle`. `light` is how strongly it is lit from above.
fn fill(points: []const V, middle: V, color: C, light: f32) void {
    if (outline != null and color.a < 255) return;
    var top = points[0].y;
    var bottom = points[0].y;
    for (points) |p| {
        top = @min(top, p.y);
        bottom = @max(bottom, p.y);
    }
    const lit: Light = if (outline) |o|
        .{ .color = o.color, .top = top, .height = 1, .amount = 0 }
    else
        .{ .color = color, .top = top, .height = @max(bottom - top, 1), .amount = light };
    gl.rlBegin(gl.rl_triangles);
    for (points, 0..) |p, i| {
        lit.vertex(middle);
        lit.vertex(p);
        lit.vertex(points[(i + 1) % points.len]);
    }
    gl.rlEnd();
}

const Light = struct {
    color: C,
    top: f32,
    height: f32,
    amount: f32,

    fn vertex(self: Light, p: V) void {
        const t = (p.y - self.top) / self.height - 0.45;
        const c = if (t < 0) mix(self.color, .white, -t * 2 * self.amount) else mix(self.color, shadow, t * 1.8 * self.amount);
        gl.rlColor4ub(c.r, c.g, c.b, c.a);
        gl.rlVertex2f(p.x, p.y);
    }
};

pub fn box(x: f32, y: f32, w: f32, h: f32, rounding: f32, color: C) void {
    lightBox(x, y, w, h, rounding, color, 0.3);
}

/// A box with no light on it, for large backgrounds.
pub fn flat(x: f32, y: f32, w: f32, h: f32, color: C) void {
    rl.drawRectangleRec(.init(x, y, w, h), color);
}

fn lightBox(x0: f32, y0: f32, w0: f32, h0: f32, rounding: f32, color: C, light: f32) void {
    if (w0 <= 0 or h0 <= 0) return;
    const g = grow();
    const x, const y, const w, const h = .{ x0 - g, y0 - g, w0 + 2 * g, h0 + 2 * g };
    const r = @min(rounding * @min(w0, h0) / 2 + g, @min(w, h) / 2);
    const corners = [_]V{ .init(x + w - r, y + h - r), .init(x + r, y + h - r), .init(x + r, y + r), .init(x + w - r, y + r) };
    var points: [32]V = undefined;
    for (&points, 0..) |*p, i| {
        const corner = i / 8;
        const angle = (@as(f32, @floatFromInt(corner)) + @as(f32, @floatFromInt(i % 8)) / 7) * std.math.pi / 2.0;
        p.* = corners[corner].add(.init(@cos(angle) * r, @sin(angle) * r));
    }
    fill(&points, .init(x + w / 2, y + h / 2), color, light);
}

pub fn dot(x: f32, y: f32, r: f32, color: C) void {
    oval(x, y, r, r, color);
}

pub fn oval(x: f32, y: f32, w: f32, h: f32, color: C) void {
    if (w <= 0 or h <= 0) return;
    const g = grow();
    var points: [64]V = undefined;
    const n = segments(@max(w, h));
    for (points[0..n], 0..) |*p, i| {
        const angle = @as(f32, @floatFromInt(i)) * std.math.tau / @as(f32, @floatFromInt(n));
        p.* = .init(x + @cos(angle) * (w + g), y + @sin(angle) * (h + g));
    }
    fill(points[0..n], .init(x, y), color, 0.3);
}

/// A straight stroke with round ends.
pub fn line(x: f32, y: f32, a: f32, b: f32, weight: f32, color: C) void {
    path(&.{ .init(x, y), .init(a, b) }, weight, color);
}

/// A smooth stroke through every point, with round ends.
pub fn path(through: []const V, weight: f32, color: C) void {
    if (outline != null and color.a < 255) return;
    const half = weight / 2 + grow();
    // Thumbnails on the recipe cards get by with fewer corners.
    const small = scales[depth] < 0.5;
    const steps: usize = if (through.len == 2) 1 else if (small) 3 else 6;
    var edge: [2]V = undefined;
    const lit: Light = .{ .color = if (outline) |o| o.color else color, .top = 0, .height = 1, .amount = 0 };
    gl.rlBegin(gl.rl_triangles);
    const total = (through.len - 1) * steps;
    for (0..total + 1) |i| {
        const at = curve(through, i, steps, false);
        const along = curve(through, @min(i + 1, total), steps, false).subtract(curve(through, i -| 1, steps, false));
        const length = @max(along.length(), 0.001);
        const side = V.init(-along.y / length * half, along.x / length * half);
        const next = [2]V{ at.add(side), at.subtract(side) };
        if (i > 0) for ([_]V{ edge[0], edge[1], next[0], next[0], edge[1], next[1] }) |p| lit.vertex(p);
        edge = next;
    }
    gl.rlEnd();
    for ([_]V{ through[0], through[through.len - 1] }) |end| {
        var points: [12]V = undefined;
        const n: usize = if (small) 6 else 12;
        for (points[0..n], 0..) |*p, i| {
            const angle = @as(f32, @floatFromInt(i)) * std.math.tau / @as(f32, @floatFromInt(n));
            p.* = end.add(.init(@cos(angle) * half, @sin(angle) * half));
        }
        fill(points[0..n], end, color, 0);
    }
}

/// A smooth closed shape through every point.
pub fn blob(around: []const V, color: C) void {
    var points: [160]V = undefined;
    const n = around.len * 5;
    for (points[0..n], 0..) |*p, i| p.* = curve(around, i, 5, true);
    solid(points[0..n], color);
}

/// A closed shape with straight sides, for jagged edges.
pub fn solid(around: []const V, color: C) void {
    var points: [160]V = undefined;
    var middle: V = .init(0, 0);
    for (around) |p| middle = middle.add(p);
    middle = middle.scale(1 / @as(f32, @floatFromInt(around.len)));
    const g = grow();
    for (points[0..around.len], around) |*p, from| {
        const out = from.subtract(middle);
        p.* = from.add(out.scale(g / @max(out.length(), 0.001)));
    }
    fill(points[0..around.len], middle, color, 0.3);
}

/// Point `i` of a Catmull-Rom curve with `steps` points between each pair.
fn curve(through: []const V, i: usize, steps: usize, closed: bool) V {
    const n = through.len;
    const k = i / steps;
    const t = @as(f32, @floatFromInt(i % steps)) / @as(f32, @floatFromInt(steps));
    const p = if (closed)
        [4]V{ through[(k + n - 1) % n], through[k % n], through[(k + 1) % n], through[(k + 2) % n] }
    else
        [4]V{ through[k -| 1], through[@min(k, n - 1)], through[@min(k + 1, n - 1)], through[@min(k + 2, n - 1)] };
    return rl.getSplinePointCatmullRom(p[0], p[1], p[2], p[3], t);
}

/// Angles in degrees, clockwise from the right.
pub fn ring(p: V, inner: f32, outer: f32, from: f32, to: f32, color: C) void {
    if (outline != null and color.a < 255) return;
    const g = grow();
    rl.drawRing(p, @max(0, inner - g), outer + g, from, to, 48, if (outline) |o| o.color else color);
}

/// A soft white streak that makes a surface look polished.
pub fn gloss(x: f32, y: f32, w: f32, h: f32, strength: f32) void {
    if (outline != null) return;
    lightBox(x, y, w, h, 1, C.white.fade(strength), 0);
}

pub fn star(p: V, radius: f32, color: C) void {
    var points: [10]V = undefined;
    for (&points, 0..) |*point, i| {
        const angle = @as(f32, @floatFromInt(i)) * std.math.pi / 5.0 - std.math.pi / 2.0;
        const r = if (i % 2 == 0) radius else radius * 0.52;
        point.* = p.add(.init(@cos(angle) * r, @sin(angle) * r));
    }
    solid(&points, color);
}

pub fn hat() void {
    const cloth = rgb(0xfffaf0);
    for ([_][3]f32{ .{ -40, -34, 31 }, .{ 40, -34, 31 }, .{ 0, -50, 39 } }) |puff| dot(puff[0], puff[1], puff[2], cloth);
    box(-46, -26, 92, 62, 0.25, cloth);
    box(-48, 12, 96, 26, 0.5, rgb(0xe8483c));
    line(-20, -16, -20, 2, 5, rgb(0xd9c7b4));
    line(0, -20, 0, 2, 5, rgb(0xd9c7b4));
    line(20, -16, 20, 2, 5, rgb(0xd9c7b4));
}
