//! By convention, root.zig is the root source file when making a package.
const std = @import("std");
const Io = std.Io;

pub fn get_src(allocator: std.mem.Allocator, src_file_reader: *Io.Reader) ![]const u8 {
    var src: std.ArrayList(u8) = .empty;
    while (true) {
        const c: u8 = src_file_reader.takeByte() catch |err| switch (err) {
            error.EndOfStream => break,
            else => return err,
        };
        try src.append(allocator, c);
    }
    return src.items;
}

pub const Instruction = union(enum) {
    increment: u8,
    decrement: u8,
    move_right: usize,
    move_left: usize,
    output,
    input,
    jump_if_zero: usize,
    jump_if_not_zero: usize,
};

pub const ParseError = error{
    UnmatchedClosingBracket,
    UnmatchedOpeningBracket,
} || std.mem.Allocator.Error;

pub fn parse(allocator: std.mem.Allocator, src: []const u8) ParseError![]const Instruction {
    var instructions: []Instruction = try allocator.alloc(Instruction, 1024);
    var idx: usize = 0;
    var stack: std.ArrayList(usize) = .empty;
    for (src) |i| {
        switch (i) {
            '+' => {
                instructions[idx] = .{ .increment = 1 };
                idx += 1;
            },
            '-' => {
                instructions[idx] = .{ .decrement = 1 };
                idx += 1;
            },
            '>' => {
                instructions[idx] = .{ .move_right = 1 };
                idx += 1;
            },
            '<' => {
                instructions[idx] = .{ .move_left = 1 };
                idx += 1;
            },
            '.' => {
                instructions[idx] = .output;
                idx += 1;
            },
            ',' => {
                instructions[idx] = .input;
                idx += 1;
            },
            '[' => {
                try stack.append(allocator, idx);
                instructions[idx] = .{ .jump_if_zero = 0 };
                idx += 1;
            },
            ']' => {
                const loop_start_idx = stack.pop() orelse return ParseError.UnmatchedClosingBracket;
                const loop_end_idx = idx;
                instructions[idx] = .{ .jump_if_not_zero = loop_start_idx };
                idx += 1;
                instructions[loop_start_idx] = .{ .jump_if_zero = loop_end_idx };
            },
            else => continue,
        }
    }
    if (stack.items.len != 0) {
        return ParseError.UnmatchedOpeningBracket;
    }
    return instructions[0..idx];
}

pub fn run(instructions: []const Instruction, tape: []u8, stdin: *Io.Reader, stdout: *Io.Writer) !void {
    var data_pointer: usize = 0;
    var instruction_pointer: usize = 0;
    while (instruction_pointer < instructions.len) : (instruction_pointer += 1) {
        const ins = instructions[instruction_pointer];
        switch (ins) {
            .increment => |n| {
                tape[data_pointer] +%= n;
            },
            .decrement => |n| {
                tape[data_pointer] -%= n;
            },
            .move_right => |n| {
                data_pointer = (data_pointer + (n % tape.len)) % tape.len;
            },
            .move_left => |n| {
                data_pointer = (data_pointer + tape.len - (n % tape.len)) % tape.len;
            },
            .input => {
                try stdout.flush();
                tape[data_pointer] = stdin.takeByte() catch |err| switch (err) {
                    error.EndOfStream => tape[data_pointer],
                    else => return err,
                };
            },
            .output => {
                try stdout.print("{c}", .{tape[data_pointer]});
            },
            .jump_if_not_zero => |new_instruction_pointer| {
                if (tape[data_pointer] != 0) {
                    instruction_pointer = new_instruction_pointer;
                }
            },
            .jump_if_zero => |new_instruction_pointer| {
                if (tape[data_pointer] == 0) {
                    instruction_pointer = new_instruction_pointer;
                }
            },
        }
    }
    try stdout.flush();
}
