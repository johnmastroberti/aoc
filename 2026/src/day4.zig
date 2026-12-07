const std = @import("std");
const aoc = @import("aoc");

const SliceWrapper = struct {
    items: []const u8,
    pub fn deinit(_: SliceWrapper, _: anytype) void {}
};

pub fn parse(input: []const u8, _: std.mem.Allocator) !SliceWrapper {
    return .{.items = input};
}

pub fn part1(input: SliceWrapper, _: std.mem.Allocator) u64 {
    var lines = std.mem.splitScalar(u8, input.items, '\n');
    const result: u64 = 0;
    var buffer: [6]u8 = undefined;
    for (0..36) |n| {
        std.debug.print("{s}\n", .{int_to_pattern(n, &buffer)});
    }
    while (lines.next()) |code| {
        if (code.len == 0) continue;
    }
    return result;
}

pub fn int_to_pattern(value: u64, buffer: []u8) []const u8 {
    const colors = "roygbv";
    var len: usize = 0;
    var n = value;
    while (true) {
        buffer[len] = colors[n % 6];
        n /= 6;
        len += 1;
        if (n == 0) break;
    }
    return buffer[0..len];
}

pub fn is_match(pattern: []const u8, code: []const u8) bool {
    for (code, 0..) |c, i| {
        if (c == '?' or c == pattern[i % pattern.len]) {
            continue;
        } else {
            return false;
        }
    }
    return true;
}

pub fn part2(input: SliceWrapper, _: std.mem.Allocator) u64 {
    return input.items.len;
}
