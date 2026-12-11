const std = @import("std");
const aoc = @import("aoc");

const GridGraph = struct {
    const Error = error { TooManyCorners, TooManyEdges };

    nodes: std.AutoHashMapUnmanaged(u32, [4]?u32) = .empty,

    pub fn insert(self: *GridGraph, gpa: std.mem.Allocator,
        from: u32, to: u32) !void {
        try self.insert_oneway(gpa, from, to);
        try self.insert_oneway(gpa, to, from);
    }

    pub fn insert_oneway(self: *GridGraph, gpa: std.mem.Allocator,
        from: u32, to: u32) !void {
        if (self.nodes.getPtr(from)) |connections| {
            for (connections) |*c_ptr| {
                if (c_ptr.*) |_| {
                    continue;
                } else {
                    c_ptr.* = to;
                }
            }
            return Error.TooManyEdges;
        } else {
            try self.nodes.put(gpa, from, .{to, null, null, null});
        }
    }
    
    pub fn corners(self: GridGraph) ![4]u32 {
        var it = self.nodes.iterator();
        var result: [4]u32 = @splat(0);
        var i: usize = 0;
        while (it.next()) |entry| {
            const id_ptr = entry.key_ptr;
            const connected_ptr = entry.value_ptr;
            if (connected_ptr.*[2] == null) {
                if (i >= 4) {
                    return Error.TooManyCorners;
                }
                result[i] = id_ptr.*;
                i += 1;
            }
        }
        return result;
    }

    pub fn deinit(self: *GridGraph, gpa: std.mem.Allocator) void {
        return self.nodes.deinit(gpa);
    }
};

const ParseOut = GridGraph;

pub fn parse(input: []const u8, gpa: std.mem.Allocator) !ParseOut {
    _ = input;
    var graph: GridGraph = .{};
    errdefer graph.deinit(gpa);
    try graph.insert(gpa,1,2);
    try graph.insert(gpa,3,4);
    return graph;
}

pub fn part1(graph: ParseOut, gpa: std.mem.Allocator) u64 {
    _ = gpa;
    const corners: [4]u32 = graph.corners() catch @splat(0);
    return corners[0];
}

pub fn part2(graph: ParseOut, gpa: std.mem.Allocator) u64 {
    _ = graph;
    _ = gpa;
    return 0;
}

