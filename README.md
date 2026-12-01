# Advent of Code
in Zig 0.17

## Daily workflow

```sh
zig build -Dday=6
```

1. The first time, this creates `src/day06.zig` (from the template) and an empty `input/day06.txt`, then runs Part 1.
2. Paste your input into `input/day06.txt`, write `part1`, run the command again.
3. Uncomment `part2`, fill it in, run the same command again. Both parts now run.

```
 == Day 06 ==

=== Part 1 ===
Took:   58.2μs
Result: 56784574

=== Part 2 ===
Took:   1.23ms
Result: 1234
```

## Details

- Builds in `fast` (ReleaseFast) by default so the timings mean something. Use `-Doptimize=debug` for safety checks and better traces.
- Tests are run in `debug` by default.
- Timing covers only the `partN` call; reading the input does not count. Trailing newlines are stripped from the input.
- Each part gets its own arena allocator, so you can allocate without freeing.
- `partN` can be `fn (std.mem.Allocator, []const u8)` or `fn ([]const u8)`, may or may not return an error union, and may return any type. Strings (`[]const u8`) print with `{s}`, everything else with `{any}`. Errors are printed as `Error: <name>`.
- `zig build test -Dday=6` runs the tests in that day's file (the template has an example-input test ready to fill in).
- `input/` is git-ignored, since AoC asks people not to publish their inputs.
