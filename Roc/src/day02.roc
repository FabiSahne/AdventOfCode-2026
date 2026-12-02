app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst" }

import Aoc
import FsStd/Utils

main! = |args| {
	input = Aoc.input!(args, 2)?
	Aoc.part!(1, part1, input)?
	Aoc.part!(2, part2, input)?
	Ok({})
}

waypoints_str: Str
waypoints_str = "roygbv"
waypoints = waypoints_str.to_utf8()

part1: Str -> Try(U64, _)
part1 = |input| {
    (total, _) = input.iter_utf8().fold((0, 0), |(acc, curr), w| {
        i = waypoints.find_first_index(|e| e == w).catch(|_| 0, |n| n)
        if (i > curr) {
            (acc + (i - curr), i)
        } else {
            (acc + (waypoints.len() - curr) + i, i)
        }
    })
	Ok(total)
}

part2: Str -> Try(U64, _)
part2 = |input| {
    len = waypoints.len()

    freq = input.iter_utf8().fold(Ok(List.repeat(0, len)),
        |f, w| f?.update(waypoints.find_first_index(|e| e == w)?, |e| e + 1))?

    (total, _) = freq.drop_first(1)
        .iter_rev()
        .with_index()
        .map(|(i, x)| (len - 1 - i, x))
        .fold((freq.get(0)? * len, 0), |(t, last_i), (i, x)| {
            if x == 0 {
                (t, last_i)
            } else {
                to_move = if last_i == 0 { i } else { len - (last_i - i) }
                to_repeat = (x - 1) * len
                (t + to_repeat + to_move, i)
            }
        })

    Ok(total)
}

expect part1("obbvb") == Ok(16)
expect part1("roygbv") == Ok(11)
expect part1("vbgyor") == Ok(30)
expect part1("vvvvvv") == Ok(35)

expect part2("rybryb") == Ok(32)
expect part2("vrvbvg") == Ok(33)
expect part2("groovyyoyo") == Ok(55)
expect part2("roygbvroygbvroygbv") == Ok(103)
