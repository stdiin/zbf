const std = @import("std");
const meta = std.meta;

const Token = @import("tokenizer.zig").Token;
const Instruction = @import("instruction.zig").Instruction;

pub fn foldInstructions(instructions: []Instruction, allocator: std.mem.Allocator) ![]Instruction {
    var encoded: std.ArrayList(Instruction) = .empty;
    defer encoded.deinit(allocator);

    var i: usize = 0;

    while (i < instructions.len) {
        const instruction = instructions[i];

        switch (instruction) {
            inline .Add, .Move => |value, tag| {
                var spotted: u8 = 1;

                while (i + spotted < instructions.len and
                    meta.activeTag(instructions[i + spotted]) == tag)
                {
                    spotted += 1;
                }

                var acc: @TypeOf(value) = 0;
                for (i..i + spotted) |j| {
                    const other_value = @field(instructions[j], @tagName(tag));

                    switch (tag) {
                        .Add => acc +%= other_value,
                        .Move => acc += other_value,
                        else => {},
                    }
                }

                try encoded.append(allocator, @unionInit(Instruction, @tagName(tag), acc));

                i += spotted;
                continue;
            },
            inline else => |_, tag| {
                try encoded.append(allocator, @unionInit(Instruction, @tagName(tag), undefined));
            },
        }

        i += 1;
    }

    return encoded.toOwnedSlice(allocator);
}

test "fold instructions" {
    const testing = std.testing;
    const allocator = testing.allocator;

    var instructions = [_]Instruction{
        .{ .Add = 1 },  .{ .Add = 1 },   .{ .Add = 255 },
        .{ .Move = 1 }, .{ .Move = -2 },
    };

    const expected = [_]Instruction{
        .{ .Add = 1 },
        .{ .Move = -1 },
    };

    const actual = try foldInstructions(&instructions, allocator);
    defer allocator.free(actual);

    try testing.expectEqualSlices(Instruction, &expected, actual);
}
