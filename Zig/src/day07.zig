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

    fn scale(self: Coord, k: i64) Coord {
        return .{ .x = self.x * k, .y = self.y * k };
    }
};

const Instruction = union(enum) {
    absolut: Coord,
    relative: struct { pos: Coord, from: []const u8 },
    between: struct { []const u8, []const u8 },
};

const Entry = struct { name: []const u8, instr: Instruction };

const Map = std.array_hash_map.String(Instruction);
const Terms = std.array_hash_map.String(i64);

const Row = struct {
    terms: Terms = .empty,
    c: Coord = .{ .x = 0, .y = 0 },

    fn addTerm(self: *Row, gpa: std.mem.Allocator, name: []const u8, k: i64) !void {
        const gop = try self.terms.getOrPut(gpa, name);
        if (!gop.found_existing) gop.value_ptr.* = 0;
        gop.value_ptr.* += k;
        if (gop.value_ptr.* == 0) _ = self.terms.swapRemove(name);
    }

    fn fromIntruction(gpa: std.mem.Allocator, name: []const u8, instr: Instruction) !Row {
        var row: Row = .{};
        switch (instr) {
            .absolut => |pos| {
                try row.addTerm(gpa, name, 1);
                row.c = pos.scale(-1);
            },
            .relative => |rel| {
                try row.addTerm(gpa, name, 1);
                try row.addTerm(gpa, rel.from, -1);
                row.c = rel.pos.scale(-1);
            },
            .between => |bet| {
                try row.addTerm(gpa, name, 2);
                try row.addTerm(gpa, bet[0], -1);
                try row.addTerm(gpa, bet[1], -1);
            },
        }
        return row;
    }

    fn combine(self: *Row, gpa: std.mem.Allocator, a: i64, b: i64, other: Row) !void {
        for (self.terms.values()) |*k| k.* *= a;
        self.c = self.c.scale(a).add(other.c.scale(b));
        var it = other.terms.iterator();
        while (it.next()) |e| try self.addTerm(gpa, e.key_ptr.*, b * e.value_ptr.*);
        self.normalize();
    }

    fn normalize(self: *Row) void {
        var g = gcd(@abs(self.c.x), @abs(self.c.y));
        for (self.terms.values()) |k| g = gcd(g, @abs(k));
        if (g <= 1) return;
        const d: i64 = @intCast(g);
        for (self.terms.values()) |*k| k.* = @divExact(k.*, d);
        self.c = .{ .x = @divExact(self.c.x, d), .y = @divExact(self.c.y, d) };
    }
};

fn gcd(a: u64, b: u64) u64 {
    var x = a;
    var y = b;
    while (y != 0) {
        const t = x % y;
        x = y;
        y = t;
    }
    return x;
}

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
        .between => |bet| return Coord.add(pos, between(map, bet[0], bet[1])),
    }
}

fn find(map: Map, key: []const u8) Coord {
    const instr = map.get(key) orelse @panic("Key not in map");
    switch (instr) {
        .absolut => |c| return c,
        .relative => |rel| return relative(map, rel.pos, rel.from),
        .between => |bet| return between(map, bet[0], bet[1]),
    }
}

fn parseLine(line: []const u8) !Entry {
    var token_it = std.mem.tokenizeScalar(u8, line, ' ');
    const key = token_it.next() orelse return error.ExpectedKey;
    std.debug.assert(std.mem.eql(u8, token_it.next().?, "is"));
    const defInst = token_it.next().?;
    if (std.mem.eql(u8, defInst, "between")) {
        const a = token_it.next().?;
        std.debug.assert(std.mem.eql(u8, token_it.next().?, "and"));
        const b = token_it.next().?;
        return .{ .name = key, .instr = .{ .between = .{ a, b } } };
    } else if (std.mem.eql(u8, defInst, "at")) {
        const coord = try Coord.fromString(token_it.next().?);
        return .{ .name = key, .instr = .{ .absolut = coord } };
    } else {
        const pos = try Coord.fromString(defInst);
        std.debug.assert(std.mem.eql(u8, token_it.next().?, "from"));
        const from = token_it.next().?;
        return .{ .name = key, .instr = .{ .relative = .{ .pos = pos, .from = from } } };
    }
}

fn parseMap(gpa: std.mem.Allocator, input: []const u8) !Map {
    var line_it = std.mem.tokenizeAny(u8, input, "\r\n");
    var map: Map = .empty;
    while (line_it.next()) |line| {
        const entry = try parseLine(line);
        try map.put(gpa, entry.name, entry.instr);
    }

    return map;
}

pub fn part1(gpa: std.mem.Allocator, input: []const u8) !struct { i64, i64 } {
    const map = try parseMap(gpa, input);
    const shovel = find(map, "SHOVEL");
    return .{ shovel.x, shovel.y };
}

pub fn part2(gpa: std.mem.Allocator, input: []const u8) !struct { i64, i64 } {
    var defs: std.array_hash_map.String(Row) = .empty;

    var line_it = std.mem.tokenizeAny(u8, input, "\r\n");
    while (line_it.next()) |line| {
        const entry = try parseLine(line);
        var row = try Row.fromIntruction(gpa, entry.name, entry.instr);

        for (defs.keys(), defs.values()) |v, def| {
            if (row.terms.get(v)) |q| try row.combine(gpa, def.terms.get(v).?, -q, def);
        }

        if (row.terms.count() == 0) {
            std.debug.assert(row.c.x == 0 and row.c.y == 0);
            continue;
        }

        const v = row.terms.keys()[0];
        const p = row.terms.values()[0];
        for (defs.values()) |*def| {
            if (def.terms.get(v)) |q| try def.combine(gpa, p, -q, row);
        }

        try defs.put(gpa, v, row);
    }

    const target = if (@import("builtin").is_test) "SHOVEL" else "X";

    const def = defs.get(target) orelse return error.KeyNotInDefs;
    if (def.terms.count() != 1) return error.Underdetermined;
    const p = def.terms.get(target).?;
    return .{ @divExact(-def.c.x, p), @divExact(-def.c.y, p) };
}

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

test "part 2 example" {
    const expected = .{ 10185, 13797 };

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part2(arena.allocator(), example));
}
