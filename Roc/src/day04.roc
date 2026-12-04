app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst" }

import Aoc

import FsStd/TokenIterator

main! = |args| {
	input = Aoc.input!(args, 4)?
	Aoc.part!(1, part1, input)?
	Aoc.part!(2, part2, input)?
	Ok({})
}

part1: Str -> Try(U64, _)
part1 = |input| {
    Ok(TokenIterator.tokenize_any(input, "\r\n")
        .iter()
        .map(|line| count_needed_instructions(line.to_utf8()).catch(|_| 0, |n| n))
        .sum())
}

part2: Str -> Try(U64, _)
part2 = |input| {
    single_line = TokenIterator.tokenize_any(input, "\r\n")
        .iter()
        .fold([], |sl, line| sl.concat(line.to_utf8()))

    Ok(count_needed_instructions(single_line)?)
}

count_needed_instructions: List(U8) -> Try(U64, _)
count_needed_instructions = |input| {
    for l in 1..=input.len() {
        var $repeat = List.repeat('?', l)
        var $valid = True

        for chunk in input.chunks_of(l) {
            for i in 0..<chunk.len() {
                c = chunk.get(i)?
                r = $repeat.get(i)?
                match (c, r) {
                    ('?', _) => {}
                    (_, '?') => { $repeat = $repeat.set(i, c)? }
                    _ if c == r => {}
                    _ => {
                        $valid = False
                        break
                    }
                }
            }
            if (!$valid) {
                break
            }
        }
        if ($valid) {
            return Ok(l)
        }
    }
    crash "Unreachable"
}

example1 =
	\\rgbrgbrgbr
    \\?rv
    \\o??v???y
    \\??bg?v??
    \\??b?????
    \\???

expect part1(example1) == Ok(16)

example2 =
    \\rro??
    \\?g
    \\?g???
    \\??r?????
    \\??g?
    \\??
    \\yy?v?o
    \\???v
    \\b?g??
    \\?y??v?or
    \\????r?o
    \\??
    \\?????
    \\?r??v?r

expect part2(example2) == Ok(16)
