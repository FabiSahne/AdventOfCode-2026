import pf.Monotonic
import pf.Path
import pf.Stderr
import pf.Stdout

## Shared harness for every day: reading the input and timing each part.
##
## ```roc
## main! = |args| {
##     input = Aoc.input!(args, 6)?
##     Aoc.part!(1, part1, input)?
##     Aoc.part!(2, part2, input)?
##     Ok({})
## }
## ```
Aoc :: [].{

	## Reads the input file named by the first command-line argument, strips
	## trailing newlines, and prints the day's header.
	##
	## Left unannotated (it is `List(OsStr), U64 => Try(Str, _)`) so its error
	## union stays open and combines with the others in `main!`.
	input! = |args, day|
		match args {
			[arg, ..] => {
				raw = Path.from_os_str(arg).read_utf8!()?
				input = strip_trailing_newlines(raw)

				Stdout.line!(" == Day ${pad2(day)} ==")?
				if input.is_empty() {
					Stdout.line!("\n(input/day${pad2(day)}.txt is empty)")?
				}

				Ok(input)
			}

			[] => {
				Stderr.line!("usage: zig build -Dday=${day.to_str()}  (or: roc src/day${pad2(day)}.roc <input file>)")?
				Err(Exit(1))
			}
		}

	## Runs one part and prints how long it took and what it returned.
	##
	## `solve` takes the input and returns a `Try`. The `Ok` value can be anything
	## with a `to_str` method (every number type, and `Str`). An `Err` is printed
	## with `Str.inspect`. Only the `solve` call is timed.
	part!: U64, _, _ => Try({}, _)
	part! = |n, solve, input| {
		Stdout.line!("\n=== Part ${n.to_str()} ===")?

		start = Monotonic.now!()
		result = solve(input)
		elapsed = start.elapsed!()

		Stdout.line!("Took:   ${format_duration(elapsed.to_nanos())}")?

		match result {
			Ok(value) => Stdout.line!("Result: ${value.to_str()}")
			Err(err) => Stdout.line!("Error:  ${Str.inspect(err)}")
		}
	}
}

strip_trailing_newlines : Str -> Str
strip_trailing_newlines = |str| {
	var $s = str
	while $s.ends_with("\n") or $s.ends_with("\r") {
		$s = $s.drop_suffix("\n").drop_suffix("\r")
	}
	$s
}

pad2 : U64 -> Str
pad2 = |n| if n < 10 "0${n.to_str()}" else n.to_str()

## Formats a duration with three significant digits: 812ns, 58.2μs, 1.23ms, 4.56s.
format_duration : U64 -> Str
format_duration = |ns| {
	# Round to three significant digits first, so 999.6μs becomes 1.00ms.
	digits = count_digits(ns)
	rounded =
		if digits > 3 {
			p = U64.pow(10, digits - 3)
			((ns + (p // 2)) // p) * p
		} else {
			ns
		}

	unit_index = (count_digits(rounded) - 1) // 3
	unit = if unit_index > 3 3 else unit_index
	unit_str =
		if unit == 0 {
			"ns"
		} else if unit == 1 {
			"μs"
		} else if unit == 2 {
			"ms"
		} else {
			"s"
		}

	if unit == 0 {
		"${rounded.to_str()}ns"
	} else {
		scale = U64.pow(1000, unit)
		whole = rounded // scale
		whole_digits = count_digits(whole)
		decimals = if whole_digits >= 3 0 else 3 - whole_digits

		if decimals == 0 {
			"${whole.to_str()}${unit_str}"
		} else {
			frac = (rounded % scale) // (scale // U64.pow(10, decimals))
			frac_str = if decimals == 2 and frac < 10 "0${frac.to_str()}" else frac.to_str()

			"${whole.to_str()}.${frac_str}${unit_str}"
		}
	}
}

count_digits : U64 -> U64
count_digits = |x| {
	var $n = 1
	var $v = x
	while $v >= 10 {
		$v = $v // 10
		$n = $n + 1
	}
	$n
}

expect format_duration(0) == "0ns"
expect format_duration(812) == "812ns"
expect format_duration(1_000) == "1.00μs"
expect format_duration(58_234) == "58.2μs"
expect format_duration(999_600) == "1.00ms"
expect format_duration(1_234_567) == "1.23ms"
expect format_duration(123_456_789) == "123ms"
expect format_duration(4_560_000_000) == "4.56s"
expect format_duration(12_345_000_000) == "12.3s"

expect strip_trailing_newlines("a\nb\r\n\n") == "a\nb"
expect pad2(6) == "06"
expect pad2(12) == "12"
