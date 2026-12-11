const std = @import("std");
const Allocator = std.mem.Allocator;

const Coord = struct {
    x: usize,
    y: usize,

    fn add(self: Coord, rhs: Coord) Coord {
        return .{ .x = self.x +% rhs.x, .y = self.y +% rhs.y };
    }

    fn move(self: Coord, rhs: Coord, grid: []const []const u8) Coord {
        const next = self.add(rhs);
        if (next.y < grid.len and next.x < grid[next.y].len and grid[next.y][next.x] != '#') {
            return next;
        } else {
            return self;
        }
    }
};

const CoordSliceCtx = struct {
    pub fn hash(_: CoordSliceCtx, key: []const Coord) u32 {
        var h = std.hash.Crc32.init();
        std.hash.autoHashStrat(&h, key, .Deep);
        return h.final();
    }

    pub fn eql(_: CoordSliceCtx, a: []const Coord, b: []const Coord, _: usize) bool {
        if (a.len != b.len) return false;
        for (a, b) |a_elem, b_elem| {
            if (!std.meta.eql(a_elem, b_elem)) return false;
        }
        return true;
    }
};

const SearchState = struct { nodes: []const Coord, g: u64 };
const INF = std.math.maxInt(u64);

const Region = struct { grid: []const []const u8 };

const Solver = struct {
    regions: []const Region,
    gpa: Allocator,

    fn init(gpa: Allocator, input: []const u8) !Solver {
        var regions: std.ArrayList(Region) = .empty;

        var region_builder: std.ArrayList([]const u8) = .empty;
        defer region_builder.deinit(gpa);

        var line_it = std.mem.splitScalar(u8, input, '\n');
        while (line_it.next()) |raw_line| {
            const line = std.mem.trimEnd(u8, raw_line, "\r");
            if (line.len == 0) {
                try regions.append(gpa, .{ .grid = (try region_builder.clone(gpa)).items });
                region_builder.clearRetainingCapacity();
            } else {
                try region_builder.append(gpa, line);
            }
        }

        if (region_builder.items.len > 0) {
            try regions.append(gpa, .{ .grid = (try region_builder.clone(gpa)).items });
        }

        return .{ .regions = regions.items, .gpa = gpa };
    }

    fn solve(self: Solver) !u64 {
        var total: u64 = 1;
        for (self.regions) |region| {
            const grid = region.grid;
            var sum: u64 = 0;
            for (0..grid.len) |y| {
                for (0..grid[y].len) |x| {
                    if (grid[y][x] == '@') {
                        sum += try bfs(self.gpa, grid, .{ .x = x, .y = y });
                    }
                }
            }
            total *= sum;
        }

        return total;
    }

    fn solve2(self: Solver) !u64 {
        var total: u64 = 1;
        for (self.regions) |region| {
            const grid = region.grid;
            var starts: std.ArrayList(Coord) = .empty;
            for (0..grid.len) |y| {
                for (0..grid[y].len) |x| {
                    if (grid[y][x] == '@') try starts.append(self.gpa, .{ .x = x, .y = y });
                }
            }
            total *= try multiAstar(self.gpa, grid, starts.items);
        }

        return total;
    }
};

const DIRS: [4]Coord = .{
    .{ .x = 0, .y = 1 },
    .{ .x = 1, .y = 0 },
    .{ .x = 0, .y = std.math.maxInt(usize) },
    .{ .x = std.math.maxInt(usize), .y = 0 },
};

fn bfs(gpa: Allocator, grid: []const []const u8, start: Coord) !u64 {
    var q: std.Deque(struct { Coord, u64 }) = .empty;
    var visited: std.array_hash_map.Auto(Coord, void) = .empty;
    try visited.put(gpa, start, {});
    try q.pushBack(gpa, .{ start, 0 });

    while (q.popFront()) |curr| {
        const node, const dist = curr;
        if (grid[node.y][node.x] == 'S') return dist;

        for (DIRS) |dir| {
            const next = node.add(dir);
            if (next.y < grid.len and next.x < grid[next.y].len and grid[next.y][next.x] != '#') {
                const gop = try visited.getOrPut(gpa, next);
                if (!gop.found_existing) {
                    try q.pushBack(gpa, .{ next, dist + 1 });
                }
            }
        }
    }

    return error.NodeUnreachable;
}

fn multiBfs(gpa: Allocator, grid: []const []const u8, starts: []Coord) !u64 {
    var q: std.Deque(struct { []Coord, u64 }) = .empty;
    var visited: std.array_hash_map.Custom([]const Coord, void, CoordSliceCtx, true) = .empty;
    try visited.put(gpa, starts, {});
    try q.pushBack(gpa, .{ starts, 0 });

    while (q.popFront()) |curr| {
        const nodes, const dist = curr;
        const goal = brk: {
            for (nodes) |node| if (grid[node.y][node.x] != 'S') break :brk false;
            break :brk true;
        };
        if (goal) return dist;

        for (DIRS) |dir| {
            const next = try gpa.dupe(Coord, nodes);
            for (next) |*n| n.* = n.move(dir, grid);
            const gop = try visited.getOrPut(gpa, next);
            if (!gop.found_existing) {
                try q.pushBack(gpa, .{ next, dist + 1 });
            }
        }
    }

    return error.NodeUnreachable;
}

fn distToGoal(gpa: Allocator, grid: []const []const u8) ![]u64 {
    const w = grid[0].len;
    const dist = try gpa.alloc(u64, grid.len * w);
    @memset(dist, INF);

    var q: std.Deque(Coord) = .empty;
    for (grid, 0..) |row, y| {
        for (row, 0..) |c, x| {
            if (c == 'S') {
                dist[y * w + x] = 0;
                try q.pushBack(gpa, .{ .x = x, .y = y });
            }
        }
    }

    while (q.popFront()) |node| {
        const d = dist[node.y * w + node.x];
        for (DIRS) |dir| {
            const next = node.move(dir, grid);
            const i = next.y * w + next.x;
            if (dist[i] == INF) {
                dist[i] = d + 1;
                try q.pushBack(gpa, next);
            }
        }
    }

    return dist;
}

fn heuristic(dist: []const u64, w: usize, nodes: []const Coord) u64 {
    var m: u64 = 0;
    for (nodes) |node| m = @max(m, dist[node.y * w + node.x]);
    return m;
}

fn pushBucket(
    gpa: Allocator,
    buckets: *std.ArrayList(std.ArrayList(SearchState)),
    f: usize,
    s: SearchState,
) !void {
    while (buckets.items.len <= f) try buckets.append(gpa, .empty);
    try buckets.items[f].append(gpa, s);
}

fn multiAstar(gpa: Allocator, grid: []const []const u8, starts: []const Coord) !u64 {
    const w = grid[0].len;
    const dist = try distToGoal(gpa, grid);

    var buckets: std.ArrayList(std.ArrayList(SearchState)) = .empty;
    var best: std.array_hash_map.Custom([]const Coord, u64, CoordSliceCtx, true) = .empty;

    const h0 = heuristic(dist, w, starts);
    if (h0 == INF) return error.NodeUnreachable;
    try best.put(gpa, starts, 0);
    try pushBucket(gpa, &buckets, h0, .{ .nodes = starts, .g = 0 });

    const scratch = try gpa.alloc(Coord, starts.len);

    var f: usize = h0;
    while (f < buckets.items.len) : (f += 1) {
        while (buckets.items[f].pop()) |curr| {
            if (curr.g > best.get(curr.nodes).?) continue;

            if (heuristic(dist, w, curr.nodes) == 0) return curr.g;

            for (DIRS) |dir| {
                for (curr.nodes, scratch) |n, *s| s.* = n.move(dir, grid);
                const h = heuristic(dist, w, scratch);
                if (h == INF) continue;

                const g = curr.g + 1;
                const gop = try best.getOrPut(gpa, scratch);
                if (gop.found_existing and gop.value_ptr.* <= g) continue;
                if (!gop.found_existing) gop.key_ptr.* = try gpa.dupe(Coord, scratch);
                gop.value_ptr.* = g;
                try pushBucket(gpa, &buckets, g + h, .{ .nodes = gop.key_ptr.*, .g = g });
            }
        }
    }

    return error.NodeUnreachable;
}

pub fn part1(gpa: Allocator, input: []const u8) !u64 {
    const solver: Solver = try .init(gpa, input);
    return try solver.solve();
}

pub fn part2(gpa: Allocator, input: []const u8) !u64 {
    const solver: Solver = try .init(gpa, input);
    return try solver.solve2();
}

const example =
    \\###################
    \\#@#...#@....#@....#
    \\#.#.#.#.###.#.#####
    \\#...#.#.#.#.#.#...#
    \\#.#####.#.#.#.#.#.#
    \\#....S#...#S#...#S#
    \\###################
    \\
    \\#########################
    \\#@..#.#@....#@..#.#@....#
    \\#.###.#.#####.#.#.#####.#
    \\#.....#.#...#.#.#.#.#...#
    \\#####.#.#.###.###.#.#.###
    \\#....S#....S#....S#....S#
    \\#########################
    \\
    \\#########################
    \\#@..#...#@....#.#@......#
    \\#.#.#.#.#.#####.#.#.#####
    \\#.#...#.#.#.....#.#.....#
    \\#.#######.#.###.#.#####.#
    \\#...#...#.#...#.#.#...#.#
    \\#.#.#.###.###.#.#.###.#.#
    \\#.#....S#.....#S#...#..S#
    \\#########################
;

test "part 1 example" {
    const expected = 48384;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part1(arena.allocator(), example));
}

test "part 2 example" {
    const expected = 21 * 16 * 34;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part2(arena.allocator(), example));
}
