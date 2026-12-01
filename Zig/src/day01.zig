const std = @import("std");

pub fn part1(input: []const u8) !u64 {
    var freq: [1000]u64 = @splat(0);
    var line_it = std.mem.tokenizeAny(u8, input, "\r\n");
    while (line_it.next()) |line| {
        const id = try std.fmt.parseInt(usize, line, 10);
        freq[id] += 1;
    }

    var largest: [3]usize = @splat(0);
    var largest_id: [3]u64 = @splat(0);
    for (freq, 0..) |f, i| {
        if (f > largest[0]) {
            largest[2] = largest[1];
            largest_id[2] = largest_id[1];
            largest[1] = largest[0];
            largest_id[1] = largest_id[0];
            largest[0] = f;
            largest_id[0] = i;
        } else if (f > largest[1]) {
            largest[2] = largest[1];
            largest_id[2] = largest_id[1];
            largest[1] = f;
            largest_id[1] = i;
        } else if (f > largest[2]) {
            largest[2] = f;
            largest_id[2] = i;
        }
    }

    return largest_id[0] * largest_id[1] * largest_id[2];
}

pub fn part2(input: []const u8) !u64 {
    var freq: [1000]u64 = @splat(0);
    var line_it = std.mem.tokenizeAny(u8, input, "\r\n");
    while (line_it.next()) |line| {
        const id = try std.fmt.parseInt(usize, line, 10);
        freq[id] += 1;
    }

    var smallest: [3]?usize = @splat(null);
    var smallest_id: [3]u64 = @splat(0);
    for (freq, 0..) |f, i| {
        if (f == 0)
            continue;

        if (smallest[0] == null or f < smallest[0].?) {
            smallest[2] = smallest[1];
            smallest_id[2] = smallest_id[1];
            smallest[1] = smallest[0];
            smallest_id[1] = smallest_id[0];
            smallest[0] = f;
            smallest_id[0] = i;
        } else if (smallest[1] == null or f < smallest[1].?) {
            smallest[2] = smallest[1];
            smallest_id[2] = smallest_id[1];
            smallest[1] = f;
            smallest_id[1] = i;
        } else if (smallest[2] == null or f < smallest[2].?) {
            smallest[2] = f;
            smallest_id[2] = i;
        }
    }

    return smallest_id[0] * smallest_id[1] * smallest_id[2];
}

const example =
    \\57
    \\57
    \\55
    \\57
    \\76
    \\78
    \\57
    \\45
    \\43
    \\78
    \\43
    \\76
    \\43
    \\78
    \\57
    \\45
    \\57
    \\76
    \\43
    \\43
    \\76
;

test "part 1 example" {
    const expected = 186276;
    try std.testing.expectEqual(expected, try part1(example));
}

test "part 2 example" {
    const expected = 193050;
    try std.testing.expectEqual(expected, try part2(example));
}
