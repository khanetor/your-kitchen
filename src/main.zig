const std = @import("std");
const builtin = @import("builtin");
const rl = @import("raylib");
const kitchen = @import("recipes.zig");
const s = @import("steps.zig");
const art = @import("sprites.zig");
const ui = @import("ui.zig");
const station = @import("station.zig");
const kit = @import("equipment.zig");
const fx = @import("fx.zig");
const book = kitchen.book;
const rgb = art.rgb;
const box = art.box;
const V = s.V;
const R = ui.R;

const width = 1280;
const height = 720;
const page_size = 6;
const is_web = builtin.os.tag == .emscripten;

var screen: enum { book, ready, cooking, scored, served } = .book;
var chosen: usize = 0;
var course: usize = 0;
var step: s.Step = undefined;
var total: f32 = 0;
var best: [book.len]u8 = @splat(0);
var page: usize = 0;
var country_filter: usize = 0;
var kind_filter: usize = 0;
var was_down = false;
var picked: ?kit.Tool = null;
var wrong: ?kit.Tool = null;
var wait: f32 = 0;

pub fn main() !void {
    rl.setConfigFlags(.{ .msaa_4x_hint = true, .window_resizable = !is_web });
    rl.initWindow(width, height, "Your Kitchen");
    if (!rl.isWindowReady()) {
        if (is_web) std.os.emscripten.emscripten_run_script("Module.onAbort()");
        return error.WindowUnavailable;
    }
    defer rl.closeWindow();
    ui.load() catch |err| {
        if (is_web) std.os.emscripten.emscripten_run_script("Module.onAbort()");
        return err;
    };
    defer ui.unload();
    rl.setExitKey(.null);
    if (is_web) {
        std.os.emscripten.emscripten_run_script("document.getElementById('status').remove()");
        std.os.emscripten.emscripten_set_main_loop(&frame, 0, 1);
    } else {
        rl.setWindowMinSize(640, 360);
        rl.setTargetFPS(60);
        while (!rl.windowShouldClose()) frame();
    }
}

fn frame() callconv(.c) void {
    const w: f32 = @floatFromInt(rl.getScreenWidth());
    const h: f32 = @floatFromInt(rl.getScreenHeight());
    if (w <= 0 or h <= 0) return;
    const zoom = @min(w / width, h / height);
    const offset = V.init((w - width * zoom) / 2, (h - height * zoom) / 2);
    const input = readInput(offset, zoom);
    const dt = std.math.clamp(rl.getFrameTime(), 0.0001, 0.05);
    if (screen != .book and rl.isKeyPressed(.escape)) screen = .book;
    if (screen == .cooking) {
        const going_back = input.pressed and rl.checkCollisionPointRec(input.pos, back);
        if (!going_back) step.update(input, dt);
        if (step.score()) |score| {
            total += score;
            screen = .scored;
            wait = 0.55;
        }
    }
    wait = @max(0, wait - dt);
    fx.update(dt);

    rl.beginDrawing();
    defer rl.endDrawing();
    rl.clearBackground(rgb(0xffb64b));
    rl.beginScissorMode(@intFromFloat(offset.x), @intFromFloat(offset.y), @intFromFloat(width * zoom), @intFromFloat(height * zoom));
    defer rl.endScissorMode();
    rl.beginMode2D(.{ .offset = offset, .target = .init(0, 0), .rotation = 0, .zoom = zoom });
    defer rl.endMode2D();

    switch (screen) {
        .book => drawBook(input),
        .ready, .cooking, .scored => drawKitchen(input),
        .served => drawServed(input),
    }
}

fn readInput(offset: V, zoom: f32) s.Input {
    // raylib's own pressed and released also fire for a second finger while the first is still down.
    const down = rl.isMouseButtonDown(.left);
    defer was_down = down;
    return .{
        .pos = rl.getMousePosition().subtract(offset).scale(1 / zoom),
        .down = down,
        .pressed = down and !was_down,
        .released = !down and was_down,
    };
}

fn button(r: R, label: [:0]const u8, in: s.Input, primary: bool) bool {
    const hover = rl.checkCollisionPointRec(in.pos, r);
    ui.button(r, label, hover, primary);
    return hover and in.pressed;
}

fn drawBook(in: s.Input) void {
    box(0, 0, width, height, 0, rgb(0xffd594));
    for (0..16) |col| {
        for (0..9) |row| {
            if ((col + row) % 2 == 0) continue;
            box(@as(f32, @floatFromInt(col)) * 80, @as(f32, @floatFromInt(row)) * 80, 80, 80, 0, rgb(0xffc87e));
        }
    }
    box(0, 0, width, 165, 0, rgb(0xf9a844));
    box(0, 165, width, 5, 0, rgb(0xdd8f41));
    art.hat(.init(103, 95), 0.9, -12);
    ui.text("YOUR KITCHEN", 171, 27, 73, ui.ink);
    ui.text("Pick a recipe and get cooking!", 175, 111, 28, rgb(0x6b3c31));
    art.star(.init(1189, 78), 28, ui.paper);
    art.star(.init(1134, 52), 13, rgb(0xffe6a7));
    art.star(.init(1152, 119), 16, rgb(0xffe6a7));

    const countries = std.enums.values(kitchen.Country);
    const kinds = std.enums.values(kitchen.Kind);
    var country_buf: [64]u8 = undefined;
    var kind_buf: [64]u8 = undefined;
    const country_label = if (country_filter == 0) "Country: All  >" else ui.format(&country_buf, "Country: {s}  >", .{countries[country_filter - 1].name()});
    const kind_label = if (kind_filter == 0) "Type: All  >" else ui.format(&kind_buf, "Type: {s}  >", .{kinds[kind_filter - 1].name()});
    if (button(.init(55, 188, 322, 48), country_label, in, false)) {
        country_filter = (country_filter + 1) % (countries.len + 1);
        page = 0;
    }
    if (button(.init(392, 188, 287, 48), kind_label, in, false)) {
        kind_filter = (kind_filter + 1) % (kinds.len + 1);
        page = 0;
    }
    if (country_filter != 0 or kind_filter != 0) {
        if (button(.init(696, 188, 135, 48), "Clear", in, false)) {
            country_filter = 0;
            kind_filter = 0;
            page = 0;
        }
    }

    var filtered: [book.len]usize = undefined;
    var n: usize = 0;
    for (book, 0..) |recipe, i| {
        if (country_filter != 0 and recipe.country != countries[country_filter - 1]) continue;
        if (kind_filter != 0 and recipe.kind != kinds[kind_filter - 1]) continue;
        filtered[n] = i;
        n += 1;
    }
    var count_buf: [48]u8 = undefined;
    const count_label = ui.format(&count_buf, "{d} {s}", .{ n, if (n == 1) "recipe" else "recipes" });
    ui.text(count_label, width - 55 - ui.width(count_label, 26), 197, 26, ui.ink);
    if (n == 0) {
        ui.panel(.init(314, 353, 652, 136), ui.paper);
        ui.middle("No dishes match both filters.", 640, 372, 38, ui.ink);
        ui.middle("Try a different country or type.", 640, 423, 27, ui.muted);
        return;
    }

    const pages = (n + page_size - 1) / page_size;
    if (pages > 1) {
        if (button(.init(426, 650, 100, 45), "<", in, false) or rl.isKeyPressed(.left)) page = (page + pages - 1) % pages;
        if (button(.init(754, 650, 100, 45), ">", in, false) or rl.isKeyPressed(.right)) page = (page + 1) % pages;
        var buf: [48]u8 = undefined;
        ui.middle(ui.format(&buf, "Page {d} / {d}", .{ page + 1, pages }), 640, 653, 27, ui.ink);
    } else ui.middle("RECIPE BOOK", 640, 655, 24, ui.muted);
    for (filtered[page * page_size .. @min(n, (page + 1) * page_size)], 0..) |i, slot| {
        const x = 55 + @as(f32, @floatFromInt(slot % 3)) * 395;
        const y = 260 + @as(f32, @floatFromInt(slot / 3)) * 186;
        const r = R.init(x, y, 380, 171);
        const hover = rl.checkCollisionPointRec(in.pos, r);
        card(r, i, hover);
        if (hover and in.pressed) start(i);
    }
}

fn card(r: R, index: usize, hover: bool) void {
    const recipe = book[index];
    const y = r.y - @as(f32, if (hover) 4 else 0);
    ui.panel(.init(r.x, y, r.width, r.height), if (hover) .white else ui.paper);
    const palette = [_]rl.Color{ rgb(0xffd89b), rgb(0xcfe6b0), rgb(0xf7c1ad), rgb(0xc8e8df) };
    box(r.x + 12, y + 13, 119, 145, 0.4, palette[@backingInt(recipe.kind) % palette.len]);
    art.oval(r.x + 72, y + 120, 44, 10, ui.ink.fade(0.12));
    recipe.art.draw(.init(r.x + 72, y + 81), 0.52, if (recipe.kind == .juice or recipe.kind == .smoothie) 5 else -14, 1);
    ui.text(recipe.title, r.x + 145, y + 23, 29, ui.ink);
    ui.text(recipe.country.name(), r.x + 145, y + 63, 23, ui.teal);
    ui.text(recipe.kind.name(), r.x + 145, y + 91, 22, ui.muted);
    if (best[index] != 0) {
        ui.stars(.init(r.x + 183, y + 137), best[index], 11);
    } else {
        var buf: [24]u8 = undefined;
        ui.text(ui.format(&buf, "{d} steps", .{recipe.steps.len}), r.x + 145, y + 124, 20, ui.muted);
    }
    art.dot(r.x + 348, y + 129, 17, ui.teal);
    ui.middle(">", r.x + 348, y + 114, 24, ui.white);
}

fn start(index: usize) void {
    chosen = index;
    course = 0;
    total = 0;
    prepare();
}

fn prepare() void {
    step = book[chosen].steps[course].step;
    picked = null;
    wrong = null;
    screen = .ready;
}

const back = R.init(37, 30, 158, 50);
const action = R.init(500, 642, 280, 51);

fn bench() void {
    box(0, 0, width, height, 0, ui.cream);
    for (0..13) |i| {
        const x: f32 = @as(f32, @floatFromInt(i)) * 110;
        art.line(x, 129, x, 606, 2, rgb(0xf6dab4));
    }
    for (0..5) |i| {
        const y = 151 + @as(f32, @floatFromInt(i)) * 109;
        art.line(0, y, width, y, 2, rgb(0xf6dab4));
    }
    box(0, 0, width, 120, 0, ui.paper);
    box(0, 120, width, 4, 0, rgb(0xe5bd98));
    box(0, 607, width, 113, 0, rgb(0xffd194));
    box(0, 607, width, 4, 0, rgb(0xe5ad74));
}

fn drawKitchen(in: s.Input) void {
    const recipe = book[chosen];
    bench();
    const choosing = screen == .ready;
    if (choosing) drawShelf(in) else station.draw(step, in, screen == .cooking);
    fx.draw();
    ui.middle(recipe.title, 640, 11, 28, ui.teal);
    ui.middle(recipe.steps[course].title, 640, 43, 46, ui.ink);
    var buf: [40]u8 = undefined;
    ui.middle(ui.format(&buf, "STEP {d} / {d}", .{ course + 1, recipe.steps.len }), 1125, 32, 25, ui.ink);
    const finished = course + @intFromBool(screen == .scored);
    ui.bar(.init(1048, 76, 154, 12), @as(f32, @floatFromInt(finished)) / @as(f32, @floatFromInt(recipe.steps.len)), ui.teal);
    if (button(back, "< Book", in, false)) {
        screen = .book;
        return;
    }

    if (screen == .cooking) {
        ui.middle(station.hint(step), 640, 642, 30, ui.ink);
        return;
    }
    if (choosing) return;

    const score = step.score().?;
    ui.middle(ui.format(&buf, "{s}   ·   {d}%", .{ if (score >= 0.9) "Great work!" else if (score >= 0.6) "Nicely done!" else "Room to improve!", percent(score) }), 640, 609, 27, ui.ink);
    const final = course + 1 == recipe.steps.len;
    if (wait <= 0 and (button(action, if (final) "Serve it!  >" else "Next step  >", in, true) or rl.isKeyPressed(.enter))) {
        if (final) {
            best[chosen] = @max(best[chosen], stars());
            screen = .served;
            fx.confetti();
        } else {
            course += 1;
            prepare();
        }
    }
}

/// Every step starts by picking the right tool. It is used on release, so the tap never reaches the step.
fn drawShelf(in: s.Input) void {
    const tool = kit.needed(step);
    const hover = kit.Tool.at(in.pos);
    kit.shelf(hover, if (wrong != null) tool else null);

    var buf: [80]u8 = undefined;
    const message = if (wrong) |other|
        ui.format(&buf, "That's the {s}. You need the {s}.", .{ other.name(), tool.name() })
    else
        ui.format(&buf, "Use the {s}", .{tool.name()});
    ui.middle(message, 640, 614, 38, ui.ink);
    ui.middle(station.hint(step), 640, 664, 26, ui.muted);

    if (in.pressed) picked = hover;
    if (rl.isKeyPressed(.enter) and !in.down) screen = .cooking;
    if (!in.released) return;
    defer picked = null;
    if (hover == null or hover != picked) return;
    if (hover == tool) screen = .cooking else wrong = hover;
}

fn percent(score: f32) u32 {
    return @intFromFloat(@round(score * 100));
}

fn stars() u8 {
    const score = total / @as(f32, @floatFromInt(book[chosen].steps.len));
    return s.stars(score);
}

fn drawServed(in: s.Input) void {
    bench();
    if (button(back, "< Book", in, false)) screen = .book;
    ui.middle("ORDER UP!", 640, 6, 49, ui.teal);
    ui.middle(book[chosen].title, 640, 57, 38, ui.ink);
    station.plating(step.plate, false);
    ui.stars(.init(640, 531), stars(), 31);
    var buf: [48]u8 = undefined;
    ui.middle(ui.format(&buf, "{d}% recipe score", .{percent(total / @as(f32, @floatFromInt(book[chosen].steps.len)))}), 640, 568, 26, ui.ink);
    fx.draw();
    if (button(.init(362, 640, 250, 52), "Cook again", in, false)) start(chosen);
    if (button(.init(637, 640, 280, 52), "Recipe book  >", in, true) or rl.isKeyPressed(.enter)) screen = .book;
}

test {
    _ = @import("playtest.zig");
}
