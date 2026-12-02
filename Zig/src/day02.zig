const std = @import("std");
const waypoints = "roygbv";

pub fn part1(input: []const u8) !usize {
    var current: usize = 0;
    var total: usize = 0;

    for (input) |w| {
        const i = std.mem.findScalar(u8, waypoints, w).?;
        if (i > current) {
            total += i - current;
        } else {
            total += (waypoints.len - current) + i;
        }
        current = i;
    }

    return total;
}

pub fn part2(input: []const u8) !u64 {
    const len = waypoints.len;

    var freq: [len]u64 = @splat(0); // [r, o, y, g, b, v] count
    for (input) |w| {
        freq[std.mem.findScalar(u8, waypoints, w).?] += 1;
    }

    var total = freq[0] * len;
    var last_i: usize = 0;
    var i: usize = len - 1;
    while (i > 0) : (i -= 1) {
        if (freq[i] == 0)
            continue;

        total += if (last_i == 0) i else len - (last_i - i);
        total += (freq[i] - 1) * len;
        last_i = i;
    }

    return total;
}

test "part 1 example 1" {
    const expected = 16;
    const example = "obbvb";
    try std.testing.expectEqual(expected, try part1(example));
}

test "part 1 example 2" {
    const expected = 11;
    const example = "roygbv";
    try std.testing.expectEqual(expected, try part1(example));
}

test "part 1 example 3" {
    const expected = 30;
    const example = "vbgyor";
    try std.testing.expectEqual(expected, try part1(example));
}

test "part 1 example 4" {
    const expected = 35;
    const example = "vvvvvv";
    try std.testing.expectEqual(expected, try part1(example));
}

test "part 2 example 1" {
    const expected = 32;
    const example = "rybryb";
    try std.testing.expectEqual(expected, try part2(example));
}

test "part 2 example 2" {
    const expected = 33;
    const example = "vrvbvg";
    try std.testing.expectEqual(expected, try part2(example));
}

test "part 2 example 3" {
    const expected = 55;
    const example = "groovyyoyo";
    try std.testing.expectEqual(expected, try part2(example));
}

test "part 2 example 4" {
    const expected = 103;
    const example = "roygbvroygbvroygbv";
    try std.testing.expectEqual(expected, try part2(example));
}
