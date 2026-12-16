const std = @import("std");
const aoc = @import("aoc");

const Password = struct {
    seed: std.ArrayList(u8) = .empty,
    start: u64 = 0,
    length: u64 = 0,

    pub fn deinit(self: *Password, gpa: std.mem.Allocator) void {
        return self.seed.deinit(gpa);
    }
};

const ParseOut = Password;

pub fn parse(input: []const u8, gpa: std.mem.Allocator) !ParseOut {
    const ParseError = error { BadInput };
    var password: Password = .{};
    errdefer password.deinit(gpa);
    var lines = std.mem.splitScalar(u8, input, '\n');
    // Seed
    var line = lines.next() orelse return ParseError.BadInput;
    try password.seed.appendSlice(gpa, line[6..line.len]);
    // Start
    line = lines.next() orelse return ParseError.BadInput;
    password.start = try std.fmt.parseInt(u32, line[16..line.len], 10) - 1;
    // Length
    line = lines.next() orelse return ParseError.BadInput;
    password.length = try std.fmt.parseInt(u32, line[17..line.len], 10);
    return password;
}

pub fn part1(input: ParseOut, gpa: std.mem.Allocator) !u64 {
    var buffer: std.ArrayList(u8) = .empty;
    defer buffer.deinit(gpa);
    try buffer.appendSlice(gpa, input.seed.items);

    var step: usize = 0;
    while (buffer.items.len < input.start + input.length) {
        const count = step + 1;
        const new_slice = try buffer.addManyAsSlice(gpa, count);
        @memcpy(new_slice, buffer.items[step..(step+count)]);
        std.mem.reverse(u8, new_slice);
        step += 1;
    }

    std.debug.print("{s}\n", .{buffer.items[input.start..(input.start+input.length)]});
    return 0;
}

pub fn part2(input: ParseOut, gpa: std.mem.Allocator) !u64 {
    var result: std.ArrayList(u8) = .empty;
    defer result.deinit(gpa);
    const offset = 100000000000000;
    for ((input.start+offset)..(input.start+offset+input.length)) |n| {
        try result.append(gpa, getchar(input.seed.items, n));
    }
    std.debug.print("{s}\n", .{result.items});
    return 0;
}

fn getchar(seed: []const u8, n: u256) u8 {
    // Returns the character at index n in the generated sequence
    if (n < seed.len) {
        return seed[@intCast(n)];
    }
    const B = seed.len;
    const N = @divFloor(std.math.sqrt(1 + 8*(n-B)) - 1, 2);
    const n0 = B + N*(N+1)/2;
    const k = n - n0;
    return getchar(seed, N + (N-k));
}
