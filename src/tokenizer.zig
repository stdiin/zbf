const std = @import("std");

pub const Token = enum(u8) {
    Increment = '+',
    Decrement = '-',
    MoveLeft = '<',
    MoveRight = '>',
    StartLoop = '[',
    EndLoop = ']',
    Input = ',',
    Output = '.',
};

pub fn tokenize(src: []const u8, allocator: std.mem.Allocator) ![]Token {
    var tokens: std.ArrayList(Token) = .empty;
    defer tokens.deinit(allocator);

    const type_info = @typeInfo(Token).@"enum";
    const field_names = type_info.field_names;

    for (src) |c| {
        inline for (type_info.field_values, 0..) |field_value, i| {
            if (c == field_value) {
                try tokens.append(allocator, @field(Token, field_names[i]));
            }
        }
    }

    return tokens.toOwnedSlice(allocator);
}
