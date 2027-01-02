const std = @import("std");

const Token = @import("tokenizer.zig").Token;
const Instruction = @import("instruction.zig").Instruction;

pub fn normalize(tokens: []Token, allocator: std.mem.Allocator) ![]Instruction {
    var instructions: std.ArrayList(Instruction) = .empty;
    defer instructions.deinit(allocator);

    for (tokens) |token| {
        const instruction: Instruction = switch (token) {
            .Input => .Input,
            .Output => .Output,
            .MoveLeft => .{ .Move = -1 },
            .MoveRight => .{ .Move = 1 },
            .Increment => .{ .Add = 1 },
            .Decrement => .{ .Add = 255 },
            .EndLoop => .{ .EndLoop = undefined },
            .StartLoop => .{ .StartLoop = undefined },
        };

        try instructions.append(allocator, instruction);
    }

    try instructions.append(allocator, .End);

    return instructions.toOwnedSlice(allocator);
}
