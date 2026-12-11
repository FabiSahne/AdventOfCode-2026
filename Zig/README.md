# Advent of Code in Zig[^1]

## Daily workflow

```sh
zig build -Dday=6
```

1. The first time, this creates `src/day06.zig` (from the template) and an empty `input/day06.txt`, then runs Part 1.
2. Paste your input into `../input/day06.txt`, write `part1`, run the command again.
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

## Timings[^2]

| Day | Part 1  | Part 2      |
|----:|:--------|:------------|
| 01  | 12.5 μs | 38.9 μs     |
| 02  | 5.90 μs | 5.70 μs     |
| 03  | 82.7 μs | 3.01 ms     |
| 04  | 184 μs  | 1.08 ms     |
| 05  | 62.1 μs | 257 μs      |
| 06  | 130 μs  | 5.99 ms[^3] |
| 07  | 6.97 μs | 2.68 μs     |
| 08  | 12.9 μs | 3.91 µs     |
| 09  |         |             |
| 10  | 248 μs  | 220 ms[^3]  |
| 11  |         |             |
| 12  |         |             |

## Details

- Builds in `fast` (ReleaseFast) by default so the timings mean something. Use `-Doptimize=debug` for safety checks and better traces.
- Tests are run in `debug` by default.
- Timing covers only the `partN` call; reading the input does not count. Trailing newlines are stripped from the input.
- Each part gets its own arena allocator, so you can allocate without freeing.
- `partN` can be `fn (std.mem.Allocator, []const u8)` or `fn ([]const u8)`, may or may not return an error union, and may return any type. Strings (`[]const u8`) print with `{s}`, everything else with `{any}`. Errors are printed as `Error: <name>`.
- `zig build test -Dday=6` runs the tests in that day's file (the template has an example-input test ready to fill in).
- Contents of `../input/` are git-ignored, since AoC asks people not to publish their inputs.

[^1]: Zig 0.17
[^2]: Measurements are currently not all run on a single machine or averaged across multiple runs and are meant only for illustration purposes.
[^3]: Solution made not by myself
