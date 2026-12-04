const std = @import("std");

pub fn part1(input: []const u8) u64 {
    var total: u64 = 0;
    var buf: [10]u8 = undefined;

    var line_it = std.mem.tokenizeAny(u8, input, "\r\n");
    while (line_it.next()) |line| {
        total += countNeededInstructions(line, &buf);
    }

    return total;
}

pub fn part2(gpa: std.mem.Allocator, input: []const u8) !u64 {
    var out: std.ArrayList(u8) = try .initCapacity(gpa, input.len);
    defer out.deinit(gpa);

    var line_it = std.mem.tokenizeAny(u8, input, "\r\n");
    while (line_it.next()) |line| out.appendSliceAssumeCapacity(line);

    const input_single_line = out.items;
    const buf = try gpa.alloc(u8, input_single_line.len);
    defer gpa.free(buf);

    return countNeededInstructions(input_single_line, buf);
}

fn countNeededInstructions(input: []const u8, buf: []u8) u64 {
    for (1..input.len + 1) |len| {
        if (fits(input, len, buf)) return len;
    }
    unreachable; // worst case returns input.len
}

fn unify(slot: u8, c: u8) error{Conflict}!u8 {
    if (c == '?') return slot;
    if (slot == '?') return c;
    if (slot == c) return slot;
    return error.Conflict;
}

fn fits(input: []const u8, len: usize, buf: []u8) bool {
    const repeat = buf[0..len];
    @memset(repeat, '?');

    var chunk_it = std.mem.window(u8, input, len, len);
    while (chunk_it.next()) |chunk| {
        for (chunk, repeat[0..chunk.len]) |c, *r| {
            r.* = unify(r.*, c) catch return false;
        }
    }
    return true;
}

test "part 1 example" {
    const example =
        \\rgbrgbrgbr
        \\?rv
        \\o??v???y
        \\??bg?v??
        \\??b?????
        \\???
    ;
    const expected = 16;
    try std.testing.expectEqual(expected, part1(example));
}

test "part 2 example" {
    const example =
        \\rro??
        \\?g
        \\?g???
        \\??r?????
        \\??g?
        \\??
        \\yy?v?o
        \\???v
        \\b?g??
        \\?y??v?or
        \\????r?o
        \\??
        \\?????
        \\?r??v?r
    ;
    const expected = 16;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part2(arena.allocator(), example));
}
