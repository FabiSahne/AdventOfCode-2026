app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst" }

import Aoc

import FsStd/TokenIterator

main! = |args| {
	input = Aoc.input!(args, 1)?
	Aoc.part!(1, part1, input)?
	Aoc.part!(2, part2, input)?
	Ok({})
}

parseToFreqTable: Str -> Try(Dict(U64, U64), _)
parseToFreqTable = |input| {
    var $freq = Dict.empty()

    for n_str in TokenIterator.tokenize_any(input, "\r\n").iter() {
        n = U64.from_str(n_str)?
        $freq = $freq.update(n, |exist| match exist {
            Ok(count) => Ok(count + 1),
            Err(Missing) => Ok(1)
        })
    }

    Ok($freq)
}

top_k_id_product: U64, Dict(U64, U64), (U64, U64 -> Bool) -> U64
top_k_id_product = |k, freq, better| {
    var $top = List.with_capacity(k)

    for (id, f) in freq {
        pos = $top.find_first_index(|e| better(f, e.freq)) ?? $top.len()

        if pos < k {
            $top = ($top.insert(pos, { id, freq: f }) ?? $top).take_first(k)
        }
    }

    $top.fold(1, |prod, e| prod * e.id)
}

part1: Str -> Try(U64, _)
part1 = |input| {
    freq = parseToFreqTable(input)?
	Ok(top_k_id_product(3, freq, |a, b| a > b))
}

part2: Str -> Try(U64, _)
part2 = |input| {
    freq = parseToFreqTable(input)?
    Ok(top_k_id_product(3, freq, |a, b| a < b))
}

example =
	\\57
	\\57
	\\55
	\\57
	\\76
	\\78
	\\57
	\\45
	\\43
	\\78
	\\43
	\\76
	\\43
	\\78
	\\57
	\\45
	\\57
	\\76
	\\43
	\\43
	\\76


expect part1(example) == Ok(186276)

expect part2(example) == Ok(193050)
