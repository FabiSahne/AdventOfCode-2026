## Based on Zig std.mem.TokenIterator
TokenIterator :: { buffer: List(U8), delimiters: List(U8), index: U64 }.{
    tokenize_any: Str, Str -> TokenIterator
    tokenize_any = |buffer, delimiters|
        TokenIterator.{ buffer: buffer.to_utf8(), delimiters: delimiters.to_utf8(), index: 0 }

    next: TokenIterator -> Try((Str, TokenIterator), [NoMore])
    next = |TokenIterator.{ buffer, delimiters, index }| {
        start = skip_delimiters(buffer, delimiters, index)
        end = skip_token(buffer, delimiters, start)

        if start == end {
            Err(NoMore)
        } else {
            token = Str.from_utf8_lossy(buffer.sublist({ start, len: end - start }))
            Ok((token, TokenIterator.{ buffer, delimiters, index: end }))
        }
    }

    iter: TokenIterator -> Iter(Str)
    iter = |tokenizer| Iter.custom(tokenizer, Err(Unknown), TokenIterator.next)
}

is_delimiter_at: List(U8), List(U8), U64 -> Bool
is_delimiter_at = |buffer, delimiters, i| match buffer.get(i) {
    Ok(byte) => delimiters.contains(byte)
    Err(OutOfBounds) => False
}

skip_delimiters: List(U8), List(U8), U64 -> U64
skip_delimiters = |buffer, delimiters, start| {
    var $i = start
    while is_delimiter_at(buffer, delimiters, $i) {
        $i = $i + 1
    }
    $i
}

skip_token: List(U8), List(U8), U64 -> U64
skip_token = |buffer, delimiters, start| {
    var $i = start
    while $i < buffer.len() and !is_delimiter_at(buffer, delimiters, $i) {
        $i = $i + 1
    }
    $i
}
