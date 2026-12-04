const std = @import("std");
const aoc = @import("aoc");

const Run = struct {
    value: u32,
    runlen: u32,

    fn lessThan(_: void, r1: Run, r2: Run) bool {
        return r1.runlen < r2.runlen;
    }
};

pub fn parse(input: []const u8, gpa: std.mem.Allocator) !std.ArrayList(Run) {
    var ids: std.ArrayList(u32) = .empty;
    defer ids.deinit(gpa);
    var lines = std.mem.splitScalar(u8, input, '\n');
    while (lines.next()) |line| {
        if (line.len == 0) continue;
        try ids.append(gpa, try std.fmt.parseInt(u32, line, 10));
    }

    std.sort.pdq(u32, ids.items, {}, std.sort.asc(u32));
    var runs: std.ArrayList(Run) = .empty;
    try runs.append(gpa, .{.value=ids.items[0], .runlen=1});
    for (ids.items[1..]) |id| {
        const prev = runs.items[runs.items.len-1];
        if (id == prev.value) {
            runs.items[runs.items.len-1].runlen += 1;
        } else {
            try runs.append(gpa, .{.value=id, .runlen=1});
        }
    }

    std.sort.pdq(Run, runs.items, {}, Run.lessThan);
    return runs;
}

fn mult(_:void, lhs: u64, rhs: Run) u64 {
    return lhs * rhs.value;
}

pub fn part1(runs: std.ArrayList(Run), _: std.mem.Allocator) u64 {
    const top3 = runs.items[runs.items.len-3..];
    return aoc.reduce(Run, top3, @as(u64, 1), {}, mult);
}

pub fn part2(runs: std.ArrayList(Run), _: std.mem.Allocator) u64 {
    const bottom3 = runs.items[0..3];
    return aoc.reduce(Run, bottom3, @as(u64, 1), {}, mult);
}
