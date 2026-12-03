const std = @import("std");
const zlinter = @import("zlinter");

/// Copied to src/dayNN.zig the first time you run a day that doesn't exist yet.
const day_template =
    \\const std = @import("std");
    \\
    \\pub fn part1(gpa: std.mem.Allocator, input: []const u8) !u64 {
    \\    _ = gpa; // autofix
    \\    _ = input; // autofix
    \\
    \\    return 0;
    \\}
    \\
    \\// pub fn part2(gpa: std.mem.Allocator, input: []const u8) !u64 {
    \\//     _ = gpa; // autofix
    \\//     _ = input; // autofix
    \\
    \\//     return 0;
    \\// }
    \\
    \\const example =
    \\    \\
    \\;
    \\
    \\test "part 1 example" {
    \\    const expected = TODO;
    \\
    \\    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    \\    defer arena.deinit();
    \\    try std.testing.expectEqual(expected, try part1(arena.allocator(), example));
    \\}
    \\
    \\// test "part 2 example" {
    \\//     const expected = TODO;
    \\//
    \\//     var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    \\//     defer arena.deinit();
    \\//     try std.testing.expectEqual(expected, try part2(arena.allocator(), example));
    \\// }
    \\
;

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    // Default to ReleaseFast so timings are meaningful; override with -Doptimize=debug.
    const optimize = b.option(
        std.lang.Optimize,
        "optimize",
        "Optimization mode (default: fast)",
    ) orelse .fast;

    const run_step = b.step("run", "Run the solution for -Dday=N (default step)");
    const test_step = b.step("test", "Run the tests in the file for -Dday=N");
    const lint_step = b.step("lint", "Lint source code for -Dday=N");
    b.default_step = run_step;

    const day = b.option(u8, "day", "Advent of Code day (1-25)") orelse {
        const fail = b.addFail("missing day: use `zig build -Dday=N`");
        run_step.dependOn(&fail.step);
        test_step.dependOn(&fail.step);
        lint_step.dependOn(&fail.step);
        return;
    };
    if (day < 1 or day > 25) {
        const fail = b.addFail("-Dday must be between 1 and 25");
        run_step.dependOn(&fail.step);
        test_step.dependOn(&fail.step);
        lint_step.dependOn(&fail.step);
        return;
    }

    const src_path = b.fmt("src/day{d:0>2}.zig", .{day});
    const input_path = b.fmt("../input/day{d:0>2}.txt", .{day});
    scaffold(b, src_path, day_template);
    scaffold(b, input_path, "");
    // Re-run this configure logic (and thus the scaffolding) whenever a file
    // in src/ or input/ is created or deleted, without re-running on every edit.
    b.dependOnDirectoryMetadata(b.path("src"));
    b.dependOnDirectoryMetadata(b.path("../input"));

    const options = b.addOptions();
    options.addOption(u8, "day", day);

    const day_mod = b.createModule(.{
        .root_source_file = b.path(src_path),
        .target = target,
        .optimize = optimize,
    });

    const exe = b.addExecutable(.{
        .name = b.fmt("day{d:0>2}", .{day}),
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{
                .{ .name = "day", .module = day_mod },
                .{ .name = "config", .module = options.createModule() },
            },
        }),
    });

    const run = b.addRunArtifact(exe);
    run.addFileArg(b.path(input_path));
    run_step.dependOn(&run.step);

    const tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path(src_path),
            .target = target,
            .optimize = .debug,
        }),
    });
    test_step.dependOn(&b.addRunArtifact(tests).step);

    lint_step.dependOn(step: {
        var builder = zlinter.builder(b, .{});
        builder.addPaths(.{ .include_files = &.{b.path(src_path)} });
        inline for (@typeInfo(zlinter.BuiltinLintRule).@"enum".field_values) |val| {
            builder.addRule(.{ .builtin = @fromBackingInt(@intCast(val)) }, .{});
        }
        break :step builder.build();
    });
}

/// Creates `sub_path` (relative to the project root) with `contents` if it doesn't exist yet.
fn scaffold(b: *std.Build, sub_path: []const u8, contents: []const u8) void {
    const io = b.graph.io;
    const root = b.root.root_dir.handle;
    const full_path = b.pathJoin(&.{ b.root.sub_path, sub_path });
    root.access(io, full_path, .{}) catch |err| switch (err) {
        error.FileNotFound => {
            if (std.fs.path.dirname(full_path)) |dir| {
                root.createDirPath(io, dir) catch |e|
                    std.process.fatal("could not create {s}: {t}", .{ dir, e });
            }
            root.writeFile(io, .{ .sub_path = full_path, .data = contents }) catch |e|
                std.process.fatal("could not create {s}: {t}", .{ sub_path, e });
            std.debug.print("created {s}\n", .{sub_path});
        },
        else => std.process.fatal("could not access {s}: {t}", .{ sub_path, err }),
    };
}
