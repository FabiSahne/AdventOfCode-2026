const std = @import("std");

const Entry = struct { freq: usize, id: u64 };

fn topKIdProduct(
    comptime k: usize,
    freq: []const u64,
    comptime better: fn (void, usize, usize) bool,
) u64 {
    var top: [k]?Entry = @splat(null);

    for (freq, 0..) |f, i| {
        if (f == 0)
            continue;

        const pos = for (top, 0..) |slot, p| {
            if (slot == null or better({}, f, slot.?.freq)) break p;
        } else continue;

        var j: usize = k - 1;
        while (j > pos) : (j -= 1) top[j] = top[j - 1];
        top[pos] = .{ .freq = f, .id = i };
    }

    var product: u64 = 1;
    for (top) |t| product *= if (t) |x| x.id else 0;
    return product;
}

fn inputToFrequencyTable(input: []const u8) ![1000]u64 {
    var freq: [1000]u64 = @splat(0);
    var line_it = std.mem.tokenizeAny(u8, input, "\r\n");
    while (line_it.next()) |line| {
        const id = try std.fmt.parseInt(usize, line, 10);
        freq[id] += 1;
    }
    return freq;
}

pub fn part1(input: []const u8) !u64 {
    const freq = try inputToFrequencyTable(input);
    return topKIdProduct(3, &freq, std.sort.desc(usize));
}

pub fn part2(input: []const u8) !u64 {
    const freq = try inputToFrequencyTable(input);
    return topKIdProduct(3, &freq, std.sort.asc(usize));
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
