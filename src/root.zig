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
    InvalidSyntax,
} || std.mem.Allocator.Error;

pub fn parse(allocator: std.mem.Allocator, src: []const u8) ParseError![]const Instruction {
    var instructions: []Instruction = try allocator.alloc(Instruction, 1024);
    var instruction_idx: usize = 0;
    var open_loops: usize = 0;
    var closed_loops: usize = 0;
    for (src) |i| {
        if (i == '[') {
            open_loops += 1;
        } else if (i == ']') {
            if (open_loops >= closed_loops) {
                return ParseError.InvalidSyntax;
            }
            closed_loops += 1;
        }

        switch (i) {
            '+' => {
                instructions[instruction_idx] = .{ .increment = 1 };
                instruction_idx += 1;
            },
            '-' => {
                instructions[instruction_idx] = .{ .decrement = 1 };
                instruction_idx += 1;
            },
            '>' => {
                instructions[instruction_idx] = .{ .move_right = 1 };
                instruction_idx += 1;
            },
            '<' => {
                instructions[instruction_idx] = .{ .move_left = 1 };
                instruction_idx += 1;
            },
            '.' => {
                instructions[instruction_idx] = .output;
                instruction_idx += 1;
            },
            ',' => {
                instructions[instruction_idx] = .input;
                instruction_idx += 1;
            },
            '[' => {
                // TODO: properly implement
                instructions[instruction_idx] = .{ .jump_if_zero = 0 };
                instruction_idx += 1;
            },
            ']' => {
                // TODO: properly implement
                instructions[instruction_idx] = .{ .jump_if_not_zero = 0 };
                instruction_idx += 1;
            },
            else => continue,
        }
    }
    if (open_loops != closed_loops) {
        return ParseError.InvalidSyntax;
    }
    return instructions[0..instruction_idx];
}

pub fn run(instructions: []const Instruction, tape: []u8, stdin: *Io.Reader, stdout: *Io.Writer) !void {
    var pointer: usize = 0;
    for (instructions) |ins| {
        switch (ins) {
            .increment => |n| {
                tape[pointer] +%= n;
            },
            .decrement => |n| {
                tape[pointer] -%= n;
            },
            .move_right => |n| {
                pointer = (pointer + (n % tape.len)) % tape.len;
            },
            .move_left => |n| {
                pointer = (pointer + tape.len - (n % tape.len)) % tape.len;
            },
            .input => {
                tape[pointer] = stdin.takeByte() catch |err| switch (err) {
                    error.EndOfStream => tape[pointer],
                    else => return err,
                };
            },
            .output => {
                try stdout.print("{c}", .{tape[pointer]});
                try stdout.flush();
            },
            .jump_if_not_zero => |new_pointer| {
                if (tape[pointer] != 0) {
                    pointer = new_pointer;
                }
            },
            .jump_if_zero => |new_pointer| {
                if (tape[pointer] == 0) {
                    pointer = new_pointer;
                }
            },
        }
    }
}
