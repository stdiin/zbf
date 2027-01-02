const std = @import("std");
const Io = std.Io;

const normalizer = @import("normalizer.zig");
const optimizer = @import("optimizer.zig");
const tokenizer = @import("tokenizer.zig");
const resolver = @import("resolver.zig");

const Instruction = @import("instruction.zig").Instruction;

fn get_instructions(src: []const u8, allocator: std.mem.Allocator) ![]Instruction {
    const tokens = try tokenizer.tokenize(src, allocator);
    defer allocator.free(tokens);

    const raw_instructions = try normalizer.normalize(tokens, allocator);
    defer allocator.free(raw_instructions);

    const optimized_instructions = try optimizer.foldInstructions(raw_instructions, allocator);
    const resolved = try resolver.resolveJumps(optimized_instructions);

    return resolved;
}

fn execute(src: []const u8, allocator: std.mem.Allocator, io: Io) !void {
    var out_buf: [1024]u8 = undefined;
    var stdout = Io.File.stdout().writerStreaming(io, &out_buf);
    const out = &stdout.interface;
    defer out.flush() catch {};

    var in_buf: [1024]u8 = undefined;
    var stdin = std.Io.File.stdin().reader(io, &in_buf);
    const in = &stdin.interface;

    const instructions = try get_instructions(src, allocator);
    defer allocator.free(instructions);

    var cells: [30000]u8 = @splat(0);
    var pos: usize = 0;

    var i: usize = 0;

    while (true) : (i += 1) {
        dispatch: switch (instructions[i]) {
            .Add => |amount| cells[pos] +%= amount,
            .Move => |amount| {
                // TODO: preserve intermediate bounds violations / move bounds checking to preprocessing phase
                if (amount >= cells.len - pos) return error.OutOfBounds;
                if (amount < 0) {
                    pos -= @abs(amount);
                } else {
                    pos += @intCast(amount);
                }
            },
            .StartLoop => |ending| {
                if (cells[pos] == 0) {
                    i = ending;
                    continue :dispatch instructions[i];
                }
            },
            .EndLoop => |opening| {
                if (cells[pos] != 0) {
                    i = opening;
                    continue :dispatch instructions[i];
                }
            },
            .Output => {
                try out.print("{c}", .{cells[pos]});
            },
            .Input => cells[pos] = try in.takeByte(),
            .End => break,
        }
    }
}

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    const io = init.io;

    var err_buf: [1024]u8 = undefined;
    var stderr = Io.File.stderr().writerStreaming(io, &err_buf);
    const err = &stderr.interface;
    defer err.flush() catch {};

    var args = init.minimal.args.iterate();
    _ = args.skip();

    const file_path = args.next() orelse return;

    const dir = Io.Dir.cwd();
    const src = dir.readFileAlloc(io, file_path, gpa, .unlimited) catch |e| {
        try err.print("Failed to read src: {}\n", .{e});
        return;
    };
    defer gpa.free(src);

    try execute(src, gpa, io);
}

test "interpret" {
    const testing = std.testing;
    const allocator = testing.allocator;

    const test_program = "+++--[]";

    const instructions = try get_instructions(test_program, allocator);
    defer allocator.free(instructions);

    const expected = [_]Instruction{
        .{ .Add = 1 },
        .{ .StartLoop = 3 },
        .{ .EndLoop = 2 },
    };

    try testing.expectEqualSlices(Instruction, &expected, instructions);
}
