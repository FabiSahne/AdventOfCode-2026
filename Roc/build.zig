const std = @import("std");

const platform = "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst";

const day_template =
    \\app [main!] { pf: platform "
++ platform ++
    \\" }
    \\
    \\import Aoc
    \\
    \\main! = |args| {
    \\    input = Aoc.input!(args, {{DAY}})?
    \\    Aoc.part!(1, part1, input)?
    \\    # Aoc.part!(2, part2, input)?
    \\    Ok({})
    \\}
    \\
    \\part1: Str -> Try(U64, _)
    \\part1 = |_input| {
    \\    Ok(0)
    \\}
    \\
    \\# part2: Str -> Try(U64, _)
    \\# part2 = |_input| {
    \\#     Ok(0)
    \\# }
    \\
    \\example =
    \\    \\
    \\
    \\expect part1(example) == Ok(0) # TODO: the example answer
    \\
    \\# expect part2(example) == Ok(TODO)
    \\
;

const Opt = enum { dev, interpreter, speed, size };

pub fn build(b: *std.Build) void {
    const run_step = b.step("run", "Run the solution for -Dday=N (default step)");
    const test_step = b.step("test", "Run the expects for -Dday=N");
    b.default_step = run_step;

    const opt = b.option(Opt, "opt", "roc --opt mode for running (default: speed)") orelse .speed;
    const roc = b.option([]const u8, "roc", "Path to the roc executable (default: roc from $PATH)") orelse "roc";

    const day = b.option(u8, "day", "Advent of Code day (1-12)") orelse {
        const fail = b.addFail("missing day: use `zig build -Dday=n`");
        run_step.dependOn(&fail.step);
        test_step.dependOn(&fail.step);
        return;
    };
    if (day < 1 or day > 12) {
        const fail = b.addFail("-dDay must be between 1 and 12");
        run_step.dependOn(&fail.step);
        test_step.dependOn(&fail.step);
        return;
    }

    const src_path = b.fmt("src/day{d:0>2}.roc", .{day});
    const input_path = b.fmt("../input/day{d:0>2}.txt", .{day});
    const with_day = std.mem.replaceOwned(u8, b.allocator, day_template, "{{DAY}}", b.fmt("{d}", .{day})) catch @panic("OOM");
    const source = std.mem.replaceOwned(u8, b.allocator, with_day, "\n    ", "\n\t") catch @panic("OOM");
    scaffold(b, src_path, source);
    scaffold(b, input_path, "");

    b.dependOnDirectoryMetadata(b.path("src"));
    b.dependOnDirectoryMetadata(b.path("../input"));

    const run = b.addSystemCommand(&.{ roc, "--no-color", b.fmt("--opt={t}", .{opt}) });
    run.addFileArg(b.path(src_path));
    run.addFileArg(b.path(input_path));
    run.stdio = .inherit;
    run_step.dependOn(&run.step);

    const tests = b.addSystemCommand(&.{ roc, "test" });
    tests.addFileArg(b.path(src_path));
    tests.stdio = .inherit;
    test_step.dependOn(&tests.step);
}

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
