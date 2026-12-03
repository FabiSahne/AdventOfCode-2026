# Advent of Code 2026

This year I participate in Advent of Code in the Zig and Roc programming languages.
See their respective subdirectories for implementation.

## Building and running

### [Zig](https://ziglang.org/)

**Zig** is a low-level systems language meant as a simpler and more modern alternative to C, with explicit memory management and compile-time code execution instead of macros.

If you want to build this for yourself, make sure Zig 0.17.X is installed. Then run `zig build -Dday=NN` in the `Zig` subdirectory, where `NN` is the day in question.
On the first run this will create the necessary input file in the `input` directory. Paste your individual input in that file, and run the command again.

Add `test` to the build command to test on the example from the puzzle description first.

### [Roc](https://www.roc-lang.org/)

**Roc** is a young, purely functional language focused on speed and friendly error messages. Roc code stays pure, and a "platform" written in a systems language handles all I/O.

I decided to use a Zig build system for Roc, so the same commands for building Zig apply to Roc aswell. But that means you need both Zig 0.17.X and Roc 0.1 installed.

`build.zig` will use the `roc` binary from `$PATH`, or optionally define it with `zig build -Droc=<path to roc> ...`.
