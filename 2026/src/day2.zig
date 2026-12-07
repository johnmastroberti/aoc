const std = @import("std");
const aoc = @import("aoc");

pub fn parse(input: []const u8, gpa: std.mem.Allocator) !std.ArrayList(u8) {
    var waypoints: std.ArrayList(u8) = .empty;
    errdefer waypoints.deinit(gpa);
    try waypoints.append(gpa, 0);
    for (input[0..(input.len-1)]) |c| {
        try waypoints.append(gpa, switch (c) {
            'r' => 0,
            'o' => 1,
            'y' => 2,
            'g' => 3,
            'b' => 4,
            'v' => 5,
            else => { std.debug.print("{}\n", .{c}); unreachable; }
        });
    }
    return waypoints;
}

fn modsub(a: u8, b: u8) u8 {
    return @intCast(@mod(@as(i16, b) - @as(i16, a) - 1, 6) + 1);
}

pub fn part1(waypoints: std.ArrayList(u8), _: std.mem.Allocator) u64 {
    return aoc.adjacent_transform_reduce(u8, waypoints.items, @as(u64, 0), modsub, null);
}

pub fn part2(waypoints: std.ArrayList(u8), _: std.mem.Allocator) u64 {
    var counts: [6]u64 = @splat(0);
    for (waypoints.items) |wp| {
        counts[wp] += 1;
    }
    //std.debug.print("{any}\n", .{counts});
    counts[0] -= 1;
    var result: u64 = 0;
    var current: u8 = 0;
    for ([_]u8{0, 5, 4, 3, 2, 1}) |n| {
        if (counts[n] > 0) {
            result += modsub(current, n) + 6 * (counts[n] - 1);
            // std.debug.print("{c}: {} + {}\n", .{
            //     colors[n], modsub(current, n), 6*(counts[n]-1)});
            current = n;
        }
    }
    return result;
}

test "p2" {
    const alloc = std.testing.allocator;
    var in1 = try parse("vrvbvg\n", alloc);
    defer in1.deinit(alloc);
    try std.testing.expectEqual(33, part2(in1, alloc));
}
