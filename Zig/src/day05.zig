const std = @import("std");

const MikeNum = struct {
    num: u64 = 0,

    fn simple_press(self: *MikeNum, byte: u8) !void {
        if (self.num * 10 > 9999) return;
        self.num *= 10;
        self.num += try std.fmt.charToDigit(byte, 10);
    }

    fn mult_press(self: *MikeNum, byte: u8) !void {
        const num = try std.fmt.charToDigit(byte, 10);
        if (self.num * num > 9999) return;
        self.num *= num;
    }

    fn div_press(self: *MikeNum, byte: u8) !void {
        const num = try std.fmt.charToDigit(byte, 10);
        self.num /= num;
    }

    fn repl_press(self: *MikeNum, from: u8, to: u8) !void {
        var x = self.num;
        var new: u64 = 0;
        var place: u64 = 1;
        while (true) {
            var d = x % 10;
            if (d == try std.fmt.charToDigit(from, 10)) d = try std.fmt.charToDigit(to, 10);
            new = try std.math.add(u64, new, try std.math.mul(u64, d, place));
            x /= 10;
            if (x == 0) break;
            place = try std.math.mul(u64, place, 10);
        }
        self.num = new;
    }

    fn oct_press(self: *MikeNum) !void {
        var x = self.num;
        var new: u64 = 0;
        var place: u64 = 1;
        while (x > 0) {
            new = try std.math.add(u64, new, (x & 7) * place);
            x >>= 3;
            if (x > 0) place = try std.math.mul(u64, place, 10);
        }
        if (new < 10000) self.num = new;
    }

    fn bksp_press(self: *MikeNum) !void {
        self.num /= 10;
    }

    fn when_pressed(self: MikeNum, button: Button) !MikeNum {
        var copy = self;
        switch (button) {
            .simple => |val| try copy.simple_press(val),
            .mult => |val| try copy.mult_press(val),
            .div => |val| try copy.div_press(val),
            .repl => |val| try copy.repl_press(val.from, val.to),
            .oct => try copy.oct_press(),
            .bksp => try copy.bksp_press(),
        }
        return copy;
    }
};

const Button = union(enum) {
    simple: u8,
    mult: u8,
    div: u8,
    repl: struct { from: u8, to: u8 },
    oct,
    bksp,
};

const HashSet = std.array_hash_map.Auto(u64, void);

fn dfs(gpa: std.mem.Allocator, buttons: []const Button, depth: u8, num: MikeNum, set: *HashSet) !void {
    try set.put(gpa, num.num, {});

    if (depth == 0) return;

    for (buttons) |button| {
        try dfs(gpa, buttons, depth - 1, try num.when_pressed(button), set);
    }
}

fn dfs2(gpa: std.mem.Allocator, buttons: []const Button, num: MikeNum, set: *HashSet) !void {
    const gop = try set.getOrPut(gpa, num.num);
    if (gop.found_existing) return;

    for (buttons) |button| {
        try dfs2(gpa, buttons, try num.when_pressed(button), set);
    }
}

fn parse_buttons(gpa: std.mem.Allocator, input: []const u8) ![]Button {
    var buttons: std.ArrayList(Button) = .empty;
    var input_it = std.mem.tokenizeAny(u8, input, " \r\n");
    while (input_it.next()) |b| {
        if (std.mem.eql(u8, b, "[bksp]")) {
            try buttons.append(gpa, .bksp);
        } else if (std.mem.eql(u8, b, "[oct]")) {
            try buttons.append(gpa, .oct);
        } else if (b[2] == '-') {
            const from = b[1];
            const to = b[4];
            try buttons.append(gpa, .{ .repl = .{ .from = from, .to = to } });
        } else if (b[1] == '/') {
            try buttons.append(gpa, .{ .div = b[2] });
        } else if (b[1] == '*') {
            try buttons.append(gpa, .{ .mult = b[2] });
        } else {
            try buttons.append(gpa, .{ .simple = b[1] });
        }
    }
    return buttons.items;
}

pub fn part1(gpa: std.mem.Allocator, input: []const u8) !u64 {
    const buttons = try parse_buttons(gpa, input);

    var set: HashSet = .empty;
    try dfs(gpa, buttons, 3, .{}, &set);

    var sum: u64 = 0;
    for (set.keys()) |num| sum += num;

    return sum;
}

pub fn part2(gpa: std.mem.Allocator, input: []const u8) !u64 {
    const buttons = try parse_buttons(gpa, input);

    var seen: [10000]bool = @splat(false);
    var stack: [10000]u16 = undefined;
    var len: usize = 1;
    stack[0] = 0;
    seen[0] = true;

    var sum: u64 = 0;
    while (len > 0) {
        len -= 1;
        const n: MikeNum = .{ .num = stack[len] };
        sum += n.num;
        for (buttons) |button| {
            const next = (try n.when_pressed(button)).num;
            if (seen[next]) continue;
            seen[next] = true;
            stack[len] = @intCast(next);
            len += 1;
        }
    }

    return sum;
}

const example =
    \\[9] [*9] [/2] [1->9] [oct] [bksp]
;

test "part 1 example" {
    const expected = 4268;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part1(arena.allocator(), example));
}

test "part 2 example" {
    const expected = 35332647;

    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectEqual(expected, try part2(arena.allocator(), example));
}
