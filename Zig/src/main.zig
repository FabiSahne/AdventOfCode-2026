const std = @import("std");
const Io = std.Io;
const day = @import("day");
const config = @import("config");

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.gpa;

    const args = try init.minimal.args.toSlice(init.arena.allocator());
    if (args.len < 2) std.process.fatal("usage: {s} <input file>", .{args[0]});

    const raw = try Io.Dir.cwd().readFileAlloc(io, args[1], gpa, .unlimited);
    defer gpa.free(raw);
    const input = std.mem.trimEnd(u8, raw, "\r\n");

    var buf: [4096]u8 = undefined;
    var stdout: Io.File.Writer = .init(.stdout(), io, &buf);
    const out = &stdout.interface;

    try out.print(" == Day {d:0>2} ==\n", .{config.day});
    if (input.len == 0) try out.print("\n(input/day{d:0>2}.txt is empty)\n", .{config.day});

    if (@hasDecl(day, "part1")) try runPart(io, gpa, out, 1, day.part1, input);
    if (@hasDecl(day, "part2")) try runPart(io, gpa, out, 2, day.part2, input);
    try out.flush();
}

fn runPart(
    io: Io,
    gpa: std.mem.Allocator,
    out: *Io.Writer,
    comptime n: u8,
    comptime func: anytype,
    input: []const u8,
) !void {
    // Fresh arena per part: solutions can allocate freely without freeing.
    var arena: std.heap.ArenaAllocator = .init(gpa);
    defer arena.deinit();

    try out.print("\n=== Part {d} ===\n", .{n});
    try out.flush(); // show the header while a slow part is still running

    const start: Io.Timestamp = .now(io, .awake);
    const result = call(func, arena.allocator(), input);
    const elapsed = start.untilNow(io, .awake).toNanoseconds();

    var time_buf: [32]u8 = undefined;
    try out.print("Took:   {s}\n", .{formatDuration(&time_buf, @intCast(@max(elapsed, 0)))});

    const value = result catch |err| {
        try out.print("Error:  {t}\n", .{err});
        return;
    };
    const T = @TypeOf(value);
    if (comptime isString(T))
        try out.print("Result: {s}\n", .{value})
    else
        try out.print("Result: {any}\n", .{value});
}

/// Calls `func` as either `f(allocator, input)` or `f(input)`, and always
/// returns an error union so the caller can handle both fallible and
/// infallible solutions the same way.
fn call(comptime func: anytype, gpa: std.mem.Allocator, input: []const u8) Wrapped(@TypeOf(func)) {
    return switch (@typeInfo(@TypeOf(func)).@"fn".param_types.len) {
        1 => func(input),
        2 => func(gpa, input),
        else => @compileError("partN must take (input) or (allocator, input)"),
    };
}

fn Wrapped(comptime F: type) type {
    const R = @typeInfo(F).@"fn".return_type.?;
    return switch (@typeInfo(R)) {
        .error_union => R,
        else => anyerror!R,
    };
}

fn isString(comptime T: type) bool {
    return switch (@typeInfo(T)) {
        .pointer => |p| switch (p.size) {
            .slice => p.child == u8,
            .one => switch (@typeInfo(p.child)) {
                .array => |a| a.child == u8,
                else => false,
            },
            else => false,
        },
        else => false,
    };
}

/// Formats a duration with three significant digits: 812ns, 58.2μs, 1.23ms, 4.56s.
fn formatDuration(buf: []u8, ns: u64) []const u8 {
    const units = [_][]const u8{ "ns", "μs", "ms", "s" };

    // Round to three significant digits first, so 999.6μs becomes 1.00ms.
    var rounded = ns;
    const digits = countDigits(ns);
    if (digits > 3) {
        const p = std.math.pow(u64, 10, digits - 3);
        rounded = (ns + p / 2) / p * p;
    }

    const unit = @min((countDigits(rounded) - 1) / 3, units.len - 1);
    if (unit == 0) return std.fmt.bufPrint(buf, "{d}ns", .{rounded}) catch unreachable;

    const scale = std.math.pow(u64, 1000, unit);
    const whole = rounded / scale;
    const decimals = 3 -| countDigits(whole);
    if (decimals == 0) return std.fmt.bufPrint(buf, "{d}{s}", .{ whole, units[unit] }) catch unreachable;

    const frac = (rounded % scale) / (scale / std.math.pow(u64, 10, decimals));
    return switch (decimals) {
        1 => std.fmt.bufPrint(buf, "{d}.{d}{s}", .{ whole, frac, units[unit] }),
        else => std.fmt.bufPrint(buf, "{d}.{d:0>2}{s}", .{ whole, frac, units[unit] }),
    } catch unreachable;
}

fn countDigits(x: u64) u32 {
    var n: u32 = 1;
    var v = x;
    while (v >= 10) : (v /= 10) n += 1;
    return n;
}

test formatDuration {
    var buf: [32]u8 = undefined;
    // zig fmt: off
    const cases = .{
        .{ 0, "0ns" },               .{ 812, "812ns" },
        .{ 1_000, "1.00μs" },        .{ 58_234, "58.2μs" },
        .{ 999_600, "1.00ms" },      .{ 1_234_567, "1.23ms" },
        .{ 123_456_789, "123ms" },   .{ 4_560_000_000, "4.56s" },
        .{ 12_345_000_000, "12.3s" },
    };
    // zig fmt: on
    inline for (cases) |c| try std.testing.expectEqualStrings(c[1], formatDuration(&buf, c[0]));
}
