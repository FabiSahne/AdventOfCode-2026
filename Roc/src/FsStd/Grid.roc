import TokenIterator

Grid :: { grid: List(List(U8)) }.{
    init: Str -> Grid
    init = |input| {
        grid = TokenIterator.tokenize_any(input, "\r\n")
            .iter()
            .fold([], |g, l| {
                g.append(l.to_utf8())
            })

        Grid.{ grid }
    }

    height: Grid -> U64
    height = |self| self.grid.len()

    width: Grid -> U64
    width = |self| self.grid.first().map_ok(|r| r.len()).catch(|_| 0, |n| n)

    count_grid_aligned_squares_with_top_left_at: Grid, U64, U64 -> U64
    count_grid_aligned_squares_with_top_left_at = |self, x, y| {
        if y >= self.height() or x >= self.width() or self.at(x, y) == '.' {
            return 0
        }

        to_right = self.width() - x
        to_down = self.height() - y
        to_go = U64.min(to_right, to_down)
        (1..<to_go)
            .iter()
            .fold(0, |count, delta| {
                if self.at(x + delta, y) == '#' and self.at(x, y + delta) == '#' and self.at(x + delta, y + delta) == '#' {
                    count + 1
                } else {
                    count
                }
            })
    }

    count_rotated_squares_with_top_at: Grid, U64, U64 -> U64
    count_rotated_squares_with_top_at = |self, x, y| {
        if y >= self.height() or x >= self.width() or self.at(x, y) == '.' {
            return 0
        }

        to_right = self.width() - x
        to_down = self.height() - y

        (1..<to_down).iter().map(|d_y| {
            (1..<to_right).iter().fold(0, |count, d_x| {
                if fits_rotated_square(self, x, y, d_x, d_y) and self.at(x + d_x, y + d_y) == '#' and self.at(x + d_x - d_y, y + d_y + d_x) == '#' and self.at(x - d_y, y + d_x) == '#' {
                    count + 1
                } else {
                    count
                }
            })
        }).sum()
    }

    at: Grid, U64, U64 -> U8
    at = |self, x, y| {
        self.grid
            .get(y)
            .catch(
                |_| crash "index out of bounds: len is ${self.grid.len().to_str()} but the index is ${y.to_str()}",
                |r| r.get(x).catch(|_| crash "index out of bounds: len is ${r.len().to_str()} but the index is ${x.to_str()}", |e| e)
            )
    }
}

## Checks if a rotated square fits in the grid, based on the top corner, and its delta to the right one.
##
## Could definitely be simpler, but I wanted to be explicit about it.
fits_rotated_square: Grid, U64, U64, U64, U64 -> Bool
fits_rotated_square = |self, top_x, top_y, delta_x, delta_y|
    top_x < self.width() and top_y < self.height()
        and top_x + delta_x < self.width() and top_y + delta_y < self.height()
        and top_x + delta_x >= delta_y and top_y + delta_y + delta_x < self.height()
        and top_x >= delta_y and top_y + delta_x < self.height()
