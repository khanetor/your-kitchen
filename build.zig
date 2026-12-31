const std = @import("std");
const builtin = @import("builtin");
const rlz = @import("raylib_zig");

pub fn build(b: *std.Build) !void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const raylib_dep = b.dependency("raylib_zig", .{ .target = target, .optimize = optimize });
    const raylib = raylib_dep.module("raylib");
    const raylib_artifact = raylib_dep.artifact("raylib");

    const mod = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{.{ .name = "raylib", .module = raylib }},
    });

    const run_step = b.step("run", "Run the game");

    if (target.result.os.tag == .emscripten) {
        const emsdk = rlz.emsdk;
        const wasm = b.addLibrary(.{ .name = "your-kitchen", .root_module = mod });
        const emcc = try emsdk.emccStep(b, &.{}, &.{ raylib_artifact, wasm }, .{
            .optimize = optimize,
            .flags = emsdk.emccDefaultFlags(b.allocator, .{ .optimize = optimize, .asyncify = false }),
            .settings = emsdk.emccDefaultSettings(b.allocator, .{ .optimize = optimize }),
            .shell_file_path = b.path("web/shell.html"),
            .install_dir = .{ .custom = "web" },
            .out_file_name = "index.html",
        });
        if (builtin.os.tag == .windows) {
            for (emcc.dependencies.items) |dep| {
                const run = dep.cast(std.Build.Step.Run) orelse continue;
                run.argv.items[0].lazy_path.lazy_path = try emsdk.path(b, "upstream/emscripten/emcc.bat");
            }
        }
        b.getInstallStep().dependOn(emcc);
        b.installFile("LICENSE", "web/LICENSE");
        b.installFile("src/assets/Baloo2-OFL.txt", "web/Baloo2-OFL.txt");

        const emrun = try emsdk.emrunStep(b, b.graph.path(.install_prefix, "web/index.html"), &.{});
        emrun.dependOn(emcc);
        run_step.dependOn(emrun);
        return;
    }

    const exe = b.addExecutable(.{ .name = "your-kitchen", .root_module = mod });
    b.installArtifact(exe);

    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());
    run_cmd.addPassthruArgs();
    run_step.dependOn(&run_cmd.step);

    const tests = b.addTest(.{ .root_module = mod });
    const test_step = b.step("test", "Run the tests, including an automatic play-through of every recipe");
    test_step.dependOn(&b.addRunArtifact(tests).step);
}
