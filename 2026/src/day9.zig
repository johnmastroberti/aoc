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

    pub fn has(c: Cell, d: Dir) bool {
        return switch (c) {
            .obstruction => false,
            .damaged => false,
            .trace => |t| t[0] == d or t[1] == d,
        };
    }

    pub fn blocks(c: Cell, d: Dir) bool {
        return switch (c) {
            .obstruction => true,
            .damaged => false,
            .trace => |t| t[0] != d and t[1] != d,
        };
    }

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

    pub fn fix(n: Neighbors) ?Cell {
        // If these neighbors fix the cell in the middle, return that cell
        
        // Case 1: fixed by two neighbors pointing to center
        if (n.up.has(.Down) and n.down.has(.Up)) {
            return .{ .trace = .{ .Up, .Down } };
        } else if (n.up.has(.Down) and n.left.has(.Right)) {
            return .{ .trace = .{ .Up, .Left } };
        } else if (n.up.has(.Down) and n.right.has(.Left)) {
            return .{ .trace = .{ .Up, .Right } };
        } else if (n.down.has(.Up) and n.left.has(.Right)) {
            return .{ .trace = .{ .Down, .Left } };
        } else if (n.down.has(.Up) and n.right.has(.Left)) {
            return .{ .trace = .{ .Down, .Right } };
        } else if (n.left.has(.Right) and n.right.has(.Left)) {
            return .{ .trace = .{ .Left, .Right } };
        }

        // Case 2: Two neighbors are blocking
        if (n.up.blocks(.Down) and n.down.blocks(.Up)) {
            return .{ .trace = .{ .Left, .Right } };
        } else if (n.up.blocks(.Down) and n.left.blocks(.Right)) {
            return .{ .trace = .{ .Down, .Right } };
        } else if (n.up.blocks(.Down) and n.right.blocks(.Left)) {
            return .{ .trace = .{ .Down, .Left } };
        } else if (n.down.blocks(.Up) and n.left.blocks(.Right)) {
            return .{ .trace = .{ .Up, .Right } };
        } else if (n.down.blocks(.Up) and n.right.blocks(.Left)) {
            return .{ .trace = .{ .Up, .Left } };
        } else if (n.left.blocks(.Right) and n.right.blocks(.Left)) {
            return .{ .trace = .{ .Up, .Down } };
        }

        return null;
    }
};

const GuessError = error { Incomplete, Inconsistent };

const Grid = struct {
    cells: std.ArrayList(Cell) = .empty,
    width: u64 = 0,
    height: u64 = 0,

    const Error = error { OutOfBounds };

    pub fn deinit(g: *Grid, gpa: std.mem.Allocator) void {
        return g.cells.deinit(gpa);
    }

    pub fn clone(g: Grid, gpa: std.mem.Allocator) !Grid {
        return .{ 
            .cells = try g.cells.clone(gpa),
            .width = g.width,
            .height = g.height,
        };
    }

    pub fn first_damaged(g: Grid) ?*Cell {
        for (g.cells.items) |*c| {
            switch (c.*) {
                .damaged => return c,
                else => continue,
            }
        }
        return null;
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
            .up = g.get(row-%1, col) catch .{ .obstruction = {} },
            .down = g.get(row+1, col) catch .{ .obstruction = {} },
            .left = g.get(row, col-%1) catch .{ .obstruction = {} },
            .right = g.get(row, col+1) catch .{ .obstruction = {} },
        };
    }

    pub fn score(g: Grid) !u64 {
        var total: u64 = 0;
        for (0..g.height) |row| {
            for (0..g.width) |col| {
                const cell = g.get(row, col) catch unreachable;
                const char = try cell.char();
                const base_time: u64 = switch(char) {
                    '|' => 2,
                    '-' => 3,
                    'F' => 5,
                    '7' => 7,
                    'L' => 11,
                    'J' => 13,
                    else => 0,
                };
                const position_factor = 1 + row + 1000 * col;
                total += base_time * position_factor;
            }
        }
        return total;
    }

    pub fn check(g: Grid, gpa: std.mem.Allocator) !void {
        // Returns void if the grid is complete and consistent
        // Otherwise, returns an error
        if (g.first_damaged()) |_| {
            return GuessError.Incomplete;
        }
        // Trace from top left corner through height*width nodes, see if we
        // visit every cell
        var visited: std.ArrayList(bool) = .empty;
        defer visited.deinit(gpa);
        try visited.appendNTimes(gpa, false, g.width * g.height);
        var curr: *Cell = &g.cells.items[0];
        var prev_dir: Dir = .Up;
        var row: usize = 0;
        var col: usize = 0;
        for (0..(g.width * g.height)) |_| {
            visited.items[row * g.width + col] = true;
            switch (curr.*) {
                .trace => |t| {
                    if (t[0] == prev_dir.invert()) {
                        prev_dir = t[1];
                    } else if (t[1] == prev_dir.invert()) {
                        prev_dir = t[0];
                    } else {
                        return GuessError.Inconsistent;
                    }
                    switch (prev_dir) {
                        .Up => row -%= 1,
                        .Down => row += 1,
                        .Left => col -%= 1,
                        .Right => col += 1,
                    }
                    curr = g.getPtr(row, col) 
                        catch return GuessError.Inconsistent;
                },
                else => return GuessError.Inconsistent,
            }
        }
        if (!std.mem.allEqual(bool, visited.items, true) or 
            curr != g.getPtr(0, 0) catch unreachable) {
            return GuessError.Inconsistent;
        }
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
    try deduce_cells(grid);
    return try grid.score();
}

fn deduce_cells(grid: Grid) !void {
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
}

fn fix_cell(grid: Grid, row: u64, col: u64) !bool {
    const cell_ptr = try grid.getPtr(row, col);
    switch (cell_ptr.*) {
        .damaged => {
            const neighbors = grid.neighbors(row, col);
            if (neighbors.fix()) |c| {
                cell_ptr.* = c;
                return true;
            } else {
                return false;
            }
        },
        else => return false,
    }
}

pub fn part2(grid: ParseOut, gpa: std.mem.Allocator) !u64 {
    try guess_complete(grid, gpa);
    return try grid.score();
}


fn guess_complete(grid: Grid, gpa: std.mem.Allocator) !void {
    // Tries all possibilities for the first damaged trace,
    // and then tries to deduce the rest of the traces
    var scratch: Grid = try grid.clone(gpa);
    defer scratch.deinit(gpa);
    const first_damaged = scratch.first_damaged() 
        orelse return GuessError.Inconsistent;
    const options = "-|FJL7";
    for (options) |o| {
        first_damaged.* = Cell.parse(o) catch unreachable;
        try deduce_cells(scratch);
        std.debug.print("{f}", .{ scratch });
        if (scratch.check(gpa)) |_| {
            // This grid is complete and consistent, transfer up to caller
            @memcpy(grid.cells.items, scratch.cells.items);
            return;
        } else |err| {
            switch (err) {
                GuessError.Incomplete => {
                    std.debug.print("Incomplete\n", .{});
                    if (guess_complete(scratch, gpa)) |_| {
                        @memcpy(grid.cells.items, scratch.cells.items);
                        return;
                    } else |err2| {
                        return err2;
                    }
                    
                },
                GuessError.Inconsistent => {
                    std.debug.print("Inconsistent\n", .{});
                    // Need to roll back our guess
                    @memcpy(scratch.cells.items, grid.cells.items);
                },
                else => return GuessError.Inconsistent,
            }
        }
    }
    return GuessError.Inconsistent;
}
