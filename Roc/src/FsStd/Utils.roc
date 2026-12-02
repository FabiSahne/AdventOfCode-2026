Utils :: [].{
    unwrap: Try(a, _) -> a
    unwrap = |try| {
        try.catch(|_| crash "called unwrap on an Err value", |n| n)
    }
}
