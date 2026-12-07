//! By convention, root.zig is the root source file when making a package.
const std = @import("std");
const Io = std.Io;

pub const TestError = error { Test };

pub fn readFile(filename: []const u8, gpa: std.mem.Allocator, io: std.Io) !std.ArrayList(u8) {
    const cwd = std.Io.Dir.cwd();
    const file = try cwd.openFile(io, filename, .{});
    defer file.close(io);
    var buffer: [4096]u8 = undefined;
    var reader = file.reader(io, &buffer);
    var contents: std.ArrayList(u8) = .empty;
    try reader.interface.appendRemaining(gpa, &contents, .unlimited);
    return contents;
}

pub fn runDay(comptime Day: type, day_num: u32, gpa: std.mem.Allocator, io: std.Io) !struct{u64, u64} {
    var buffer: [1024]u8 = undefined;
    const filename = try std.mem.print(&buffer, "input/day{}.txt", .{day_num});
    var text = try readFile(filename, gpa, io);
    defer text.deinit(gpa);
    var input = try Day.parse(text.items, gpa);
    defer input.deinit(gpa);
    const part1 = Day.part1(input, gpa);
    const part2 = Day.part2(input, gpa);
    return .{part1, part2};
}

pub fn reduce(comptime T: type, values: []const T, init: anytype, 
    context: anytype,
    op: ?fn(@TypeOf(context), @TypeOf(init), T) @TypeOf(init)) @TypeOf(init) {
    const plus = op orelse struct {
        fn inner(_: @TypeOf(context), lhs:@TypeOf(init), rhs:T) @TypeOf(init) {
            return lhs + rhs;
        }
    }.inner;
    var result = init;
    for (values) |value| {
        result = plus(context, result, value);
    }
    return result;
}

pub fn adjacent_transform_reduce(
    comptime T: type, values: []const T,
    init: anytype, 
    adj_op: fn(T, T) T, 
    reduce_op: ?fn(@TypeOf(init), T) @TypeOf(init)) @TypeOf(init) {
    const plus = reduce_op orelse struct {
        fn inner(lhs:@TypeOf(init), rhs:T) @TypeOf(init) {
            return lhs + rhs;
        }
    }.inner;
    var result = init;
    for (0..(values.len-1)) |n| {
        result = plus(result, adj_op(values[n], values[n+1]));
    }
    return result;
}

/// This is a documentation comment to explain the `printAnotherMessage` function below.
///
/// Accepting an `Io.Writer` instance is a handy way to write reusable code.
pub fn printAnotherMessage(writer: *Io.Writer) Io.Writer.Error!void {
    try writer.print("Run `zig build test` to run the tests.\n", .{});
}

pub fn add(a: i32, b: i32) i32 {
    return a + b;
}

test "basic add functionality" {
    try std.testing.expect(add(3, 7) == 10);
}
