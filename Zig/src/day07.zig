const std = @import("std");

const Coord = struct {
    x: i64,
    y: i64,

    fn fromString(str: []const u8) !Coord {
        const left, const right = std.mem.cutScalar(u8, str, ',') orelse return error.CommaExpected;
        return .{
            .x = try std.fmt.parseInt(i64, left, 10),
            .y = try std.fmt.parseInt(i64, right, 10),
        };
    }

    fn add(self: Coord, rhs: Coord) Coord {
        return .{ .x = self.x + rhs.x, .y = self.y + rhs.y };
    }

    fn between(a: Coord, b: Coord) Coord {
        // return .{ .x = (a.x + b.x) / 2, .y = (a.y + b.y) / 2 };
        return .{ .x = @divTrunc(a.x + b.x, 2), .y = @divTrunc(a.y + b.y, 2) };
    }
};

const Instruction = union(enum) {
    absolut: Coord,
    relative: struct { pos: Coord, from: []const u8 },
    between: struct { []const u8, []const u8 },
};

const Map = std.array_hash_map.String(Instruction);

fn between(map: Map, a: []const u8, b: []const u8) Coord {
    const coord_a = find(map, a);
    const coord_b = find(map, b);
    return Coord.between(coord_a, coord_b);
}

fn relative(map: Map, pos: Coord, from: []const u8) Coord {
    const instr = map.get(from) orelse @panic("Key not in map");
    switch (instr) {
        .absolut => |c| return Coord.add(pos, c),
        .relative => |rel| return Coord.add(pos, relative(map, rel.pos, rel.from)),
        .between => |bet| return Coord.add(pos, between(map, bet.@"0", bet.@"1")),
    }
}

fn find(map: Map, key: []const u8) Coord {
    const instr = map.get(key) orelse @panic("Key not in map");
    switch (instr) {
        .absolut => |c| return c,
        .relative => |rel| return relative(map, rel.pos, rel.from),
        .between => |bet| return between(map, bet.@"0", bet.@"1"),
    }
}

pub fn part1(gpa: std.mem.Allocator, input: []const u8) !struct { i64, i64 } {
    var line_it = std.mem.tokenizeAny(u8, input, "\r\n");
    var map: Map = .empty;
    while (line_it.next()) |line| {
        var token_it = std.mem.tokenizeScalar(u8, line, ' ');
        const key = token_it.next() orelse return error.ExpectedKey;
        std.debug.assert(std.mem.eql(u8, token_it.next().?, "is"));
        const defInst = token_it.next().?;
        if (std.mem.eql(u8, defInst, "between")) {
            const a = token_it.next().?;
            std.debug.assert(std.mem.eql(u8, token_it.next().?, "and"));
            const b = token_it.next().?;
            try map.put(gpa, key, .{ .between = .{ a, b } });
        } else if (std.mem.eql(u8, defInst, "at")) {
            const coord = try Coord.fromString(token_it.next().?);
            try map.put(gpa, key, .{ .absolut = coord });
        } else {
            const pos = try Coord.fromString(defInst);
            std.debug.assert(std.mem.eql(u8, token_it.next().?, "from"));
            const from = token_it.next().?;
            try map.put(gpa, key, .{ .relative = .{ .pos = pos, .from = from } });
        }
    }

    const shovel = find(map, "SHOVEL");

    return .{ shovel.x, shovel.y };
}

// pub fn part2(gpa: std.mem.Allocator, input: []const u8) !u64 {
//     _ = gpa; // autofix
//     _ = input; // autofix

//     return 0;
// }

const example =
    \\A is at 10606,13707
    \\B is +17,-161 from A
    \\C is -91,+60 from D
    \\E is at 10379,13888
    \\G is +0,-0 from H
    \\SHOVEL is between F and C
    \\F is at 9960,13817
    \\D is between E and B
;

test "part 1 example" {
    const expected = .{ 10185, 13797 };

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part1(arena.allocator(), example));
}

// test "part 2 example" {
//     const expected = TODO;
//
//     var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
//     defer arena.deinit();
//     try std.testing.expectEqual(expected, try part2(arena.allocator(), example));
// }
