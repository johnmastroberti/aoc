const std = @import("std");
const aoc = @import("aoc");

const Digit = struct {
    number: u8,

    pub fn run(self: Digit, value: u64) u64 {
        return value * 10 + self.number;
    }
};

const Multiply = struct {
    number: u8,

    pub fn run(self: Multiply, value: u64) u64 {
        return value * self.number;
    }
};

const Divide = struct {
    number: u8,

    pub fn run(self: Divide, value: u64) u64 {
        return value / self.number;
    }
};

const Replace = struct {
    from: u8,
    to: u8,

    pub fn run(self: Replace, value: u64) u64 {
        if (self.from == 0 and value == 0) return self.to;
        var result: u64 = 0;
        var base: u64 = 1;
        var n = value;
        while (n > 0) {
            const digit = n % 10;
            if (digit == self.from) {
                result += base * self.to;
            } else {
                result += base * digit;
            }
            n /= 10;
            base *= 10;
        }
        return result;
    }
};

const Octal = struct {
    pub fn run(_: Octal, value: u64) u64 {
        var result: u64 = 0;
        var base: u64 = 1;
        var n = value;
        while (n > 0) {
            result += base * (n % 8);
            n /= 8;
            base *= 10;
        }
        return result;
    }
};

const Backspace = struct {
    pub fn run(_: Backspace, value: u64) u64 {
        return value / 10;
    }
};

const Button = union(enum) {
    digit: Digit,
    multiply: Multiply,
    divide: Divide,
    replace: Replace,
    octal: Octal,
    backspace: Backspace,

    pub fn run(self: Button, value: u64) u64 {
        return switch (self) {
            .digit      => |x| x.run(value),
            .multiply   => |x| x.run(value),
            .divide     => |x| x.run(value),
            .replace    => |x| x.run(value),
            .octal      => |x| x.run(value),
            .backspace  => |x| x.run(value),
        };
    }
};

pub fn parse(input: []const u8, gpa: std.mem.Allocator) !std.ArrayList(Button) {
    var buttons: std.ArrayList(Button) = .empty;
    var words = std.mem.splitScalar(u8, input, ' ');
    while (words.next()) |word| {
        try buttons.append(gpa, blk: { 
            if (word[1] == '*') {
                break :blk .{ .multiply = .{.number = word[2] - '0'} };
            } else if (word[1] == '/') {
                break :blk .{ .divide = .{ .number = word[2] - '0' } };
            } else if (word[1] == 'b') {
                break :blk .{ .backspace = .{} };
            } else if (word[1] == 'o') {
                break :blk .{ .octal = .{} };
            } else if (word.len > 3) {
                break :blk .{ .replace = .{ 
                    .from = (word[1] - '0'),
                    .to = (word[4] - '0'),
                } };
            } else {
                break :blk .{ .digit = .{ .number = word[1] - '0' } };
            }
        });
    }
    return buttons;
}

pub fn part1(buttons: std.ArrayList(Button), gpa: std.mem.Allocator) u64 {
    return part1_impl(buttons, gpa) catch 0;
}

pub fn part2(buttons: std.ArrayList(Button), gpa: std.mem.Allocator) u64 {
    return part2_impl(buttons, gpa) catch 0;
}

pub fn part1_impl(buttons: std.ArrayList(Button), gpa: std.mem.Allocator) !u64 {
    var reachable: std.ArrayList(u64) = .empty;
    defer reachable.deinit(gpa);
    try reachable.append(gpa, 0);

    for (0..3) |_| {
        const N = reachable.items.len;
        for (0..N) |i| {
            for (buttons.items) |b| {
                try reachable.append(gpa, b.run(reachable.items[i]));
            }
        }
        std.sort.pdq(u64, reachable.items, {}, std.sort.asc(u64));
        const uniq = aoc.unique(u64, reachable.items);
        try reachable.resize(gpa, uniq.len);
    }

    return aoc.reduce(u64, reachable.items, @as(u64, 0), {}, null);
}

pub fn part2_impl(buttons: std.ArrayList(Button), gpa: std.mem.Allocator) !u64 {
    var reachable: std.AutoHashMapUnmanaged(u64, void) = .empty;
    defer reachable.deinit(gpa);
    var new_items: std.ArrayList(u64) = .empty;
    var old_items: std.ArrayList(u64) = .empty;
    defer new_items.deinit(gpa);
    defer old_items.deinit(gpa);
    try reachable.put(gpa, 0, {});
    try new_items.append(gpa, 0);

    while (true) {
        const tmp = new_items;
        new_items = old_items;
        old_items = tmp;
        new_items.clearRetainingCapacity();
        for (old_items.items) |x| {
            for (buttons.items) |b| {
                const value = b.run(x);
                if (value < 10000 and !reachable.contains(value)) {
                    try reachable.put(gpa, value, {});
                    try new_items.append(gpa, value);
                }
            }
        }

        if (new_items.items.len == 0) break;
    }

    var it = reachable.keyIterator();
    var result: u64 = 0;
    while (it.next()) |value| {
        result += value.*;
    }
    return result;
}

pub fn part2_impl_slow(buttons: std.ArrayList(Button), gpa: std.mem.Allocator) !u64 {
    var reachable: std.ArrayList(u64) = .empty;
    defer reachable.deinit(gpa);
    try reachable.append(gpa, 0);

    var prev_len = reachable.items.len;
    while (true) {
        for (0..prev_len) |i| {
            for (buttons.items) |b| {
                const value = b.run(reachable.items[i]);
                if (value < 10000) try reachable.append(gpa, value);
            }
        }
        std.sort.pdq(u64, reachable.items, {}, std.sort.asc(u64));
        const uniq = aoc.unique(u64, reachable.items);
        try reachable.resize(gpa, uniq.len);

        if (reachable.items.len == prev_len) break;
        prev_len = reachable.items.len;
        std.debug.print("{}\n", .{prev_len});
    }

    return aoc.reduce(u64, reachable.items, @as(u64, 0), {}, null);
}
