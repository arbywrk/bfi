# Brainfuck Interpreter

A Brainfuck interpreter written in Zig.

## Build

### Prerequisites

- Zig 0.17.x

### Build Instructions

```bash
zig build
```

This will create the executable at `zig-out/bin/bfi`.

## Usage

Give the interpreter a Brainfuck program and it will run it:

```bash
bfi <bf-program-file-path>
```
