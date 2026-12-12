import Base

import ../helpers.bend as H

# https://adventofcode.com/2026/day/3
# 
# Foggy Forest

# part 1: find squares in the 2D map
# a valid square must have hashes in the 4 corners. obviously, distance between corners must be the same in both dimensions
# naive approach: load map as 1D array and use % width to get a cell
# count number of squares of each size starting with delta 1 up to delta width-1
# answer is the sum of all found squares
# part 2: rotations count too - the same walk over every orientation
# a square hangs from its top corner P and a leg pair (dx, dy), dx >= 1, dy >= 0
# side v = (dx, dy), perpendicular v' = (-dy, dx): corners at P, P+v, P+v', P+v+v'
# flat offsets o2 = dy * width + dx (the side), o3 = dx * width - dy (the perpendicular)
# part 1 is the dy = 0 legs; each span dx + dy holds dx orientations
#
#   bend d03/run.bend
#   bend d03/run.bend d03/input.txt
#
#   bend d03/run.bend -o d03/run
#   d03/run
#   d03/run d03/input.txt

# ---- the map: one flat array of hash flags ---------------------------------
#
# The naive plan, made concrete: the map is one 1D array, cell (x, y) at
# index y * width + x (x is that index % width), holding 1 for a hash and 0
# for anything else. A square anchored at cell i with corner offsets o2 and
# o3 has its corners at i, i+o2, i+o3 and i+o2+o3: four flags that must
# sum to 4. Part 1's grid-aligned squares are the (o2, o3) = (d, d*width)
# offsets; part 2 walks every pair.

def width.of(s: String, acc: U32) -> U32:
  # the first line's length: the chars before the first newline
  match s:
    case SNil{}:
      acc
    case SCon{h, t}:
      match h:
        case '\n':
          acc
        case _:
          width.of(t, (acc + 1 : U32))

def cells.of(s: String, acc: U32) -> U32:
  # every char that is not a newline is a cell: width * height of them
  match s:
    case SNil{}:
      acc
    case SCon{h, t}:
      match h:
        case '\n':
          cells.of(t, acc)
        case _:
          cells.of(t, (acc + 1 : U32))

def depth.step(p: Nat, small: Bool, +cap: U32, +cells: U32, +depth: Nat) -> Nat:
  # doubling cap until it holds every cell, counting the doublings as the
  # array's depth; the Bool is a scrutinee parameter so the branch is a
  # match, never a pick around the recursive call (bend guide pitfalls,
  # runtime rule 1)
  match p small:
    case 0n, _:
      depth
    case 1n+q, True{}:
      +c2 : U32 = (cap + cap : U32)
      depth.step(q, U32.is_lt(c2, cells), c2, cells, (1n + depth : Nat))
    case 1n+q, False{}:
      depth

def map.depth(+cells: U32) -> Nat:
  # the depth of the power-of-two array that holds every cell; 32
  # doublings bound every U32 cell count, and a real input never needs
  # more than 17
  depth.step(32n, U32.is_lt(1, cells), 1, cells, 0n)

def map.fill(s: String, a: Array<U32>, +i: U32) -> Array<U32> & U32:
  # one walk: '#' plants a 1 at the flat index i, every other cell keeps
  # the 0 it was born with; i counts the cells, so SNil answers (map,
  # cell count)
  match s:
    case SNil{}:
      (a, i)
    case SCon{h, t}:
      match h:
        case '\n':
          map.fill(t, a, i)
        case '#':
          map.fill(t, Array.set(U32, a, i, 1), (i + 1 : U32))
        case _:
          map.fill(t, a, (i + 1 : U32))

# ---- the count: every size, every orientation, every row, every cell --------
#
# Fuel walks, one inside the other: spans (s = dx + dy, 1 up to
# min(width, height) - 1), the orientations of each span (legs (dx, dy)
# with dx >= 1, dy = s - dx), rows inside an orientation, cells inside a
# row. The two parts share all of it: a grid-aligned square is the
# dy = 0 orientation, so part 1 runs the same legs walk on one leg per
# span - and the row and cell walks below are orientation-blind, seeing
# only the two flat corner offsets. The array is affine, so every read
# hands it back and each walk returns it beside its running count - the
# (map, acc) pair threads through every level.

def flags.add(av: Array<U32> & U32, +sum: U32) -> Array<U32> & U32:
  # the fetched flag beside the running corner sum
  match av:
    case (a, v):
      (a, (sum + v : U32))

def corners.of(+i: U32, +d: U32, +wd: U32) -> List<&2, U32>:
  # the four corner cells of the square anchored at cell i with corner
  # offsets d and wd: i, i+d, i+wd and i+wd+d
  Con{i, Con{(i + d : U32), Con{(i + wd : U32), Con{((i + wd : U32) + d : U32), Nil{}}}}}

def corners.sum(spots: List<&2, U32>, av: Array<U32> & U32) -> Array<U32> & U32:
  # the corner flags at the listed cells, summed: one Array.get per cell,
  # the array threading through them all. The entry pair is (map, 0)
  match spots av:
    case Nil{}, done:
      done
    case Con{i, rest}, (a, sum):
      corners.sum(rest, flags.add(Array.get(U32, a, i), sum))

def square.hit(av: Array<U32> & U32, +acc: U32) -> Array<U32> & U32:
  # a candidate hits when all four corners are hashes: the sum is 4
  match av:
    case (a, sum):
      (a, (acc + Bool.to_u32(U32.is_eq(sum, 4)) : U32))

def row.squares(fuel: Nat, av: Array<U32> & U32, +d: U32, +wd: U32, +i0: U32) -> Array<U32> & U32:
  # one row: the candidate squares anchored at cells i0, i0+1, ...; fuel
  # counts the cells the row may test
  match fuel av:
    case 0n, done:
      done
    case 1n+p, (a, acc):
      row.squares(p, square.hit(corners.sum(corners.of(i0, d, wd), (a, 0)), acc),
        d, wd, (i0 + 1 : U32))

def rows.squares(fuel: Nat, av: Array<U32> & U32, +width: U32, +d: U32, +wd: U32, +base: U32, +rowfuel: Nat) -> Array<U32> & U32:
  # every row: the row walk one base (a row start, nudged right when the
  # perpendicular reaches left) further down; fuel counts the rows,
  # rowfuel the cells each row may test - both the caller's, computed
  # once per orientation instead of once per row
  match fuel av:
    case 0n, done:
      done
    case 1n+p, (a, acc):
      rows.squares(p, row.squares(rowfuel, (a, acc), d, wd, base), width, d, wd,
        (base + width : U32), rowfuel)

def legs.squares(fuel: Nat, av: Array<U32> & U32, +width: U32, +height: U32, +s: U32, +dx: U32) -> Array<U32> & U32:
  # the orientations of span s, one per fuel: the legs (dx, s - dx). The
  # side reaches o2 = dy * width + dx cells from the top corner, the
  # perpendicular o3 = dx * width - dy, so the corners sit at P, P + o2,
  # P + o3 and P + o2 + o3 - part 1's own algebra with (d, wd) := (o2,
  # o3). The perpendicular reaches dy cells left of P, so each row starts
  # dy cells in; both walks stop s cells short of the far edge
  match fuel av:
    case 0n, done:
      done
    case 1n+p, (a, acc):
      +dy : U32 = (s - dx : U32)
      legs.squares(p, rows.squares(U32.to_nat((height - s : U32)), (a, acc), width,
        ((dy * width : U32) + dx : U32), ((dx * width : U32) - dy : U32), dy,
        U32.to_nat((width - s : U32))), width, height, s, (dx + 1 : U32))

def axis.squares(fuel: Nat, av: Array<U32> & U32, +width: U32, +height: U32, +d: U32) -> Array<U32> & U32:
  # part 1's walk: every size from delta 1 up, its one grid-aligned
  # orientation - the (dx, dy) = (d, 0) leg of span d, alone
  match fuel av:
    case 0n, done:
      done
    case 1n+p, (a, acc):
      axis.squares(p, legs.squares(1n, (a, acc), width, height, d, d), width,
        height, (d + 1 : U32))

def spans.squares(fuel: Nat, av: Array<U32> & U32, +width: U32, +height: U32, +s: U32) -> Array<U32> & U32:
  # part 2's walk: every size from span 1 up, and every orientation of
  # it - the s legs (dx, s - dx), dx from 1 to s
  match fuel av:
    case 0n, done:
      done
    case 1n+p, (a, acc):
      spans.squares(p, legs.squares(U32.to_nat(s), (a, acc), width, height, s, 1),
        width, height, (s + 1 : U32))

def total.of(av: Array<U32> & U32) -> U32:
  # the count side of the walk's answer
  match av:
    case (a, total):
      total

def map.start(av: Array<U32> & U32) -> Array<U32> & U32:
  # the filled map beside a zero count, ready for the walk to add to
  match av:
    case (a, count):
      (a, 0)

def count.axis(depth: Nat, s: String, +width: U32, +height: U32) -> U32:
  # the sized array, filled from s, walked over every size from 1 up -
  # part 1: only the one grid-aligned orientation of each
  total.of(axis.squares(U32.to_nat((U32.min(width, height) - 1 : U32)),
    map.start(map.fill(s, [0 : U32^depth], 0)), width, height, 1))

def count.spans(depth: Nat, s: String, +width: U32, +height: U32) -> U32:
  # part 2: the same fill and the same start, every orientation of every
  # size
  total.of(spans.squares(U32.to_nat((U32.min(width, height) - 1 : U32)),
    map.start(map.fill(s, [0 : U32^depth], 0)), width, height, 1))

def part1(+s: String) -> U32:
  # the map flat, the grid-aligned orientations counted, the sum of all
  # found squares
  +width : U32 = width.of(s, 0)
  +cells : U32 = cells.of(s, 0)
  +height : U32 = U32.div(cells, width)
  count.axis(map.depth(cells), s, width, height)

def part2(+s: String) -> U32:
  # the same, every rotation counted: every leg pair of every span
  +width : U32 = width.of(s, 0)
  +cells : U32 = cells.of(s, 0)
  +height : U32 = U32.div(cells, width)
  count.spans(map.depth(cells), s, width, height)

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d03/sample5.txt"), 100000)
    p1 : U32 = part1(text)
    p2 : U32 = part2(text)
    H.report(p1, p2)
