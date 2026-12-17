const std = @import("std");
const Io = std.Io;

const aoc = @import("aoc");
const day1 = @import("day1.zig");
const day2 = @import("day2.zig");
const day3 = @import("day3.zig");
const day4 = @import("day4.zig");
const day5 = @import("day5.zig");
const day6 = @import("day6.zig");
const day7 = @import("day7.zig");
const day8 = @import("day8.zig");

pub fn main(init: std.process.Init) !void {
    const arena: std.mem.Allocator = init.arena.allocator();

    const io = init.io;

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_file_writer: Io.File.Writer = .init(.stdout(), io, &stdout_buffer);
    const stdout_writer = &stdout_file_writer.interface;

    const days = [_]type{
        day1,
        day2,
        day3,
        day4,
        day5,
        day6,
        day7,
        day8,
    };
    try stdout_writer.print("Day\tPart 1\tPart 2\n", .{});
    inline for (days, 1..) |Day, N| {
        if (aoc.runDay(Day, N, arena, io)) |parts| {
            try stdout_writer.print("{}", .{N});
            try do_print(stdout_writer, parts[0]);
            try do_print(stdout_writer, parts[1]);
            try stdout_writer.print("\n", .{});
        } else |err| {
            try stdout_writer.print("{}\tFAILED: {any}\n", .{N, err});
        }
        try stdout_writer.flush();
    }
}

fn do_print(w: *Io.Writer, value: anytype) !void {
    const T = @TypeOf(value);
    switch(@typeInfo(T)) {
        .@"struct" => |s| {
            for (s.decl_names) |f| {
                if (std.mem.eql(u8, f, "format"))
                    try w.print("\t{f}", .{value});
            }
        },
        else => {
            try w.print("\t{}", .{value});
        },
    }
}

test "p1" {
    const gpa = std.testing.allocator;
    var input = try day5.parse("[9] [*9] [/2] [1->9] [oct] [bksp]", gpa);

    defer input.deinit(gpa);
    try std.testing.expectEqual(4268, day5.part1(input, gpa));
}
