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
    var result: u64 = 0;
    while (lines.next()) |code| {
        if (code.len == 0) continue;
        // result += find_shortest_pattern(code);
        result += shortest_pattern2(code);
    }
    return result;
}

fn find_shortest_pattern(code: []const u8) u64 {
    var buffer: [128]u8 = undefined;
    var value: u64 = 0;
    while (true) {
        const pattern = int_to_pattern(value, &buffer) catch unreachable;
        if (is_match(pattern, code)) {
            return pattern.len;
        }
        value += 1;
    }
}

const IntToPatternError = error { BuffTooSmall };

pub fn int_to_pattern(value: u64, buffer: []u8) ![]const u8 {
    const colors = "roygbv";
    var len: usize = 1;
    var n = value;
    var base: usize = 6;
    // 0..5, 6 + (0..35), 36 + (0..215), ...
    while (n >= base) {
        len += 1;
        n -= base;
        base *= 6;
    }

    if (buffer.len < len) {
        return IntToPatternError.BuffTooSmall;
    }

    for (0..len) |i| {
        buffer[i] = colors[n % 6];
        n /= 6;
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

pub fn part2(input: SliceWrapper, gpa: std.mem.Allocator) u64 {
    var big_code: std.ArrayList(u8) = .empty;
    defer big_code.deinit(gpa);
    for (input.items) |c| {
        if (c != '\n') {
            big_code.append(gpa, c) catch return 0;
        }
    }
    return shortest_pattern2(big_code.items);
}

fn shortest_pattern2(code: []const u8) u64 {
    var result: u64 = 1;
    while (true) {
        if (compatible_with_length(code, result)) {
            return result;
        }
        result += 1;
    }
}

fn compatible_with_length(code: []const u8, length: u64) bool {
    // For a code to match a pattern of length N, for each i in 0..N,
    // code[i + k*N] must be ? or a single color for all k
    for (0..length) |i| {
        // i + k*N < code.len -> k < (code.len - i) / N
        var color: u8 = '?';
        for (0..((code.len - i)/length)) |k| {
            const c = code[i + k * length];
            if (c == '?') { // Skip ?
                continue;
            } else if (color == '?') { // Set the first color seen
                color = c;
            } else if (c != color) {
                return false;
            }
        }
    }
    return true;
}
