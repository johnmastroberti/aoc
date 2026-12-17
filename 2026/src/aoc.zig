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

pub fn runDay(comptime Day: type, day_num: u32, gpa: std.mem.Allocator, io: std.Io) 
    !struct{UnwrappedReturnType(@TypeOf(Day.part1)),
        UnwrappedReturnType(@TypeOf(Day.part2))} {
    var buffer: [1024]u8 = undefined;
    const filename = try std.mem.print(&buffer, "input/day{}.txt", .{day_num});
    var text = try readFile(filename, gpa, io);
    defer text.deinit(gpa);
    var input = try Day.parse(text.items, gpa);
    defer input.deinit(gpa);
    const part1 = try call_part(Day.part1, input, gpa);
    const part2 = try call_part(Day.part2, input, gpa);
    return .{part1, part2};
}

fn UnwrappedReturnType(F: type) type {
    const R = switch (@typeInfo(F)) {
        .@"fn" => |fun| fun.return_type orelse unreachable,
        else => unreachable,
    };
    return switch (@typeInfo(R)) {
        .error_union => |E| E.payload,
        else => R
    };
}

fn call_part(comptime partfn: anytype, input: anytype, gpa: anytype) 
    !UnwrappedReturnType(@TypeOf(partfn)) {
    const Part = @typeInfo(@TypeOf(partfn));
    switch (@typeInfo(Part.@"fn".return_type.?)) {
        .error_union => {
            return try partfn(input, gpa);
        },
        else => return partfn(input, gpa),
    }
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

pub fn unique(comptime T: type, values: []T) []T {
    // Moves repeated duplicate elements of values to the end of
    // the slice. Returns the sub-slice that has duplicate values
    // removed.
    if (values.len < 2) return values;

    var n: usize = 0;
    for (0..(values.len-1)) |_| {
        if (values[n] != values[n+1]) {
            n += 1;
            continue;
        }
        std.mem.rotate(T, values[(n+1)..values.len], 1);
    }
    return values[0..(n+1)];
}
