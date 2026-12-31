const std = @import("std");
const builtin = @import("builtin");
const rl = @import("raylib");
const kitchen = @import("recipes.zig");
const s = @import("steps.zig");
const art = @import("art.zig");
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
var last_zoom: f32 = 0;
var muted = false;
var picked: ?kit.Tool = null;
var wrong: ?kit.Tool = null;
var wait: f32 = 0;

pub fn main() !void {
    rl.setConfigFlags(.{ .msaa_4x_hint = true, .window_resizable = !is_web, .window_highdpi = builtin.os.tag == .macos });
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

/// Matches the canvas to the pixels it covers, up to two per CSS pixel. Anything else looks blurry.
fn fitCanvas() void {
    const js = std.os.emscripten.emscripten_run_script_int;
    const w = js("Math.round(Module.canvas.clientWidth * Math.min(devicePixelRatio, 2))");
    const h = js("Math.round(Module.canvas.clientHeight * Math.min(devicePixelRatio, 2))");
    if (w > 0 and h > 0 and (w != rl.getScreenWidth() or h != rl.getScreenHeight())) rl.setWindowSize(w, h);
}

fn frame() callconv(.c) void {
    if (is_web) fitCanvas();
    const w: f32 = @floatFromInt(rl.getScreenWidth());
    const h: f32 = @floatFromInt(rl.getScreenHeight());
    if (w < 64 or h < 64) return;
    const zoom = @min(w / width, h / height);
    const offset = V.init((w - width * zoom) / 2, (h - height * zoom) / 2);
    // After a resize or a turn of the phone the old touch position means somewhere else.
    if (zoom != last_zoom) muted = true;
    last_zoom = zoom;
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
    rl.clearBackground(rgb(0x8fcb35));
    // On a Mac the window is measured in points, and each point covers several pixels.
    const density = @as(f32, @floatFromInt(rl.getRenderWidth())) / w;
    rl.beginMode2D(.{ .offset = offset.scale(density), .target = .init(0, 0), .rotation = 0, .zoom = zoom * density });
    defer rl.endMode2D();
    ui.view = .init(-offset.x / zoom, -offset.y / zoom, w / zoom, h / zoom);

    switch (screen) {
        .book => drawBook(input),
        .ready, .cooking, .scored => drawKitchen(input),
        .served => drawServed(input),
    }
}

fn readInput(offset: V, zoom: f32) s.Input {
    // raylib's own pressed and released also fire for a second finger while the first is still down.
    const touching = rl.isMouseButtonDown(.left);
    if (!touching) muted = false;
    const down = touching and !muted;
    defer was_down = down;
    return .{
        .pos = rl.getMousePosition().subtract(offset).scale(1 / zoom),
        .down = down,
        .pressed = down and !was_down,
        .released = !down and was_down and !muted,
    };
}

fn button(r: R, label: [:0]const u8, in: s.Input, color: rl.Color) bool {
    const hover = rl.checkCollisionPointRec(in.pos, r);
    ui.button(r, label, hover, color);
    return hover and in.pressed;
}

fn drawBook(in: s.Input) void {
    ui.grass();
    ui.header();
    art.push(.init(98, 92), 1.05, -12);
    art.outlined(4, art.hat, .{});
    art.pop();
    ui.bold("Your Kitchen", 176, 18, 76, ui.gold);
    const slogan = "Pick a recipe and get cooking!";
    ui.bold(slogan, 1226 - ui.width(slogan, 29), 46, 29, ui.white);

    const countries = std.enums.values(kitchen.Country);
    const kinds = std.enums.values(kitchen.Kind);
    var country_buf: [64]u8 = undefined;
    var kind_buf: [64]u8 = undefined;
    const country_label = if (country_filter == 0) "Country: All  >" else ui.format(&country_buf, "Country: {s}  >", .{countries[country_filter - 1].name()});
    const kind_label = if (kind_filter == 0) "Type: All  >" else ui.format(&kind_buf, "Type: {s}  >", .{kinds[kind_filter - 1].name()});
    if (button(.init(55, 152, 322, 50), country_label, in, ui.orange)) {
        country_filter = (country_filter + 1) % (countries.len + 1);
        page = 0;
    }
    if (button(.init(392, 152, 287, 50), kind_label, in, ui.orange)) {
        kind_filter = (kind_filter + 1) % (kinds.len + 1);
        page = 0;
    }
    if (country_filter != 0 or kind_filter != 0) {
        if (button(.init(696, 152, 135, 50), "Clear", in, ui.red)) {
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
    ui.bold(count_label, width - 55 - ui.width(count_label, 30), 160, 30, ui.white);
    if (n == 0) {
        ui.panel(.init(314, 353, 652, 136), ui.paper);
        ui.middle("No dishes match both filters.", 640, 372, 38, ui.ink);
        ui.middle("Try a different country or type.", 640, 423, 27, ui.muted);
        return;
    }

    const pages = (n + page_size - 1) / page_size;
    if (pages > 1) {
        if (button(.init(426, 650, 100, 45), "<", in, ui.green) or rl.isKeyPressed(.left)) page = (page + pages - 1) % pages;
        if (button(.init(754, 650, 100, 45), ">", in, ui.green) or rl.isKeyPressed(.right)) page = (page + 1) % pages;
        var buf: [48]u8 = undefined;
        ui.title(ui.format(&buf, "Page {d} / {d}", .{ page + 1, pages }), 640, 655, 30, ui.white);
    }
    for (filtered[page * page_size .. @min(n, (page + 1) * page_size)], 0..) |i, slot| {
        const x = 55 + @as(f32, @floatFromInt(slot % 3)) * 395;
        const y = 226 + @as(f32, @floatFromInt(slot / 3)) * 206;
        const r = R.init(x, y, 380, 192);
        const hover = rl.checkCollisionPointRec(in.pos, r);
        card(r, i, hover);
        if (hover and in.pressed) start(i);
    }
}

fn card(r: R, index: usize, hover: bool) void {
    const recipe = book[index];
    const y = r.y - @as(f32, if (hover) 5 else 0);
    ui.panel(.init(r.x, y, r.width, r.height), if (hover) .white else ui.paper);
    const palette = [_]rl.Color{ rgb(0x5cc2f2), rgb(0xffb52e), rgb(0xf0785a), rgb(0x9b7be8), rgb(0xffcf3a), rgb(0x6fcf8a), rgb(0xf58fb5), rgb(0x4fc7b4) };
    art.outlined(3, box, .{ r.x + 20, y + 21, 158, 148, 0.24, palette[@backingInt(recipe.kind)] });
    art.gloss(r.x + 27, y + 26, 144, 34, 0.22);
    const last = recipe.steps[recipe.steps.len - 1].step.plate;
    const drink = last.vessel == .glass;
    art.push(.init(r.x + 99, y + (if (drink) @as(f32, 98) else 94)), if (drink) 0.46 else 0.29, 0);
    station.dish(last.vessel, last.items, null);
    art.pop();

    ui.text(recipe.title, r.x + 194, y + 24, @min(31, 31 * 172 / ui.width(recipe.title, 31)), ui.ink);
    ui.text(recipe.country.name(), r.x + 194, y + 60, 24, rgb(0x137067));
    ui.text(recipe.kind.name(), r.x + 194, y + 87, 23, ui.muted);
    if (best[index] != 0) {
        ui.stars(.init(r.x + 235, y + 144), best[index], 17);
    } else {
        var buf: [24]u8 = undefined;
        ui.text(ui.format(&buf, "{d} steps", .{recipe.steps.len}), r.x + 194, y + 132, 23, ui.muted);
    }
    ui.button(.init(r.x + 304, y + 120, 54, 44), ">", hover, ui.green);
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

const back = R.init(34, 30, 150, 52);
const action = R.init(495, 650, 290, 52);

fn bench() void {
    ui.stones(120, 200);
    ui.planks(200, 607, rgb(0xcf8f4d));
    box(ui.view.x, 196, ui.view.width, 10, 0, rgb(0x7c4520));
    art.flat(ui.view.x, 206, ui.view.width, 12, rgb(0x2a0f06).fade(0.2));
}

fn drawKitchen(in: s.Input) void {
    const recipe = book[chosen];
    const choosing = screen == .ready;
    const hover = kit.Tool.at(in.pos);
    if (!choosing) bench() else kit.shelf(hover, if (wrong != null) kit.needed(step) else null);
    ui.header();
    ui.footer();
    if (choosing) drawShelf(in, hover) else station.draw(step, in, screen == .cooking);
    fx.draw();
    ui.title(recipe.title, 640, 9, 29, ui.gold);
    ui.title(recipe.steps[course].title, 640, 42, 48, ui.white);
    var buf: [40]u8 = undefined;
    ui.title(ui.format(&buf, "STEP {d} / {d}", .{ course + 1, recipe.steps.len }), 1125, 24, 29, ui.white);
    const finished = course + @intFromBool(screen == .scored);
    ui.bar(.init(1040, 68, 170, 18), @as(f32, @floatFromInt(finished)) / @as(f32, @floatFromInt(recipe.steps.len)), ui.green);
    if (button(back, "< Book", in, ui.red)) {
        screen = .book;
        return;
    }

    if (screen == .cooking) {
        ui.panel(.init(180, 626, 920, 78), ui.paper);
        ui.middle(station.hint(step), 640, 649, 31, ui.ink);
        return;
    }
    if (choosing) return;

    const score = step.score().?;
    ui.middle(ui.format(&buf, "{s}   ·   {d}%", .{ if (score >= 0.9) "Great work!" else if (score >= 0.6) "Nicely done!" else "Room to improve!", percent(score) }), 640, 614, 31, if (score >= 0.6) rgb(0xc8ff6a) else ui.gold);
    const final = course + 1 == recipe.steps.len;
    if (wait <= 0 and (button(action, if (final) "Serve it!  >" else "Next step  >", in, ui.green) or rl.isKeyPressed(.enter))) {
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
fn drawShelf(in: s.Input, hover: ?kit.Tool) void {
    const tool = kit.needed(step);

    var buf: [80]u8 = undefined;
    const message = if (wrong) |other|
        ui.format(&buf, "That's the {s}. You need the {s}.", .{ other.name(), tool.name() })
    else
        ui.format(&buf, "Use the {s}", .{tool.name()});
    ui.panel(.init(200, 618, 880, 94), ui.paper);
    ui.middle(message, 640, 631, 37, ui.ink);
    ui.middle(station.hint(step), 640, 670, 26, ui.muted);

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
    const spin: f32 = @floatCast(rl.getTime() * 0.25);
    for (0..14) |i| {
        const a = spin + @as(f32, @floatFromInt(i)) * std.math.tau / 14.0;
        const from = s.center;
        art.solid(&.{ from, from.add(.init(@cos(a) * 1500, @sin(a) * 1500)), from.add(.init(@cos(a + 0.22) * 1500, @sin(a + 0.22) * 1500)) }, rgb(0xfff0a0).fade(0.3));
    }
    ui.header();
    ui.footer();
    if (button(back, "< Book", in, ui.red)) screen = .book;
    ui.title("Order Up!", 640, 4, 58, ui.gold);
    ui.title(book[chosen].title, 640, 66, 38, ui.white);
    station.served(step.plate);
    ui.stars(.init(640, 535), stars(), 38);
    var buf: [48]u8 = undefined;
    ui.title(ui.format(&buf, "{d}% recipe score", .{percent(total / @as(f32, @floatFromInt(book[chosen].steps.len)))}), 640, 612, 28, ui.white);
    fx.draw();
    if (button(.init(362, 650, 250, 52), "Cook again", in, ui.orange)) start(chosen);
    if (button(.init(637, 650, 280, 52), "Recipe book  >", in, ui.green) or rl.isKeyPressed(.enter)) screen = .book;
}

test {
    _ = @import("playtest.zig");
}
