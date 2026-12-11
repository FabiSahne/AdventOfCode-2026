const std = @import("std");

pub fn part1(input: []const u8) !i64 {
    var acc: i64 = 2026;
    var line_it = std.mem.tokenizeAny(u8, input, "\r\n");
    while (line_it.next()) |line| {
        var token_it = std.mem.tokenizeScalar(u8, line, ' ');
        std.debug.assert(std.mem.eql(u8, token_it.next().?, "acc"));
        std.debug.assert(std.mem.eql(u8, token_it.next().?, "="));
        const a = token_it.next().?;
        const instr = token_it.next().?;
        const b = token_it.next().?;

        if (token_it.next()) |@"if"| {
            std.debug.assert(std.mem.eql(u8, @"if", "if"));
            std.debug.assert(std.mem.eql(u8, token_it.next().?, "acc"));
            const cond = token_it.next().?;
            const amt = token_it.next().?;
            const amt_num = try std.fmt.parseInt(i64, amt, 10);
            if (cond[0] == '<' and acc >= amt_num) continue;
            if (cond[0] == '>' and acc <= amt_num) continue;
        }

        const a_num = if (std.mem.eql(u8, a, "acc")) acc else try std.fmt.parseInt(i64, a, 10);
        const b_num = if (std.mem.eql(u8, b, "acc")) acc else try std.fmt.parseInt(i64, b, 10);
        acc = if (instr[0] == '+') a_num + b_num else a_num - b_num;
    }

    return acc;
}

// pub fn part2(gpa: std.mem.Allocator, input: []const u8) ![]i64 {
//     _ = gpa; // autofix
//     _ = input; // autofix
//
//
//
//     return 0;
}

const example =
    \\acc = acc + 48 if acc < 460
    \\acc = 1538 - acc
    \\acc = 2109 - acc if acc > 1055
    \\acc = acc + 513
    \\acc = acc + -8 if acc > 1554
    \\acc = 3937 - acc
    \\acc = 4773 - acc if acc > 2385
    \\acc = acc + 1 if acc > 2380
    \\acc = 4765 - acc if acc < 2382
    \\acc = acc + -1 if acc < 2384
    \\acc = 4769 - acc if acc < 2385
    \\acc = acc + -359
;

test "part 1 example" {
    const expected = 3545;
    try std.testing.expectEqual(expected, try part1(example));
}

test "part 2 example" {
    const expected = [_]i64{ 412, 415, 416, 421, 422, 423, 424, 429, 430, 433, 438, 441, 442, 447, 448, 449, 450, 455, 456, 459, 460, 463, 464, 469, 470, 471, 472, 477, 478, 481, 486, 489, 490, 495, 496, 497, 498, 503, 504, 507 };

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part2(arena.allocator(), example));
}
