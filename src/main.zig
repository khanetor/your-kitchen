const std = @import("std");
const rl = @import("raylib");
const builtin = @import("builtin");

pub fn main() !void {
    rl.setConfigFlags(.{ .msaa_4x_hint = true, .window_highdpi = true });
    rl.initWindow(1280, 720, "Your Kitchen");
    defer rl.closeWindow();
    if (builtin.os.tag == .emscripten) {
        std.os.emscripten.emscripten_set_main_loop(&frame, 0, 1);
    } else while (!rl.windowShouldClose()) frame();
}

fn frame() callconv(.c) void {
    rl.beginDrawing();
    defer rl.endDrawing();
    rl.clearBackground(.orange);
    rl.drawCircleV(.{ .x = 300, .y = 300 }, 100, .white);
}
