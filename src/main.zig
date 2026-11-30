const std = @import("std");
const Io = std.Io;

const bfc = @import("bfc");

pub fn main(init: std.process.Init) !void {
    // This is appropriate for anything that lives as long as the process.
    const arena: std.mem.Allocator = init.arena.allocator();

    // Accessing command line arguments:
    const args = try init.minimal.args.toSlice(arena);
    if (args.len != 2) {
        std.debug.print("Exactly one argument is requiered: {s} <program_file>\n", .{std.fs.path.basename(args[0])});
        return;
    }

    // In order to do I/O operations need an `Io` instance.
    const io = init.io;

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_file_writer: Io.File.Writer = .init(.stdout(), io, &stdout_buffer);
    const stdout_writer = &stdout_file_writer.interface;

    var stdin_buffer: [1024]u8 = undefined;
    var stdin_file_reader: Io.File.Reader = .init(.stdin(), io, &stdin_buffer);
    const stdin_reader = &stdin_file_reader.interface;

    const file = try std.Io.Dir.cwd().openFile(io, args[1], .{});
    defer file.close(io);

    var file_buffer: [1024]u8 = undefined;
    var file_reader: Io.File.Reader = file.reader(io, &file_buffer);
    const reader = &file_reader.interface;
    const src = try bfc.get_src(arena, reader);
    const instructions = try bfc.parse(arena, src);
    var tape: [30000]u8 = @splat(0);
    try bfc.run(instructions, &tape, stdin_reader, stdout_writer);
}
