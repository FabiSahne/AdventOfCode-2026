app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst" }

import Aoc
import FsStd/Grid

main! = |args| {
	input = Aoc.input!(args, 3)?
	Aoc.part!(1, part1, input)?
	Aoc.part!(2, part2, input)?
	Ok({})
}

part1: Str -> Try(U64, _)
part1 = |input| {
    grid = Grid.init(input)

    total = (0..<grid.height())
        .iter()
        .fold(0, |t, y| {
            t + (0..<grid.width())
                .iter()
                .map(|x| grid.count_grid_aligned_squares_with_top_left_at(x, y))
                .sum()
        })

	Ok(total)
}

part2: Str -> Try(U64, _)
part2 = |input| {
    grid = Grid.init(input)

    total = (0..<grid.height())
        .iter()
        .fold(0, |t, y| {
            t + (0..<grid.width())
                .iter()
                .map(|x| grid.count_grid_aligned_squares_with_top_left_at(x, y) + grid.count_rotated_squares_with_top_at(x, y))
                .sum()
        })

    Ok(total)
}

p1_ex1 =
    \\#...#
    \\.....
    \\.....
    \\.....
    \\#...#

p1_ex2 =
    \\.#..#
    \\.....
    \\.....
    \\.#..#
    \\.....

p1_ex3 =
    \\.....
    \\.....
    \\.##..
    \\.##..
    \\.....

p1_ex4 =
    \\#.###
    \\.##.#
    \\##.##
    \\.#.#.
    \\.##.#

p1_ex5 =
    \\#..#
    \\.##.
    \\.##.
    \\#..#

p1_ex6 =
    \\#...#
    \\.....
    \\..#.#
    \\.....
    \\#.#.#

p1_ex7 =
    \\#...#..
    \\.......
    \\..#...#
    \\.......
    \\#...#..
    \\.......
    \\..#...#

p1_ex8 =
    \\.##..
    \\.##.#
    \\.....
    \\#.##.
    \\..##.

p1_ex9 =
    \\#.#.#
    \\.....
    \\#.#.#
    \\.....
    \\#.#.#

p1_ex10 =
    \\#####
    \\#####
    \\#####
    \\#####
    \\#####

expect part1(p1_ex1) == Ok(1)
expect part1(p1_ex2) == Ok(1)
expect part1(p1_ex3) == Ok(1)
expect part1(p1_ex4) == Ok(1)
expect part1(p1_ex5) == Ok(2)
expect part1(p1_ex6) == Ok(2)
expect part1(p1_ex7) == Ok(2)
expect part1(p1_ex8) == Ok(2)
expect part1(p1_ex9) == Ok(5)
expect part1(p1_ex10) == Ok(30)

p2_ex2 =
    \\.#...
    \\....#
    \\.....
    \\#....
    \\...#.

p2_ex3 =
    \\..#..
    \\.....
    \\#...#
    \\.....
    \\..#..

p2_ex4 =
    \\....#..
    \\.......
    \\#......
    \\.......
    \\......#
    \\.......
    \\..#....

p2_ex5 =
    \\#..#..#
    \\.......
    \\.......
    \\#..#..#
    \\.......
    \\.......
    \\#..#..#

p2_ex6 =
    \\..#....
    \\....#..
    \\.#....#
    \\...#...
    \\#....#.
    \\..#....
    \\....#..

p2_ex8 =
    \\#######
    \\#######
    \\#######
    \\#######
    \\#######
    \\#######
    \\#######

expect part2(p1_ex1) == Ok(1)
expect part2(p2_ex2) == Ok(1)
expect part2(p2_ex3) == Ok(1)
expect part2(p2_ex4) == Ok(1)
expect part2(p2_ex5) == Ok(6)
expect part2(p2_ex6) == Ok(6)
expect part2(p1_ex4) == Ok(5)
expect part2(p2_ex8) == Ok(196)
