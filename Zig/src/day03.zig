const std = @import("std");

const Allocator = std.mem.Allocator;

const Grid = struct {
    grid: []const []const u8,

    fn init(gpa: Allocator, input: []const u8) !Grid {
        var grid_list: std.ArrayList([]const u8) = .empty;
        errdefer grid_list.deinit(gpa);

        var line_it = std.mem.tokenizeAny(u8, input, "\r\n");
        while (line_it.next()) |line| {
            try grid_list.append(gpa, line);
        }

        return .{ .grid = grid_list.items };
    }

    fn height(self: Grid) usize {
        return self.grid.len;
    }

    fn width(self: Grid) usize {
        return self.grid[0].len;
    }

    fn countGridAlignedSquaresWithTopLeftAt(self: Grid, x: usize, y: usize) u64 {
        if (y >= self.height() or x >= self.width() or self.grid[y][x] == '.')
            return 0;

        var count: u64 = 0;
        var delta: usize = 1;
        while (y + delta < self.height() and x + delta < self.width()) : (delta += 1) {
            if (self.grid[y][x + delta] == '#' and self.grid[y + delta][x] == '#' and self.grid[y + delta][x + delta] == '#')
                count += 1;
        }

        return count;
    }

    fn countRotatedSquaredWithTopAt(self: Grid, x: usize, y: usize) u64 {
        if (y >= self.height() or x >= self.width() or self.grid[y][x] == '.')
            return 0;

        var count: u64 = 0;
        var delta_y: usize = 1;
        while (y + delta_y < self.height()) : (delta_y += 1) {
            var delta_x: usize = 1;
            while (x + delta_x < self.width()) : (delta_x += 1) {
                if (self.fitsRotatedSquare(x, y, delta_x, delta_y) and self.grid[y + delta_y][x + delta_x] == '#' and self.grid[y + delta_y + delta_x][x + delta_x - delta_y] == '#' and self.grid[y + delta_x][x - delta_y] == '#')
                    count += 1;
            }
        }

        return count;
    }

    /// Checks if a square fits in the grid, based on the top corner and its delta to the right corner
    fn fitsRotatedSquare(self: Grid, top_x: usize, top_y: usize, delta_x: usize, delta_y: usize) bool {
        // zig fmt: off
        // could definitely be simplified, but I wanted to be explicit.
        return top_x < self.width() // top corner
            and top_y < self.height()
            and top_x + delta_x < self.width() // right corner
            and top_y + delta_y < self.height()
            and top_x + delta_x >= delta_y // bottom corner
            and top_y + delta_y + delta_x < self.height()
            and top_x >= delta_y // left corner
            and top_y + delta_x < self.height();
        // zig fmt: on
    }
};

pub fn part1(gpa: Allocator, input: []const u8) !u64 {
    const grid = try Grid.init(gpa, input);
    var total: u64 = 0;

    for (0..grid.height()) |y| {
        for (0..grid.width()) |x| {
            total += grid.countGridAlignedSquaresWithTopLeftAt(x, y);
        }
    }

    return total;
}

pub fn part2(gpa: std.mem.Allocator, input: []const u8) !u64 {
    const grid = try Grid.init(gpa, input);
    var total: u64 = 0;

    for (0..grid.height()) |y| {
        for (0..grid.width()) |x| {
            total += grid.countGridAlignedSquaresWithTopLeftAt(x, y) + grid.countRotatedSquaredWithTopAt(x, y);
        }
    }

    return total;
}

test "part 1 example 1" {
    const example =
        \\#...#
        \\.....
        \\.....
        \\.....
        \\#...#
    ;
    const expected = 1;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part1(arena.allocator(), example));
}

test "part 1 example 2" {
    const example =
        \\.#..#
        \\.....
        \\.....
        \\.#..#
        \\.....
    ;
    const expected = 1;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part1(arena.allocator(), example));
}

test "part 1 example 3" {
    const example =
        \\.....
        \\.....
        \\.##..
        \\.##..
        \\.....
    ;
    const expected = 1;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part1(arena.allocator(), example));
}

test "part 1 example 4" {
    const example =
        \\#.###
        \\.##.#
        \\##.##
        \\.#.#.
        \\.##.#
    ;
    const expected = 1;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part1(arena.allocator(), example));
}

test "part 1 example 5" {
    const example =
        \\#..#
        \\.##.
        \\.##.
        \\#..#
    ;
    const expected = 2;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part1(arena.allocator(), example));
}

test "part 1 example 6" {
    const example =
        \\#...#
        \\.....
        \\..#.#
        \\.....
        \\#.#.#
    ;
    const expected = 2;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part1(arena.allocator(), example));
}

test "part 1 example 7" {
    const example =
        \\#...#..
        \\.......
        \\..#...#
        \\.......
        \\#...#..
        \\.......
        \\..#...#
    ;
    const expected = 2;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part1(arena.allocator(), example));
}

test "part 1 example 8" {
    const example =
        \\.##..
        \\.##.#
        \\.....
        \\#.##.
        \\..##.
    ;
    const expected = 2;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part1(arena.allocator(), example));
}

test "part 1 example 9" {
    const example =
        \\#.#.#
        \\.....
        \\#.#.#
        \\.....
        \\#.#.#
    ;
    const expected = 5;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part1(arena.allocator(), example));
}

test "part 1 example 10" {
    const example =
        \\#####
        \\#####
        \\#####
        \\#####
        \\#####
    ;
    const expected = 30;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part1(arena.allocator(), example));
}

test "part 2 example 1" {
    const example =
        \\#...#
        \\.....
        \\.....
        \\.....
        \\#...#
    ;
    const expected = 1;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part2(arena.allocator(), example));
}

test "part 2 example 2" {
    const example =
        \\.#...
        \\....#
        \\.....
        \\#....
        \\...#.
    ;
    const expected = 1;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part2(arena.allocator(), example));
}

test "part 2 example 3" {
    const example =
        \\..#..
        \\.....
        \\#...#
        \\.....
        \\..#..
    ;
    const expected = 1;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part2(arena.allocator(), example));
}

test "part 2 example 4" {
    const example =
        \\....#..
        \\.......
        \\#......
        \\.......
        \\......#
        \\.......
        \\..#....
    ;
    const expected = 1;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part2(arena.allocator(), example));
}

test "part 2 example 5" {
    const example =
        \\#..#..#
        \\.......
        \\.......
        \\#..#..#
        \\.......
        \\.......
        \\#..#..#
    ;
    const expected = 6;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part2(arena.allocator(), example));
}

test "part 2 example 6" {
    const example =
        \\..#....
        \\....#..
        \\.#....#
        \\...#...
        \\#....#.
        \\..#....
        \\....#..
    ;
    const expected = 6;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part2(arena.allocator(), example));
}

test "part 2 example 7" {
    const example =
        \\#.###
        \\.##.#
        \\##.##
        \\.#.#.
        \\.##.#
    ;
    const expected = 5;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part2(arena.allocator(), example));
}

test "part 2 example 8" {
    const example =
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
    ;
    const expected = 196;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part2(arena.allocator(), example));
}
