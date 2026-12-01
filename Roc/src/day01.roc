app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst" }

import Aoc

main! = |args| {
	input = Aoc.input!(args, 1)?
	Aoc.part!(1, part1, input)?
	# Aoc.part!(2, part2, input)?
	Ok({})
}

part1: Str -> Try(U64, _)
part1 = |_input| {
	Ok(0)
}

# part2: Str -> Try(U64, _)
# part2 = |_input| {
#     Ok(0)
# }

example =
	\\

expect part1(example) == Ok(0) # TODO: the example answer

# expect part2(example) == Ok(TODO)
