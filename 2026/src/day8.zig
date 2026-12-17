const std = @import("std");
const aoc = @import("aoc");

const ShortString = @import("day7.zig").ShortString;

const Str = ShortString(32);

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

pub fn part1(input: ParseOut, gpa: std.mem.Allocator) Str {
    _ = gpa;
    var result: Str = .empty;
    for (input.start..(input.start+input.length)) |n| {
        result.buffer[result.len] = getchar(input.seed.items, n);
        result.len += 1;
    }
    return result;
}

pub fn part2(input: ParseOut, gpa: std.mem.Allocator) Str {
    _ = gpa;
    var result: Str = .empty;
    const offset = 100000000000000;
    for ((input.start+offset)..(input.start+offset+input.length)) |n| {
        result.buffer[result.len] = getchar(input.seed.items, n);
        result.len += 1;
    }
    return result;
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
