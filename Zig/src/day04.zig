const std = @import("std");

fn countNeededInstructions(input: []const u8, buf: []u8) u64 {
    outer: for (1..input.len + 1) |l| {
        const repeat = buf[0..l];
        @memset(repeat, '?');

        var chunk_it = std.mem.window(u8, input, l, l);
        while (chunk_it.next()) |chunk| {
            char: for (chunk, repeat[0..chunk.len]) |c, *r| {
                if (c == '?') continue :char;

                if (c != r.*) {
                    if (r.* == '?') {
                        r.* = c;
                    } else {
                        continue :outer;
                    }
                }
            }
        }
        return l;
    }

    unreachable; // worst case returns input.len
}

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
