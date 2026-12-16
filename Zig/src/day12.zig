const std = @import("std");
const Allocator = std.mem.Allocator;

const Door = enum(u2) {
    north,
    east,
    south,
    west,

    const all = std.enums.values(Door);

    fn opposite(self: Door) Door {
        return @fromBackingInt(@intCast(@backingInt(self) +% 2));
    }
};

const Coord = struct {
    x: usize,
    y: usize,

    /// The middle cell on the given side of a square grid.
    fn atDoor(door: Door, side_len: usize) Coord {
        const mid = side_len / 2;
        const last = side_len - 1;
        return switch (door) {
            .north => .{ .x = mid, .y = 0 },
            .east => .{ .x = last, .y = mid },
            .south => .{ .x = mid, .y = last },
            .west => .{ .x = 0, .y = mid },
        };
    }

    /// The beighboring cell in that direction, or null outside the grid.
    fn step(self: Coord, dir: Door, side_len: usize) ?Coord {
        const next: Coord = switch (dir) {
            .north => .{ .x = self.x, .y = self.y -% 1 },
            .east => .{ .x = self.x + 1, .y = self.y },
            .south => .{ .x = self.x, .y = self.y + 1 },
            .west => .{ .x = self.x -% 1, .y = self.y },
        };
        return if (next.x < side_len and next.y < side_len) next else null;
    }
};

/// Cost to each dorr that can be reached.
const Costs = std.EnumMap(Door, u64);

/// For every room type: the cost from each of its doors.
const Level = std.array_hash_map.Auto(u8, std.EnumArray(Door, Costs));

const Position = struct { room: Coord, door: Door };
const State = struct {
    dist: u64,
    pos: Position,

    fn order(_: void, a: State, b: State) std.math.Order {
        return std.math.order(a.dist, b.dist);
    }
};

const Room = struct {
    key: u8,
    recursive: []const []const u8,
    mundane: []const []const u8,
    side_len: usize,

    fn init(gpa: Allocator, input: []const u8) !Room {
        var line_it = std.mem.splitScalar(u8, input, '\n');
        const key = line_it.next().?["Room \"".len];
        _ = line_it.next(); // empty line
        const recursive = try readGrid(gpa, &line_it);
        const mundane = try readGrid(gpa, &line_it);
        return .{ .key = key, .recursive = recursive, .mundane = mundane, .side_len = mundane.len };
    }

    fn readGrid(gpa: Allocator, lines: *std.mem.SplitIterator(u8, .scalar)) ![]const []const u8 {
        var grid: std.ArrayList([]const u8) = .empty;
        while (lines.next()) |line_raw| {
            const line = std.mem.trimEnd(u8, line_raw, "\r");
            if (line.len == 0) break;
            try grid.append(gpa, line);
        }
        return grid.items;
    }

    /// BFS over the tiles of mundane shape.
    fn mundaneCost(self: Room, gpa: Allocator, start: Door) !Costs {
        var costs: Costs = .empty;
        var q: std.Deque(struct { Coord, u64 }) = .empty;
        var visited: std.array_hash_map.Auto(Coord, void) = .empty;

        const start_coord: Coord = .atDoor(start, self.side_len);
        try q.pushBack(gpa, .{ start_coord, 0 });
        try visited.put(gpa, start_coord, {});

        while (q.popFront()) |curr| {
            const coord, const dist = curr;

            for (Door.all) |dir| {
                if (std.meta.eql(coord, Coord.atDoor(dir, self.side_len))) costs.put(dir, dist);

                const next = coord.step(dir, self.side_len) orelse continue;
                if (self.mundane[next.y][next.x] == '#') continue;
                if ((try visited.getOrPut(gpa, next)).found_existing) continue;
                try q.pushBack(gpa, .{ next, dist + 1 });
            }
        }

        return costs;
    }

    /// Dijkstra over the doors of the room in the recursive template.
    fn expandedCost(self: Room, gpa: Allocator, start: Door, prev: Level) !Costs {
        var costs: Costs = .empty;
        var q: std.PriorityQueue(State, void, State.order) = .empty;
        var visited: std.array_hash_map.Auto(Position, void) = .empty;

        try q.push(gpa, .{ .dist = 0, .pos = .{ .room = .atDoor(start, self.side_len), .door = start } });

        while (q.pop()) |curr| {
            const room = curr.pos.room;
            const door = curr.pos.door;
            if ((try visited.getOrPut(gpa, curr.pos)).found_existing) continue;

            if (std.meta.eql(room, Coord.atDoor(door, self.side_len))) costs.put(door, curr.dist);

            if (room.step(door, self.side_len)) |next_room| {
                try q.push(gpa, .{ .dist = curr.dist + 1, .pos = .{ .room = next_room, .door = door.opposite() } });
            }

            const crossings = prev.get(self.recursive[room.y][room.x]).?.get(door);
            for (Door.all) |exit| {
                const cost = crossings.get(exit) orelse continue;
                try q.push(gpa, .{ .dist = curr.dist + cost, .pos = .{ .room = room, .door = exit } });
            }
        }

        return costs;
    }
};

fn parse(gpa: Allocator, input: []const u8) ![]Room {
    var room_list: std.ArrayList(Room) = .empty;
    const sep = if (std.mem.find(u8, input, "\n\n\n") != null) "\n\n\n" else "\r\n\r\n\r\n";
    var room_it = std.mem.tokenizeSequence(u8, input, sep);
    while (room_it.next()) |room_str| {
        const room: Room = try .init(gpa, room_str);
        try room_list.append(gpa, room);
    }
    return room_list.items;
}

fn buildLevel(gpa: Allocator, rooms: []const Room, prev: ?Level) !Level {
    var level: Level = .empty;
    for (rooms) |room| {
        var costs: std.EnumArray(Door, Costs) = .initUndefined();
        for (Door.all) |door| {
            costs.set(door, if (prev) |p| try room.expandedCost(gpa, door, p) else try room.mundaneCost(gpa, door));
        }
        try level.put(gpa, room.key, costs);
    }
    return level;
}

pub fn part1(gpa: Allocator, input: []const u8) !u64 {
    const rooms = try parse(gpa, input);
    var level = try buildLevel(gpa, rooms, null);
    for (0..9) |_| level = try buildLevel(gpa, rooms, level);

    return level.get('T').?.get(.west).get(.east).?;
}

// pub fn part2(gpa: std.mem.Allocator, input: []const u8) !u64 {
//     _ = gpa; // autofix
//     _ = input; // autofix

//     return 0;
// }

const example =
    \\Room "T":
    \\
    \\92tt9
    \\2929t
    \\TTt2T
    \\ttt29
    \\99t9t
    \\
    \\##.##
    \\##..#
    \\..#..
    \\#...#
    \\##.##
    \\
    \\
    \\Room "t":
    \\
    \\t9tt9
    \\9t2tt
    \\t9t9t
    \\tt22t
    \\9tt29
    \\
    \\##.##
    \\##..#
    \\..#..
    \\#..##
    \\##.##
    \\
    \\
    \\Room "9":
    \\
    \\92229
    \\ttt9t
    \\t2ttt
    \\t9t29
    \\9tt9t
    \\
    \\##.##
    \\###.#
    \\..#..
    \\#.###
    \\##.##
    \\
    \\
    \\Room "2":
    \\
    \\92299
    \\222t2
    \\222t2
    \\9t222
    \\29229
    \\
    \\##.##
    \\#..##
    \\..#..
    \\##..#
    \\##.##
;

test "part 1 example" {
    const expected = 19472200;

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
