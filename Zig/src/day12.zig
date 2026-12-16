const std = @import("std");
const Allocator = std.mem.Allocator;

const Coord = struct {
    x: usize,
    y: usize,

    fn fromIndexAndSidelen(index: usize, side_len: usize) Coord {
        return switch (index) {
            0 => .{ .x = side_len / 2, .y = 0 },
            1 => .{ .x = side_len - 1, .y = side_len / 2 },
            2 => .{ .x = side_len / 2, .y = side_len - 1 },
            3 => .{ .x = 0, .y = side_len / 2 },
            else => unreachable,
        };
    }

    fn neighbors(self: Coord) [4]Coord {
        const directions = [4][2]usize{ .{ 0, 1 }, .{ 1, 0 }, .{ 0, std.math.maxInt(usize) }, .{ std.math.maxInt(usize), 0 } };
        var n: [4]Coord = undefined;

        for (directions, 0..) |dir, i| {
            n[i] = .{ .x = self.x +% dir[0], .y = self.y +% dir[1] };
        }

        return n;
    }

    fn nextFromDoor(self: Coord, door: usize) Coord {
        return switch (door) {
            0 => .{ .x = self.x, .y = self.y -% 1 },
            1 => .{ .x = self.x +% 1, .y = self.y },
            2 => .{ .x = self.x, .y = self.y +% 1 },
            3 => .{ .x = self.x -% 1, .y = self.y },
            else => unreachable,
        };
    }
};

const PathDirection = enum {
    northEast,
    northSouth,
    northWest,
    southWest,
    southEast,
    westEast,

    fn startEndIndex(self: PathDirection) struct { usize, usize } {
        const start: usize = switch (self) {
            .northEast => 0,
            .northSouth => 0,
            .northWest => 0,
            .southWest => 2,
            .southEast => 2,
            .westEast => 3,
        };
        const end: usize = switch (self) {
            .northEast => 1,
            .northSouth => 2,
            .northWest => 3,
            .southWest => 3,
            .southEast => 1,
            .westEast => 1,
        };
        return .{ start, end };
    }

    fn possibleFromStart(index: usize) [3]PathDirection {
        return switch (index) {
            0 => .{ .northEast, .northSouth, .northWest },
            1 => .{ .northEast, .southEast, .westEast },
            2 => .{ .northSouth, .southWest, .southEast },
            3 => .{ .northWest, .southWest, .westEast },
            else => unreachable,
        };
    }
};

const Room = struct {
    key: u8,
    recursive: []const []const u8,
    mundane: []const []const u8,
    side_len: usize,

    fn init(gpa: Allocator, input: []const u8) !Room {
        var line_it = std.mem.splitScalar(u8, input, '\n');
        _, const key_str = std.mem.cutScalar(u8, line_it.next().?, ' ').?;
        const key = key_str[1];
        _ = line_it.next(); // empty line
        var rec_list: std.ArrayList([]const u8) = .empty;
        while (line_it.next()) |line_raw| {
            const line = std.mem.trimEnd(u8, line_raw, "\r");
            if (line.len == 0) break;
            try rec_list.append(gpa, line);
        }
        var mundane_list: std.ArrayList([]const u8) = .empty;
        while (line_it.next()) |line_raw| {
            const line = std.mem.trimEnd(u8, line_raw, "\r");
            if (line.len == 0) break;
            try mundane_list.append(gpa, line);
        }

        return .{ .key = key, .recursive = rec_list.items, .mundane = mundane_list.items, .side_len = mundane_list.items.len };
    }

    fn mundaneDist(self: Room, gpa: Allocator, dir: PathDirection) !?u64 {
        const start, const end = dir.startEndIndex();
        const start_coord: Coord = .fromIndexAndSidelen(start, self.side_len);
        const end_coord: Coord = .fromIndexAndSidelen(end, self.side_len);
        var q: std.Deque(struct { Coord, u64 }) = .empty;
        try q.pushBack(gpa, .{ start_coord, 0 });
        var visited: std.array_hash_map.Auto(Coord, void) = .empty;
        try visited.put(gpa, start_coord, {});

        while (q.popFront()) |curr| {
            const coord, const dist = curr;
            if (std.meta.eql(coord, end_coord)) return dist;

            for (coord.neighbors()) |neighbor| {
                if (neighbor.x >= self.side_len or neighbor.y >= self.side_len) continue;
                if (self.mundane[neighbor.y][neighbor.x] == '#') continue;
                const gop = try visited.getOrPut(gpa, neighbor);
                if (gop.found_existing) continue;
                try q.pushBack(gpa, .{ neighbor, dist + 1 });
            }
        }

        return null;
    }

    fn expandedDist(self: Room, gpa: Allocator, dir: PathDirection, prev_level: RoomKeyLengthMapMap) !?u64 {
        const start, const end = dir.startEndIndex();
        const start_coord: Coord = .fromIndexAndSidelen(start, self.side_len);
        const end_coord: Coord = .fromIndexAndSidelen(end, self.side_len);
        var q: std.PriorityQueue(SearchState, void, stateCmp) = .empty;
        try q.push(gpa, .{ .dist = 0, .room = start_coord, .door = start });
        var visited: std.array_hash_map.Auto(struct { room: Coord, door: usize }, void) = .empty;

        while (q.pop()) |curr_state| {
            if (std.meta.eql(curr_state.room, end_coord) and curr_state.door == end) return curr_state.dist;

            try visited.put(gpa, .{ .room = curr_state.room, .door = curr_state.door }, {});
            if (curr_state.room.x >= self.side_len or curr_state.room.y >= self.side_len) continue;

            if (visited.get(.{ .room = curr_state.room.nextFromDoor(curr_state.door), .door = (curr_state.door + 2) % 4 }) == null)
                try q.push(gpa, .{ .dist = curr_state.dist + 1, .room = curr_state.room.nextFromDoor(curr_state.door), .door = (curr_state.door + 2) % 4 });
            const next_dirs = PathDirection.possibleFromStart(curr_state.door);
            const room_key = self.recursive[curr_state.room.y][curr_state.room.x];
            for (next_dirs) |next_dir| {
                const dist = prev_level.get(room_key).?.get(next_dir) orelse continue;
                const next_a, const next_b = next_dir.startEndIndex();
                const next_end = if (curr_state.door == next_a) next_b else next_a;
                if (visited.get(.{ .room = curr_state.room, .door = next_end }) == null)
                    try q.push(gpa, .{ .dist = curr_state.dist + dist, .room = curr_state.room, .door = next_end });
            }
        }

        return null;
    }
};

const SearchState = struct { dist: u64, room: Coord, door: usize };

fn stateCmp(_: void, a: SearchState, b: SearchState) std.math.Order {
    return std.math.order(a.dist, b.dist);
}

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

const PathDirLengthMap = std.array_hash_map.Auto(PathDirection, u64);
const RoomKeyLengthMapMap = std.array_hash_map.Auto(u8, PathDirLengthMap);

pub fn part1(gpa: Allocator, input: []const u8) !u64 {
    const room_list = try parse(gpa, input);
    var level0: RoomKeyLengthMapMap = .empty;
    for (room_list) |room| {
        var path_map: PathDirLengthMap = .empty;
        for (std.enums.values(PathDirection)) |path_dir| {
            const dist = try room.mundaneDist(gpa, path_dir) orelse continue;
            try path_map.put(gpa, path_dir, dist);
        }
        try level0.put(gpa, room.key, path_map);
    }

    var levels: [10]RoomKeyLengthMapMap = undefined;
    levels[0] = level0;

    for (levels[1..], 0..) |*level, i| {
        const prev_level = levels[i];
        level.* = .empty;
        for (room_list) |room| {
            var path_map: PathDirLengthMap = .empty;
            for (std.enums.values(PathDirection)) |path_dir| {
                const dist = try room.expandedDist(gpa, path_dir, prev_level) orelse continue;
                try path_map.put(gpa, path_dir, dist);
            }
            try level.put(gpa, room.key, path_map);
        }
    }

    const t_map = levels[9].get('T').?;
    const len = t_map.get(.westEast).?;
    return len;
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
