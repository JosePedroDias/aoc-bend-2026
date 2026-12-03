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
# for anything else. A size-d square whose top-left cell is i has its
# corners at i, i+d, i+wd and i+wd+d, where wd = d * width is d rows down:
# four flags that must sum to 4.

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
  # match, never a pick around the recursive call (guide/lessons.md,
  # rule 7)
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

# ---- the count: every size, every row, every cell ---------------------------
#
# Three fuel walks, one inside the other: sizes (delta 1 up to delta
# min(width, height) - 1), rows inside a size, cells inside a row. The
# array is affine, so every read hands it back and each walk returns it
# beside its running count - the (map, acc) pair threads through all
# three levels.

def flags.add(av: Array<U32> & U32, +sum: U32) -> Array<U32> & U32:
  # the fetched flag beside the running corner sum
  match av:
    case (a, v):
      (a, (sum + v : U32))

def corners.of(+i: U32, +d: U32, +wd: U32) -> List<&2, U32>:
  # the four corner cells of the size-d square starting at cell i:
  # i, i+d, i+wd and i+wd+d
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
  # one row: the size-d squares whose top-left cells are i0, i0+1, ...;
  # fuel counts the row's width - d cells
  match fuel av:
    case 0n, done:
      done
    case 1n+p, (a, acc):
      row.squares(p, square.hit(corners.sum(corners.of(i0, d, wd), (a, 0)), acc),
        d, wd, (i0 + 1 : U32))

def rows.squares(fuel: Nat, av: Array<U32> & U32, +width: U32, +d: U32, +wd: U32, +base: U32) -> Array<U32> & U32:
  # every row: the row walk one base (a row start, y * width) further
  # down; fuel counts the height - d rows
  match fuel av:
    case 0n, done:
      done
    case 1n+p, (a, acc):
      rows.squares(p, row.squares(U32.to_nat((width - d : U32)), (a, acc), d, wd,
        base), width, d, wd, (base + width : U32))

def sizes.squares(fuel: Nat, av: Array<U32> & U32, +width: U32, +height: U32, +d: U32) -> Array<U32> & U32:
  # every size from delta 1 up: each size walks its rows with wd = d *
  # width; fuel counts the min(width, height) - 1 sizes
  match fuel av:
    case 0n, done:
      done
    case 1n+p, (a, acc):
      sizes.squares(p, rows.squares(U32.to_nat((height - d : U32)), (a, acc), width,
        d, (d * width : U32), 0), width, height, (d + 1 : U32))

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

def count.squares(depth: Nat, s: String, +width: U32, +height: U32) -> U32:
  # the sized array, filled from s, walked over every size
  total.of(sizes.squares(U32.to_nat((U32.min(width, height) - 1 : U32)),
    map.start(map.fill(s, [0 : U32^depth], 0)), width, height, 1))

def part1(+s: String) -> U32:
  # the map flat, the sizes counted, the sum of all found squares
  +width : U32 = width.of(s, 0)
  +cells : U32 = cells.of(s, 0)
  +height : U32 = U32.div(cells, width)
  count.squares(map.depth(cells), s, width, height)

def part2(s: String) -> U32:
  42

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d03/sample5.txt"), 100000)
    p1 : U32 = part1(text)
    p2 : U32 = part2(text)
    H.report(p1, p2)
