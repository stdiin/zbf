const std = @import("std");
const Io = std.Io;

const Token = enum(u8) { Add = '+', Subtract = '-', MoveLeft = '<', MoveRight = '>', StartLoop = '[', EndLoop = ']', Input = ',', Output = '.' };
const Instruction = union(Token) { Add: u8, Subtract: u8, MoveLeft: usize, MoveRight: usize, StartLoop: usize, EndLoop: usize, Input, Output };

fn tokenize(src: []const u8, allocator: std.mem.Allocator) !std.ArrayList(Token) {
    var tokens: std.ArrayList(Token) = .empty;
    const type_info = @typeInfo(Token).@"enum";
    const field_names = type_info.field_names;

    for (src) |c| {
        inline for (type_info.field_values, 0..) |field_value, i| {
            if (c == field_value) {
                try tokens.append(allocator, @field(Token, field_names[i]));
            }
        }
    }

    return tokens;
}

fn parse(token_list: std.ArrayList(Token), allocator: std.mem.Allocator) !std.ArrayList(Instruction) {
    const tokens = token_list.items;
    var instructions: std.ArrayList(Instruction) = .empty;

    var stack: std.ArrayList(usize) = .empty;
    defer stack.deinit(allocator);

    var i: usize = 0;

    while (i < tokens.len) {
        const t = tokens[i];

        switch (t) {
            inline .Add, .Subtract, .MoveLeft, .MoveRight => |variant| {
                var spotted: u8 = 1;

                while (i + spotted < tokens.len and tokens[i + spotted] == t) {
                    spotted += 1;
                }

                try instructions.append(allocator, @unionInit(Instruction, @tagName(variant), spotted));

                i += spotted;
                continue;
            },
            .StartLoop => {
                try stack.append(allocator, instructions.items.len);
                try instructions.append(allocator, Instruction{ .StartLoop = 0 });
            },
            .EndLoop => {
                const opening = stack.pop() orelse {
                    return error.MismatchedBrackets;
                };

                const start = Instruction{ .StartLoop = instructions.items.len + 1 };
                const end = Instruction{ .EndLoop = opening + 1 };

                try instructions.append(allocator, end);
                instructions.items[opening] = start;
            },
            inline else => |v| {
                try instructions.append(allocator, @unionInit(Instruction, @tagName(v), undefined));
            },
        }

        i += 1;
    }

    return instructions;
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    const io = init.io;

    var out_buf: [1024]u8 = undefined;
    var stdout = Io.File.stdout().writerStreaming(io, &out_buf);
    const out = &stdout.interface;
    defer out.flush() catch {};

    var err_buf: [1024]u8 = undefined;
    var stderr = Io.File.stderr().writerStreaming(io, &err_buf);
    const err = &stderr.interface;
    defer err.flush() catch {};

    var in_buf: [1024]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(init.io, &in_buf);
    const in = &stdin.interface;

    var args = init.minimal.args.iterate();
    _ = args.skip();

    const file_path = args.next() orelse return;

    const dir = Io.Dir.cwd();
    const src = dir.readFileAlloc(io, file_path, gpa, .unlimited) catch |e| {
        try err.print("Failed to read src: {}\n", .{e});
        return;
    };
    defer gpa.free(src);

    var tokens = try tokenize(src, gpa);
    defer tokens.deinit(gpa);

    var instructions = try parse(tokens, gpa);
    defer instructions.deinit(gpa);

    var cells = std.mem.zeroes([30000]u8);
    var pos: usize = 0;

    var i: usize = 0;

    while (i < instructions.items.len) {
        switch (instructions.items[i]) {
            .Add => |amount| cells[pos] +%= amount,
            .Subtract => |amount| cells[pos] -%= amount,
            .MoveLeft => |amount| {
                if (amount > pos) return error.OutOfBounds;
                pos -= amount;
            },
            .MoveRight => |amount| {
                if (amount >= cells.len - pos) return error.OutOfBounds;
                pos += amount;
            },
            .StartLoop => |ending| {
                if (cells[pos] == 0) {
                    i = ending;
                    continue;
                }
            },
            .EndLoop => |opening| {
                if (cells[pos] != 0) {
                    i = opening;
                    continue;
                }
            },
            .Output => {
                try out.print("{c}", .{cells[pos]});
                try out.flush();
            },
            .Input => cells[pos] = try in.takeByte(),
        }

        i += 1;
    }
}
