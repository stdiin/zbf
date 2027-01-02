pub const Instruction = union(enum) {
    End,
    Input,
    Output,
    Add: u8,
    Move: isize,
    EndLoop: usize,
    StartLoop: usize,
};
