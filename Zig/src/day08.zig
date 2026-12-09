const std = @import("std");

fn extend(gpa: std.mem.Allocator, str: []const u8, n: usize) ![]u8 {
    const to_copy = try gpa.alloc(u8, n);
    @memcpy(to_copy, str[n - 1 .. n + n - 1]);
    std.mem.reverse(u8, to_copy);
    return try std.mem.concat(gpa, u8, &.{ str, to_copy });
}

fn parse(input: []const u8) !struct { []const u8, usize, usize } {
    var line_it = std.mem.tokenizeAny(u8, input, "\r\n");
    const seed_line = line_it.next().?;
    const start_line = line_it.next().?;
    const length_line = line_it.next().?;

    _, const seed = std.mem.cut(u8, seed_line, ": ").?;
    _, const start_str = std.mem.cut(u8, start_line, ": ").?;
    _, const length_str = std.mem.cut(u8, length_line, ": ").?;

    const start = try std.fmt.parseInt(usize, start_str, 10);
    const length = try std.fmt.parseInt(usize, length_str, 10);

    return .{ seed, start, length };
}

pub fn part1(gpa: std.mem.Allocator, input: []const u8) ![]const u8 {
    const seed, const start, const length = try parse(input);

    var password = seed;
    var n: usize = 1;

    while (password.len < start + length) : (n += 1) {
        password = try extend(gpa, password, n);
    }

    return password[start - 1 .. start + length - 1];
}

// pub fn part2(gpa: std.mem.Allocator, input: []const u8) ![]const u8 {
//     _ = input; // autofix
//     _ = gpa; // autofix
//
//     return "";
// }

const example =
    \\Seed: abcde
    \\Password start: 60
    \\Password length: 8
;

test "part 1 example" {
    const expected = "dceacbed";

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqualStrings(expected, try part1(arena.allocator(), example));
}

// test "part 2 example" {
//     const expected = "edebcaac";
//
//     var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
//     defer arena.deinit();
//     try std.testing.expectEqualStrings(expected, try part2(arena.allocator(), example));
// }
