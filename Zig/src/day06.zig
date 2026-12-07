const std = @import("std");

const Set = std.array_hash_map.Auto(u64, void);
const AdjMap = std.array_hash_map.Auto(u64, Set);

fn getAdjMap(gpa: std.mem.Allocator, input: []const u8) !AdjMap {
    var adj_map: AdjMap = .empty;
    var line_it = std.mem.tokenizeAny(u8, input, "\r\n");
    while (line_it.next()) |line| {
        const from_str, const to_list_str = std.mem.cutScalar(u8, line, '-') orelse return error.Malformed;
        const from = try std.fmt.parseInt(u64, from_str, 10);
        _ = try adj_map.getOrPutValue(gpa, from, .empty);

        var to_list_str_it = std.mem.splitScalar(u8, to_list_str, ',');
        while (to_list_str_it.next()) |to_str| {
            const to = try std.fmt.parseInt(u64, to_str, 10);

            const to_entry = try adj_map.getOrPutValue(gpa, to, .empty);
            try to_entry.value_ptr.put(gpa, from, {});

            try adj_map.getPtr(from).?.put(gpa, to, {});
        }
    }
    return adj_map;
}

pub fn part1(gpa: std.mem.Allocator, input: []const u8) !u64 {
    const adj_map = try getAdjMap(gpa, input);

    var queue: std.Deque(u64) = .empty;
    var distance_map: std.array_hash_map.Auto(u64, u64) = .empty;

    var map_it = adj_map.iterator();
    while (map_it.next()) |entry| {
        if (entry.value_ptr.count() == 2) {
            const key = entry.key_ptr.*;
            try queue.pushBack(gpa, key);
            try distance_map.put(gpa, key, 0);
        }
    }

    while (queue.popFront()) |node| {
        const curr_dist = distance_map.get(node) orelse return error.NodeNotInList;
        const neighbours = adj_map.get(node) orelse return error.NodeNotInList;
        for (neighbours.keys()) |nb| {
            const gop = try distance_map.getOrPut(gpa, nb);
            if (gop.found_existing) continue;
            gop.value_ptr.* = curr_dist + 1;
            try queue.pushBack(gpa, nb);
        }
    }

    var node: u64 = 0;
    var dist: u64 = 0;
    var dist_it = distance_map.iterator();
    while (dist_it.next()) |entry| {
        if (entry.value_ptr.* > dist) {
            dist = entry.value_ptr.*;
            node = entry.key_ptr.*;
        }
    }

    return node;
}

const Coord = struct {
    x: i64,
    y: i64,

    fn add(a: Coord, b: Coord) Coord {
        return .{ .x = a.x +% b.x, .y = a.y +% b.y };
    }

    fn sub(a: Coord, b: Coord) Coord {
        return .{ .x = a.x -% b.x, .y = a.y -% b.y };
    }

    fn eql(a: Coord, b: Coord) bool {
        return a.x == b.x and a.y == b.y;
    }
};

const Orientation = struct { swap: bool, sx: i2, sy: i2 };

const PosMap = std.array_hash_map.Auto(u64, Coord);

fn place(gpa: std.mem.Allocator, id: u64, x: usize, y: usize, n: usize, pos: *PosMap, grid: *std.ArrayList(std.ArrayList(u64))) !void {
    try pos.put(gpa, id, .{ .x = @intCast(x), .y = @intCast(y) });
    // grid.items[y].items[x] = id;

    for (grid.items.len..y + 1) |i| {
        try grid.append(gpa, .empty);
        try grid.items[i].appendNTimes(gpa, 0, n);
    }

    grid.items[y].items[x] = id;
}

fn getCoordsAndWanted() struct { Coord, Coord, Coord, u64 } {
    if (@import("builtin").is_test) {
        return .{ .{ .x = 11, .y = 20 }, .{ .x = 10, .y = 22 }, .{ .x = 12, .y = 20 }, 7 };
    } else {
        return .{ .{ .x = 47, .y = 30 }, .{ .x = 29, .y = 59 }, .{ .x = 56, .y = 35 }, 2026 };
    }
}

fn apply(orient: Orientation, coord: Coord) Coord {
    const u, const v = if (orient.swap) .{ coord.y, coord.x } else .{ coord.x, coord.y };
    return .{ .x = orient.sx * u, .y = orient.sy * v };
}

fn orientations() [8]Orientation {
    var orients: [8]Orientation = undefined;
    var i: usize = 0;

    for ([_]bool{ false, true }) |swap| {
        for ([_]i2{ 1, -1 }) |sx| {
            for ([_]i2{ 1, -1 }) |sy| {
                orients[i] = .{ .swap = swap, .sx = sx, .sy = sy };
                i += 1;
            }
        }
    }

    return orients;
}

pub fn part2(gpa: std.mem.Allocator, input: []const u8) !struct { i64, i64 } {
    const adj_map = try getAdjMap(gpa, input);

    const n: usize = std.math.sqrt(adj_map.count());
    const corner = crnr: {
        var map_it = adj_map.iterator();
        while (map_it.next()) |entry| {
            if (entry.value_ptr.count() == 2) break :crnr entry.key_ptr.*;
        }
        unreachable;
    };
    const a = adj_map.get(corner).?.keys()[0]; // defines +x direction

    var pos: PosMap = .empty;
    var grid: std.ArrayList(std.ArrayList(u64)) = .empty;

    try place(gpa, corner, 0, 0, n, &pos, &grid);
    try place(gpa, a, 1, 0, n, &pos, &grid);

    for (2..n) |x| {
        const prev = grid.items[0].items[x - 1];
        const next = nb: {
            const neighbors = adj_map.get(prev).?;
            for (neighbors.keys()) |neighbor| {
                if (pos.contains(neighbor)) continue;
                const neighbors_neighbor = adj_map.get(neighbor).?;
                if (neighbors_neighbor.count() == 4) continue;
                break :nb neighbor;
            }
            unreachable;
        };
        try place(gpa, next, x, 0, n, &pos, &grid);
    }

    for (1..n) |y| {
        for (0..n) |x| {
            const above = grid.items[y - 1].items[x];
            const next = nb: {
                const neighbors = adj_map.get(above).?;
                for (neighbors.keys()) |neighbor| {
                    if (pos.contains(neighbor)) continue;
                    break :nb neighbor;
                }
                unreachable;
            };
            try place(gpa, next, x, y, n, &pos, &grid);
        }
    }

    const coord1, const coord2, const coord3, const wanted = getCoordsAndWanted();

    for (orientations()) |o| {
        const apply1 = apply(o, pos.get(1).?);
        const offset = coord1.sub(apply1);

        const apply2 = apply(o, pos.get(2).?);
        const fits2 = apply2.add(offset).eql(coord2);
        if (!fits2) continue;

        const apply3 = apply(o, pos.get(3).?);
        const fits3 = apply3.add(offset).eql(coord3);

        if (fits3) {
            const apply_wanted = apply(o, pos.get(wanted).?);
            return .{ apply_wanted.x + offset.x, apply_wanted.y + offset.y };
        }
    }

    return error.NoOrientationFits;
}

const example =
    \\7-8
    \\6-9,8
    \\1-4,6
    \\5-7,6,2
    \\9-2,4
    \\3-1
    \\8-3
;

test "part 1 example" {
    const expected = 6;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part1(arena.allocator(), example));
}

test "part 2 example" {
    const expected = .{ 12, 22 };

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part2(arena.allocator(), example));
}
