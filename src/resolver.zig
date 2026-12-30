const std = @import("std");

const Instruction = @import("instruction.zig").Instruction;

pub fn resolveJumps(instructions: []Instruction) ![]Instruction {
    const sentinel = instructions.len;
    var top: usize = sentinel;

    for (instructions, 0..) |ins, i| {
        switch (ins) {
            .StartLoop => {
                instructions[i] = .{ .StartLoop = top };
                top = i;
            },
            .EndLoop => {
                if (top == sentinel) return error.ExcessiveBrackets;
                const next = instructions[top].StartLoop;
                instructions[top] = .{ .StartLoop = i + 1 };
                instructions[i] = .{ .EndLoop = top + 1 };
                top = next;
            },
            else => {},
        }
    }

    if (top != sentinel) return error.ExcessiveBrackets;
    return instructions;
}
