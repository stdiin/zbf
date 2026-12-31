pub const Instruction = union(enum) {
    Input,
    Output,
    Add: u8,
    Move: isize,
    EndLoop: usize,
    StartLoop: usize,
};
