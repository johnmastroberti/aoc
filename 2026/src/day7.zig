const std = @import("std");
const aoc = @import("aoc");

pub fn ShortString(comptime maxlen: usize) type { return struct {
    const Self = @This();
    const Error = error { TooBig };
    buffer: [maxlen]u8,
    len: usize,

    pub const empty: Self = .{.buffer = @splat(0), .len = 0};

    pub fn fromSlice(slice: []const u8) !Self {
        var ret: Self = .empty;
        try ret.assign(slice);
        return ret;
    }

    pub fn assign(self: *Self, slice: []const u8) !void {
        if (slice.len > maxlen) {
            return Error.TooBig;
        }
        self.len = slice.len;
        self.buffer = @splat(0);
        @memmove(self.buffer[0..self.len], slice);
    }

    pub fn str(self: *const Self) []const u8 {
        return self.buffer[0..self.len];
    }

    pub fn eql(s1: Self, s2: Self) bool {
        return std.mem.eql(u8, s1.str(), s2.str());
    }

    pub fn format(self: *const Self, w: *std.Io.Writer) !void {
        try w.print("{s}", .{self.str()});
    }
};
}

const Str = ShortString(16);

const Vec2 = struct {
    x: i64,
    y: i64,

    const Error = error { BadFormat };
    pub fn parse(s: []const u8) !Vec2 {
        var it = std.mem.splitScalar(u8, s, ',');
        const x = it.next() orelse return Error.BadFormat;
        const y = it.next() orelse return Error.BadFormat;
        return .{ 
            .x = try std.fmt.parseInt(i64, x, 10),
            .y = try std.fmt.parseInt(i64, y, 10),
        };
    }

    pub fn plus(v1: Vec2, v2: Vec2) Vec2 {
        return .{ .x = v1.x + v2.x, .y = v1.y + v2.y };
    }

    pub fn split(v1: Vec2, v2: Vec2) Vec2 {
        return .{ .x = @divTrunc(v1.x + v2.x, 2), 
            .y = @divTrunc(v1.y + v2.y, 2) };
    }

    pub fn invert(v: Vec2) Vec2 {
        return .{ .x = -v.x, .y = -v.y };
    }

    pub fn format(self: Vec2, w: *std.Io.Writer) !void {
        try w.print("<{}, {}>", .{self.x, self.y});
    }

};


const Relation = union(enum) {
    at: Vec2,
    from: struct { Vec2, Str },
    between: struct { Str, Str },

    const Error = error { BadFormat };
    pub fn parse(input: []const u8) !struct {Str, Relation} {
        var words = std.mem.splitScalar(u8, input, ' ');
        const baseSlice = words.next() orelse return Error.BadFormat;
        const base = try Str.fromSlice(baseSlice);
        _ = words.next();
        const first = words.next() orelse return Error.BadFormat;
        if (std.mem.eql(u8, first, "at")) {
            // A is at X,Y
            const next = words.next() orelse return Error.BadFormat;
            return .{ base, .{ .at = try Vec2.parse(next) } };
        } else if (std.mem.eql(u8, first, "between")) {
            // A is between B and C
            const s1 = words.next() orelse return Error.BadFormat;
            _ = words.next();
            const s2 = words.next() orelse return Error.BadFormat;
            return .{ base, .{ .between = .{ 
                try Str.fromSlice(s1), try Str.fromSlice(s2) } } };
        } else {
            // A is X,Y from B
            const v2 = first;
            _ = words.next();
            const s = words.next() orelse return Error.BadFormat;
            return .{ base, .{ .from = .{ 
                try Vec2.parse(v2), try Str.fromSlice(s) } } };
        }
    }
};

const ParseOut = std.AutoHashMapUnmanaged(Str, Vec2);

pub fn parse(input: []const u8, gpa: std.mem.Allocator) !ParseOut {
    var items: std.ArrayList(struct{Str, Relation}) = .empty;
    defer items.deinit(gpa);

    var lines = std.mem.splitScalar(u8, input, '\n');
    while (lines.next()) |line| {
        if (line.len == 0) continue;
        const s, const r = try Relation.parse(line);
        try items.append(gpa, .{s, r});
    }

    // Check for betweens that indicate equality
    var to_add: std.ArrayList(struct{Str, Str}) = .empty;
    defer to_add.deinit(gpa);
    for (0..items.items.len) |i| {
        for ((i+1)..items.items.len) |j| {
            const base1, const rel1 = items.items[i];
            const base2, const rel2 = items.items[j];
            switch (rel1) {
                .between => |b1| switch (rel2) {
                    .between => |b2| {
                        if (base1.eql(base2)) {
                            if (b1[0].eql(b2[0])) {
                                try to_add.append(gpa, .{b1[1], b2[1]});
                            } else if (b1[1].eql(b2[1])) {
                                try to_add.append(gpa, .{b1[0], b2[0]});
                            } else if (b1[0].eql(b2[1])) {
                                try to_add.append(gpa, .{b1[1], b2[0]});
                            } else if (b1[1].eql(b2[0])) {
                                try to_add.append(gpa, .{b1[0], b2[1]});
                            }
                        } else if (
                            (b1[0].eql(b2[0]) and b1[1].eql(b2[1])) or 
                            (b1[0].eql(b2[1]) and b1[1].eql(b2[0]))) {
                            try to_add.append(gpa, .{base1, base2});
                        }
                    },
                    else => continue,
                },
                else => continue,
            }
        }
    }
    for (to_add.items) |p| {
        try items.append(gpa, .{ p[0], .{ .from = .{ .{ .x = 0, .y = 0 }, p[1] } } });
    }

    return try locate_all(items, gpa);
}

pub fn part1(locations: ParseOut, gpa: std.mem.Allocator) !Vec2 {
    _ = gpa;
    return locations.get(try Str.fromSlice("SHOVEL")) orelse .{.x=0, .y=0};
}

const LError = error { ItemNotFound };

fn locate(input: ParseOut, item: Str) !Vec2 {
    const relation = input.get(item) orelse return LError.ItemNotFound;
    return switch (relation) {
        .at => |v| v,
        .from => |p| p[0].plus(try locate(input, p[1])),
        .between => |p| Vec2.split(try locate(input, p[0]), 
            try locate(input, p[1]))
    };
}

fn locate_backup(input: ParseOut, item: Str,
    using: *std.AutoHashMapUnmanaged(Str, void), gpa: std.mem.Allocator) !Vec2 {
    // item is not a key in input, need to look for relations to invert that
    // involve item
    //std.debug.print("Backup on {s}\n", .{item.str()});
    var it = input.iterator();
    while (it.next()) |entry| {
        const base = entry.key_ptr.*;
        if (using.contains(base)) continue;
        // std.debug.print("{s} -> {any}\n", .{base.str(), entry.value_ptr.*});
        switch (entry.value_ptr.*) {
            .at => continue,
            .from => |from| {
                if (!from[1].eql(item)) continue;
                return from[0].invert().plus(try locate(input, base, using, gpa));
            },
            .between => |b| {
                if (b[0].eql(item)) {
                    const B = try locate(input, base, using, gpa);
                    const P = try locate(input, b[1], using, gpa);
                    return B.plus(B).plus(P.invert());
                } else if (b[1].eql(item)) {
                    const B = try locate(input, base, using, gpa);
                    const P = try locate(input, b[0], using, gpa);
                    return B.plus(B).plus(P.invert());
                } else {
                    continue;
                }
            }
        }
    }
    // std.debug.print("Failed on {s}\n", .{item.str()});
    // print(using.*);
    // std.debug.print("\n", .{});
    return LError.ItemNotFound;
}

fn locate_all(input: std.ArrayList(struct{Str, Relation}), gpa: std.mem.Allocator) 
    !ParseOut {
    var locations: std.AutoHashMapUnmanaged(Str, Vec2) = .empty;
    errdefer locations.deinit(gpa);

    // Start by extracting all absolute positions
    for (input.items) |entry| {
        const base, const relation = entry;
        switch (relation) {
            .at => |v| try locations.put(gpa, base, v),
            else => continue,
        }
    }

    var prev_count: usize = 0;
    while (prev_count != locations.count()) {
        prev_count = locations.count();
        for (input.items) |entry| {
            const base, const relation = entry;
            switch (relation) {
                .at => continue,
                .from => |from| {
                    if (locations.contains(base) and locations.contains(from[1])) {
                        continue;
                    } else if (locations.contains(base)) {
                        try locations.put(gpa, from[1], 
                            from[0].invert().plus(locations.get(base).?));
                        // std.debug.print("Located {s} via from\n", .{from[1].str()});
                    } else if (locations.contains(from[1])) {
                        try locations.put(gpa, base, 
                            from[0].plus(locations.get(from[1]).?));
                        // std.debug.print("Located {s} via from\n", .{base.str()});
                    }
                },
                .between => |between| {
                    const B = locations.get(base);
                    const P1 = locations.get(between[0]);
                    const P2 = locations.get(between[1]);
                    if (B != null and P1 != null and P2 != null) {
                        continue;
                    } else if (B != null and P1 != null) {
                        try locations.put(gpa, between[1],
                            B.?.plus(B.?).plus(P1.?.invert()));
                        // std.debug.print("Located {s} via between\n", .{between[1].str()});
                    } else if (B != null and P2 != null) {
                        try locations.put(gpa, between[0],
                            B.?.plus(B.?).plus(P2.?.invert()));
                        // std.debug.print("Located {s} via between\n", .{between[0].str()});
                    } else if (P1 != null and P2 != null) {
                        try locations.put(gpa, base,
                            Vec2.split(P1.?, P2.?));
                        // std.debug.print("Located {s} via between\n", .{base.str()});
                    }
                }
            }
        }
        // std.debug.print("Found {} new locations\n", 
            // .{locations.count() - prev_count});
    }

    return locations;
}

pub fn part2(locations: ParseOut, gpa: std.mem.Allocator) !Vec2 {
    _ = gpa;
    return locations.get(try Str.fromSlice("X")) orelse .{.x=0, .y=0};
}

fn print(map: std.AutoHashMapUnmanaged(Str, void)) void {
    var it = map.keyIterator();
    std.debug.print("{{", .{});
    while (it.next()) |key| {
        std.debug.print("{s}, ", .{key.str()});
    }
    std.debug.print("}}", .{});
}
