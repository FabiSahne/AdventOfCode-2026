app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst" }

## Not a solution, only here for the lsp.
##
## To make sure lsp knows what `pf` is, it looks in `main.roc` if it has a header importing `pf`.
## This `main.roc` is only here for that purpose alone.

main! = |_| Ok({})
