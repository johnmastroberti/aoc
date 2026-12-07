const std = @import("std");
const aoc = @import("aoc");

const Tree = struct {
    x: i32,
    y: i32,
};

const Forest = std.AutoHashMapUnmanaged(Tree, void);

pub fn parse(input: []const u8, gpa: std.mem.Allocator) !Forest {
    var trees: Forest = .empty;
    errdefer trees.deinit(gpa);
    var x: i32 = 0;
    var y: i32 = 0;
    for (input) |c| {
        x, y = sw: switch (c) {
            '#' => { 
                try trees.put(gpa, .{.x=x, .y=y}, {});
                continue :sw '.';
            },
            '\n' => .{0, y+1},
            else => .{x+1, y},
        };
    }
    return trees;
}

pub fn corners(t1: Tree, t2: Tree) struct {Tree, Tree} {
    return .{ .{.x=t1.x, .y=t2.y}, .{.x=t2.x, .y=t1.y} };
}

pub fn part1(trees: Forest, _: std.mem.Allocator) u64 {
    var squares: u64 = 0;
    var it1 = trees.keyIterator();
    while (it1.next()) |t1| {
        var it2 = it1;
        while (it2.next()) |t2| {
            if (t1.*.x == t2.*.x or t1.*.y == t2.*.y) {
                continue;
            }
            if (@abs(t1.*.x - t2.*.x) != @abs(t1.*.y - t2.*.y))
                continue;
            const t3, const t4 = corners(t1.*, t2.*);
            if (trees.contains(t3) and trees.contains(t4)) {
                squares += 1;
            }
        }
    }
    return squares / 2;
}

pub fn corners2(t1: Tree, t2: Tree) struct {Tree, Tree} {
    const v: Tree = .{.x=(t2.x - t1.x), .y=(t2.y - t1.y)};
    const t3: Tree = .{.x = (t2.x - v.y), .y = (t2.y + v.x)};
    const t4: Tree = .{.x = (t3.x - v.x), .y = (t3.y - v.y)};
    return .{t3, t4};
}

pub fn part2(trees: Forest, _: std.mem.Allocator) u64 {
    var squares: u64 = 0;
    var it1 = trees.keyIterator();
    while (it1.next()) |t1| {
        var it2 = trees.keyIterator();
        while (it2.next()) |t2| {
            if (t1 == t2) {
                continue;
            }
            const t3, const t4 = corners2(t1.*, t2.*);
            if (trees.contains(t3) and trees.contains(t4)) {
                squares += 1;
                // show([4]Tree{t1.*, t2.*, t3, t4});
            }
        }
    }
    return squares / 4;
}

pub fn show(trees: [4]Tree) void {
    var grid: [30]u8 = @splat('.');
    for (0..5) |x| {
        grid[6*x + 5] = '\n';
    }
    for (trees, 1..) |t, n| {
        grid[@intCast(t.x + 6*t.y)] = '0' + @as(u8, @intCast(n));
    }
    std.debug.print("{s}", .{grid});
    std.debug.print("-------------\n", .{});
}

test "p1" {
    const in1 = 
    \\#.#.#
    \\.....
    \\#.#.#
    \\.....
    \\#.#.#
    ;
    const alloc = std.testing.allocator;
    var trees = try parse(in1, alloc);
    defer trees.deinit(alloc);
    try std.testing.expectEqual(6, part2(trees, alloc));

    const in2 = 
        \\#.###
        \\.##.#
        \\##.##
        \\.#.#.
        \\.##.#
        ;
    var t2 = try parse(in2, alloc);
    defer t2.deinit(alloc);
    try std.testing.expectEqual(5, part2(t2, alloc));

    const in3 = 
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
        ;
    var t3 = try parse(in3, alloc);
    defer t3.deinit(alloc);
    try std.testing.expectEqual(196, part2(t3, alloc));
}
