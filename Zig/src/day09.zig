const std = @import("std");

fn parse(gpa: std.mem.Allocator, input: []const u8) ![][]u8 {
    var grid_list: std.ArrayList([]u8) = .empty;
    var line_it = std.mem.tokenizeAny(u8, input, "\r\n");
    while (line_it.next()) |line| try grid_list.append(gpa, line);
    return grid_list.items;
}

fn deduce(grid: [][]u8) void {
    _ = grid; // autofix

}

pub fn part1(gpa: std.mem.Allocator, input: []const u8) !u64 {
    const grid = try parse(gpa, input);
    const height = grid.len;
    _ = height; // autofix
    const width = grid[0].len;
    _ = width; // autofix

    return 0;
}

// pub fn part2(gpa: std.mem.Allocator, input: []const u8) !u64 {
//     _ = gpa; // autofix
//     _ = input; // autofix
//
//     return 0;
// }

const example_small =
    \\F-7
    \\|#|
    \\L-J
;

const example_medium =
    \\...#..
    \\......
    \\F...F.
    \\L..7..
    \\......
    \\...#..
;

const example_large =
    \\..........
    \\.|.F..|...
    \\..|....-..
    \\...L.F-..J
    \\L...#...-.
    \\.....-...|
    \\..7#L..|..
    \\|.........
    \\..||..-.-.
    \\..........
;

test "part 1 example small" {
    const expected = 50104;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part1(arena.allocator(), example_small));
}

test "part 1 example medium" {
    const expected = 290521;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part1(arena.allocator(), example_medium));
}

test "part 1 example large" {
    const expected = 1853455;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part1(arena.allocator(), example_large));
}

// test "part 2 example" {
//     const expected = TODO;
//
//     var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
//     defer arena.deinit();
//     try std.testing.expectEqual(expected, try part2(arena.allocator(), example));
// }
