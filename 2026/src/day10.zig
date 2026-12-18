const std = @import("std");
const aoc = @import("aoc");

const Vec2 = struct {
    x: usize = 0,
    y: usize = 0,
};

const Maze = struct {
    grid: std.ArrayList(u8) = .empty,
    width: u32 = 0,
    height: u32 = 0,
    robots: std.ArrayList(Vec2) = .empty,
    shelters: std.ArrayList(Vec2) = .empty,

    pub fn get(maze: Maze, row: usize, col: usize) ?u8 {
        const index = row * maze.width + col;
        if (index >= maze.grid.items.len) {
            return null;
        } else {
            return maze.grid.items[index];
        }
    }

    pub fn parse(input: []const u8, gpa: std.mem.Allocator) !Maze {
        var maze: Maze = .{};
        errdefer maze.deinit(gpa);
        var x: u32 = 0;
        var y: u32 = 0;
        for (input) |c| {
            switch (c) {
                '\n' => {
                    maze.width = x;
                    x = 0;
                    maze.height += 1;
                    y += 1;
                    continue;
                },
                '@' => try maze.robots.append(gpa, .{.x=x, .y=y}),
                'S' => try maze.shelters.append(gpa, .{.x=x, .y=y}),
                else => {},
            }
            x += 1;
            try maze.grid.append(gpa, c);
        }
        if (input[input.len-1] != '\n')
            maze.height += 1;
        return maze;
    }

    pub fn deinit(self: *Maze, gpa: std.mem.Allocator) void {
        self.grid.deinit(gpa);
        self.robots.deinit(gpa);
        self.shelters.deinit(gpa);
    }
};

const Mazes = struct {
    list: std.ArrayList(Maze) = .empty,

    pub fn add(self: *Mazes, input: []const u8, gpa: std.mem.Allocator) !void {
        var maze = try Maze.parse(input, gpa);
        errdefer maze.deinit(gpa);
        try self.list.append(gpa, maze);
    }

    pub fn deinit(self: *Mazes, gpa: std.mem.Allocator) void {
        for (self.list.items) |*maze| {
            maze.deinit(gpa);
        }
        self.list.deinit(gpa);
    }
};

const ParseOut = Mazes;

pub fn parse(input: []const u8, gpa: std.mem.Allocator) !ParseOut {
    var mazes: Mazes = .{};
    errdefer mazes.deinit(gpa);
    var chunks = std.mem.splitSequence(u8, input, "\n\n");
    while (chunks.next()) |chunk| {
        try mazes.add(chunk, gpa);
    }
    return mazes;
}

pub fn part1(mazes: ParseOut, gpa: std.mem.Allocator) !u64 {
    var distances: std.ArrayList(u64) = .empty;
    defer distances.deinit(gpa);
    for (mazes.list.items) |maze| {
        try distances.append(gpa, try shortest_distance(maze, gpa));
    }
    return aoc.reduce(u64, distances.items, @as(u64, 1), {}, struct {
        pub fn mult(_: void, init: u64, x: u64) u64 {
            return init * x;
        }
    }.mult);
}

fn shortest_distance(maze: Maze, gpa: std.mem.Allocator) !u64 {
    var total: u64 = 0;
    for (maze.robots.items) |start| {
        total += try dijkstra(maze, gpa, start);
    }
    return total;
}

fn compareFn(
    dist: *const std.AutoHashMapUnmanaged(struct{usize, usize}, u64),
    a: Vec2,
    b: Vec2) std.math.Order {
    const da = dist.get(.{a.x, a.y}) orelse std.math.maxInt(usize);
    const db = dist.get(.{b.x, b.y}) orelse std.math.maxInt(usize);
    return std.math.order(da, db);
}

fn get_minimal_node(comptime T: type,
    queue: std.AutoHashMapUnmanaged(T, void), 
    dist: std.AutoHashMapUnmanaged(T, u64)
    ) T {
    var it = queue.keyIterator();
    var min_element: T = undefined;
    var min_value: u64 = std.math.maxInt(u64);
    while (it.next()) |k| {
        const d = dist.get(k.*).?;
        if (d < min_value) {
            min_value = d;
            min_element = k.*;
        }
    }
    return min_element;
}

fn dijkstra(maze: Maze, gpa: std.mem.Allocator, start: Vec2) !u64 {
    var dist: std.AutoHashMapUnmanaged(struct{usize, usize}, u64) = .empty;
    defer dist.deinit(gpa);
    var prev: std.AutoHashMapUnmanaged(struct{usize, usize}, ?struct{usize, usize}) = .empty;
    defer prev.deinit(gpa);
    var queue: std.AutoHashMapUnmanaged(struct{usize, usize}, void) = .empty;
    defer queue.deinit(gpa);

    for (0..maze.height) |y| {
        for (0..maze.width) |x| {
            if (maze.get(y, x).? != '#') {
                if (x == start.x and y == start.y) {
                    try dist.put(gpa, .{x, y}, 0);
                } else {
                    try dist.put(gpa, .{x, y}, std.math.maxInt(u64));
                }
                try prev.put(gpa, .{x, y}, null);
                try queue.put(gpa, .{x, y}, {});
            }
        }
    }

    while (queue.count() != 0) {
        const u = get_minimal_node(struct{usize, usize}, queue, dist);
        _ = queue.remove(u);
        if ('S' == maze.get(u[1], u[0]).?) {
            return dist.get(u).?;
        }
        const candidates = [_]struct{usize, usize}{
            .{ u[0] + 1, u[1] + 0 },
            .{ u[0] - 1, u[1] + 0 },
            .{ u[0] + 0, u[1] + 1 },
            .{ u[0] + 0, u[1] - 1 }
        };
        for (candidates) |v| {
            if ('#' == maze.get(v[1], v[0]).?)
                continue;
            const alt = dist.get(u).? + 1;
            if (alt < dist.get(v).?) {
                try dist.put(gpa, v, alt);
                try prev.put(gpa, v, u);
            }
        }
    }

    return error{ PathNotFound }.PathNotFound;
}

pub fn part2(mazes: ParseOut, gpa: std.mem.Allocator) !u64 {
    var distances: std.ArrayList(u64) = .empty;
    defer distances.deinit(gpa);
    for (mazes.list.items) |maze| {
        try distances.append(gpa, try broadcast_distance(maze, gpa));
    }
    return aoc.reduce(u64, distances.items, @as(u64, 1), {}, struct {
        pub fn mult(_: void, init: u64, x: u64) u64 {
            return init * x;
        }
    }.mult);
}

fn State(comptime n: comptime_int) type {
    return [n][2]usize;
}

fn broadcast_distance(maze: Maze, gpa: std.mem.Allocator) !u64 {
    inline for (1..13) |N| {
        if (std.mem.countScalar(u8, maze.grid.items, '@') == N) {
            return try broadcast_distance_impl(N, maze, gpa);
        }
    }
    return error { TooManyRobots }.TooManyRobots;
}

fn broadcast_distance_impl(
    comptime N: comptime_int, // number of robots
    maze: Maze, 
    gpa: std.mem.Allocator) !u64 {
    const St = State(N);
    var g_score: std.AutoHashMapUnmanaged(St, u64) = .empty;
    defer g_score.deinit(gpa);
    var f_score: std.AutoHashMapUnmanaged(St, u64) = .empty;
    defer f_score.deinit(gpa);

    var reachable: std.AutoHashMapUnmanaged(St, void) = .empty;
    defer reachable.deinit(gpa);

    // Starting configuration reachable with distance zero
    var start: St = @splat(@splat(0));
    var end: St = @splat(@splat(0));
    var n_robots: usize = 0;
    var n_shelters: usize = 0;
    for (0..maze.height) |y| {
        for (0..maze.width) |x| {
            switch(maze.get(y, x).?) {
                '@' => {
                    start[n_robots][0] = x;
                    start[n_robots][1] = y;
                    n_robots += 1;
                },
                'S' => {
                    end[n_shelters][0] = x;
                    end[n_shelters][1] = y;
                    n_shelters += 1;
                },
                else => continue,
            }
        }
    }
    std.debug.assert(n_robots == N);
    std.debug.assert(n_shelters == N);

    try g_score.put(gpa, start, 0);
    try f_score.put(gpa, start, heuristic(N, start, end));
    try reachable.put(gpa, start, {});

    var max_distance: usize = 0;
    while (reachable.count() != 0) {
        const u = get_minimal_node(St, reachable, f_score);
        if (g_score.get(u).? > max_distance) {
            max_distance = g_score.get(u).?;
            std.debug.print("max_distance = {}\n",
                .{ g_score.get(u).? });
        }
        if (end_reached(N, maze, u))
            return g_score.get(u).?;
        _ = reachable.remove(u);

        const steps = [_]struct{i8, i8} {
            .{ 1, 0 },
            .{ -1, 0 },
            .{ 0, 1 },
            .{ 0, -1 },
        };
        const alt = g_score.get(u).? + 1;
        for (steps) |step| {
            const v = do_step(N, maze, u, step);
            if (std.meta.eql(u, v)) continue;
            const dv = g_score.get(v) orelse std.math.maxInt(u64);
            if (alt < dv) {
                try g_score.put(gpa, v, alt);
                try f_score.put(gpa, v, alt + heuristic(N, v, end));
                try reachable.put(gpa, v, {});
            }
        }
    }

    return error { NoPathFound }.NoPathFound;
}

fn end_reached(comptime N: comptime_int, maze: Maze, u: State(N)) bool {
    for (0..N) |n| {
        if (maze.get(u[n][1], u[n][0]) != 'S') return false;
    }
    return true;
}

fn do_step(
    comptime N: comptime_int,
    maze: Maze, u: State(N), 
    step: struct{i8, i8}) State(N) {
    var v = u;
    for (0..N) |n| {
        const x = switch(step[0]) {
            1 => u[n][0] + 1,
            -1 => u[n][0] - 1,
            else => u[n][0],
        };
        const y = switch(step[1]) {
            1 => u[n][1] + 1,
            -1 => u[n][1] - 1,
            else => u[n][1],
        };
        if (maze.get(y, x).? != '#') {
            v[n][0] = x;
            v[n][1] = y;
        }
    }
    return v;
}

fn heuristic(comptime N: comptime_int, start: State(N), end: State(N)) u64 {
    var max_x: u64 = 0;
    var max_y: u64 = 0;
    for (0..N) |n| {
        max_x = @max(max_x, end[n][0] - start[n][0]);
        max_y = @max(max_y, end[n][1] - start[n][1]);
    }
    return max_x + max_y;
}

fn display(comptime N: comptime_int, maze: Maze, u: State(N)) {

}
