# Advent of Code 2026

This year I participate in Advent of Code in the Zig and Roc programming languages.
See their respective subdirectories for implementation.

## Building and running

### Zig

If you want to build this for yourself, make sure Zig 0.17.X is installed. Then run `zig build -Dday=NN` in the `Zig` subdirectory, where `NN` is the day in question.
On the first run this will create the necessary input file in the `input` directory. Paste your individual input in that file, and run the command again.

Add `test` to the build command to test on the example from the puzzle description first.

### Roc

I decided to use a Zig build system for Roc, so the same commands for building Zig apply to Roc aswell.
