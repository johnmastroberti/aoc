const std = @import("std");
const aoc = @import("aoc");

const Dir = enum {
    Up, Down, Left, Right,

    pub fn invert(d: Dir) Dir {
        return switch (d) {
            .Up => .Down,
            .Down => .Up,
            .Left => .Right,
            .Right => .Left,
        };
    }
};

const Cell = union(enum) {
    obstruction: void,
    damaged: void,
    trace: struct{Dir, Dir},

    pub const Error = error { InvalidCharacter, InvalidCell };
    pub fn parse(c: u8) !Cell {
        return switch (c) {
            '#' => .{ .obstruction = {} },
            '.' => .{ .damaged = {} },
            '|' => .{ .trace = .{ .Up, .Down } },
            '-' => .{ .trace = .{ .Left, .Right } },
            'F' => .{ .trace = .{ .Down, .Right } },
            '7' => .{ .trace = .{ .Down, .Left } },
            'J' => .{ .trace = .{ .Up, .Left } },
            'L' => .{ .trace = .{ .Up, .Right } },
            else => Error.InvalidCharacter,
        };
    }

    pub fn char(c: Cell) !u8 {
        return switch (c) {
            .obstruction => '#',
            .damaged => '.',
            .trace => |t| switch (t[0]) {
                .Up => switch (t[1]) {
                    .Up => Error.InvalidCell,
                    .Down => '|',
                    .Left => 'J',
                    .Right => 'L',
                },
                .Down => switch (t[1]) {
                    .Up => '|',
                    .Down => Error.InvalidCell,
                    .Left => '7',
                    .Right => 'F',
                },
                .Left => switch (t[1]) {
                    .Up => 'J',
                    .Down => '7',
                    .Left => Error.InvalidCell,
                    .Right => '-',
                },
                .Right => switch (t[1]) {
                    .Up => 'L',
                    .Down => 'F',
                    .Left => '-',
                    .Right => Error.InvalidCell,
                },
            }
        };
    }
};

const Neighbors = struct {
    up: Cell = .{ .obstruction = {} },
    down: Cell = .{ .obstruction = {} },
    left: Cell = .{ .obstruction = {} },
    right: Cell = .{ .obstruction = {} },

    pub fn candidates(n: Neighbors) u8 {
        var result: u8 = 0;
        if (n.up) |_| result += 1;
        if (n.down) |_| result += 1;
        if (n.left) |_| result += 1;
        if (n.right) |_| result += 1;
        return result;
    }
};

const Grid = struct {
    cells: std.ArrayList(Cell) = .empty,
    width: u64 = 0,
    height: u64 = 0,

    const Error = error { OutOfBounds };

    pub fn deinit(g: *Grid, gpa: std.mem.Allocator) void {
        return g.cells.deinit(gpa);
    }

    pub fn get(g: Grid, row: u64, col: u64) !Cell {
        return (try g.getPtr(row, col)).*;
    }

    pub fn getPtr(g: Grid, row: u64, col: u64) !*Cell {
        if (row >= g.height or col >= g.width) {
            return Error.OutOfBounds;
        }
        return &g.cells.items[row * g.width + col];
    }

    pub fn neighbors(g: Grid, row: u64, col: u64) Neighbors {
        return .{
            .up = g.get(row-1, col) catch .{ .obstruction = {} },
            .down = g.get(row+1, col) catch .{ .obstruction = {} },
            .left = g.get(row, col-1) catch .{ .obstruction = {} },
            .right = g.get(row, col+1) catch .{ .obstruction = {} },
        };
    }

    pub fn format(g: Grid, w: *std.Io.Writer) !void {
        for (0..g.height) |row| {
            for (0..g.width) |col| {
                try w.print("{c}", .{ 
                    (g.get(row, col) catch unreachable).char() 
                        catch return std.Io.Writer.Error.WriteFailed });
            }
            try w.print("\n", .{});
        }
    }
};

const ParseOut = Grid;


const ParseError = error { InconsistentWidth };
pub fn parse(input: []const u8, gpa: std.mem.Allocator) !ParseOut {
    var grid: Grid = .{};
    errdefer grid.deinit(gpa);
    var x: u64 = 0;
    for (input) |c| {
        switch (c) {
            '\n' => {
                if (grid.width == 0) {
                    grid.width = x;
                } else if (grid.width != x) {
                    std.debug.print("Expected width {}, found {}\n", 
                        .{grid.width, x});
                    return ParseError.InconsistentWidth;
                }
                x = 0;
                grid.height += 1;
            },
            else => {
                try grid.cells.append(gpa, try Cell.parse(c));
                x += 1;
            },
        }
    }
    return grid;
}

pub fn part1(grid: ParseOut, gpa: std.mem.Allocator) !u64 {
    _ = gpa;
    var cells_fixed: usize = 1; // make sure loop takes at least one iteration
    while (cells_fixed != 0) {
        cells_fixed = 0;
        for (0..grid.height) |row| {
            for (0..grid.width) |col| {
                if (try fix_cell(grid, row, col)) {
                    cells_fixed += 1;
                }
            }
        }
    }
    std.debug.print("{f}", .{ grid });
    return 0;
}

fn fix_cell(grid: Grid, row: u64, col: u64) !bool {
    const cell_ptr = try grid.getPtr(row, col);
    switch (cell_ptr.*) {
        .damaged => {
            const neighbors = grid.neighbors(row, col);
            switch (neighbors.count()) {
                2 => { // Fix to point to these neighbors
                    if (neighbors.up != null and neighbors.down != null) {
                        cell_ptr.trace = .{ .Up, .Down };
                    } else if (neighbors.up != null and neighbors.left != null) {
                        cell_ptr.trace = .{ .Up, .Left };
                    } else if (neighbors.up != null and neighbors.right != null) {
                        cell_ptr.trace = .{ .Up, .Right };
                    } else if (neighbors.down != null and neighbors.left != null) {
                        cell_ptr.trace = .{ .Down, .Left };
                    } else if (neighbors.down != null and neighbors.right != null) {
                        cell_ptr.trace = .{ .Up, .Right };
                    } else if (neighbors.left != null and neighbors.right != null) {
                        cell_ptr.trace = .{ .Left, .Right };
                    } else {
                        unreachable;
                    }
                    return true;
                },
                3 => { // Fix if two neighbors point to us
                    if (neighbors.up) |up| {
                        if (neighbors.down) |down| {

                        }
                    }
                },
                4 => { // Fix if two neighbors point to us
                    return true;
                },
                else => return false,
            }
        },
        else => return false,
    }
}

pub fn part2(input: ParseOut, gpa: std.mem.Allocator) !u64 {
    _ = input;
    _ = gpa;
    return 0;
}
