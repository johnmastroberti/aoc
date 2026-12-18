const std = @import("std");
const Io = std.Io;

const aoc = @import("aoc");

const days = [_]type {
    @import("day1.zig"),
    @import("day2.zig"),
    @import("day3.zig"),
    @import("day4.zig"),
    @import("day5.zig"),
    @import("day6.zig"),
    @import("day7.zig"),
    @import("day8.zig"),
    @import("day9.zig"),
    @import("day10.zig"),
};

pub fn main(init: std.process.Init) !void {
    const arena: std.mem.Allocator = init.arena.allocator();

    const io = init.io;

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_file_writer: Io.File.Writer = .init(.stdout(), io, &stdout_buffer);
    const stdout_writer = &stdout_file_writer.interface;

    try stdout_writer.print("Day\tPart 1\tPart 2\n", .{});
    inline for (days, 1..) |Day, N| {
        if (aoc.runDay(Day, N, arena, io)) |parts| {
            try stdout_writer.print("{}", .{N});
            try do_print(stdout_writer, parts[0]);
            try do_print(stdout_writer, parts[1]);
            try stdout_writer.print("\n", .{});
        } else |err| {
            std.debug.dumpErrorReturnTrace(@errorReturnTrace().?);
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
