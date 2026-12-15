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
                    return;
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
    const ParseError = error { BadFormat };
    var graph: GridGraph = .{};
    errdefer graph.deinit(gpa);
    var lines = std.mem.splitScalar(u8, input, '\n');
    while (lines.next()) |line| {
        if (line.len == 0) continue;
        const dash = std.mem.findScalar(u8, line, '-') orelse return ParseError.BadFormat;
        const from = try std.fmt.parseInt(u32, line[0..dash], 10);
        const tolist = line[dash+1..line.len];
        var to_it = std.mem.splitScalar(u8, tolist, ',');
        while (to_it.next()) |to_str| {
            const to = try std.fmt.parseInt(u32, to_str, 10);
            graph.insert(gpa, from, to) catch |err| {
                std.debug.print("Insert failed on {}, {}\n", .{from, to});
                return err;
            };
        }
    }

    return graph;
}

pub fn part1(graph: ParseOut, gpa: std.mem.Allocator) !u64 {
    const corners = try graph.corners();
    var scores = try flood_fill(graph, gpa, &corners);
    defer scores.deinit(gpa);

    var max_id: u32 = 0;
    var max_score: u32 = 0;
    var it = scores.iterator();
    while (it.next()) |entry| {
        if (entry.value_ptr.* > max_score) {
            max_score = entry.value_ptr.*;
            max_id = entry.key_ptr.*;
        }
    }

    return max_id;
}

pub fn part2(graph: ParseOut, gpa: std.mem.Allocator) !u64 {
    // Flood from IDs 1, 2, 3 to ID 2026
    // Number of generations required is the taxicab distance metric from
    // 1,2,3 to 2026
    // System of equations for coordinates of 2026
    _ = try flood_fill(graph, gpa, &[_]u32{2026});
    // Not enough information from this method to settle on a unique solution
    // I got 8 possible solutions, tried them all until I found the correct one
    return 0;
}

fn flood_fill(graph: ParseOut, gpa: std.mem.Allocator, origins: []const u32) 
    !std.AutoHashMapUnmanaged(u32, u32) {
    // Floods graph from each ID in origins, and return a hash map with the
    // distance of each ID from the closest origin point
    var visited: std.AutoHashMapUnmanaged(u32, u32) = .empty;
    errdefer visited.deinit(gpa);
    var to_visit: std.Deque(u32) = .empty;
    defer to_visit.deinit(gpa);
    var to_visit_set: std.AutoHashMapUnmanaged(u32, void) = .empty;
    defer to_visit_set.deinit(gpa);
    for (origins) |o| {
        try to_visit.pushBack(gpa, o);
        try to_visit_set.put(gpa, o, {});
        try visited.put(gpa, o, 0);
    }
    while (to_visit.popFront()) |node| {
        _ = to_visit_set.remove(node);
        for (graph.nodes.get(node).?) |connection| {
            if (connection) |c| {
                if (!visited.contains(c) and !to_visit_set.contains(c)) {
                    try to_visit.pushBack(gpa, c);
                    try to_visit_set.put(gpa, c, {});
                    try visited.put(gpa, c, visited.get(node).? + 1);
                }
            }
        }
    }

    return visited;
}

