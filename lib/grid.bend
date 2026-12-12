import Base

# ===================================================================
# A text grid's numbers, and an Array depth for its size.
# ===================================================================
# A grid's text holds one row per line and one cell per char: width
# reads the first line's length, cells counts the chars that are not
# newlines. depth answers the smallest power-of-two Array that holds
# every cell whole - 2^d >= n - counting the doublings: 32 of them
# bound every U32 count. The walk's Bool rides as a scrutinee
# parameter, so the branch is a match, never a pick around the
# recursive call (bend guide pitfalls, runtime rule 1).
#
# Import as `grid`. Distilled from four days that each hand-rolled
# it (d03, d04, d09, d10 - d04's own comment already called its
# cells.of "d03's"). The laws live in lib/LAWS.bend, gated by
# `bend lib/PROOF.bend`.

def width.go(s: String, acc: U32) -> U32:
  # the first line's length: the chars before the first newline
  match s:
    case SNil{}:
      acc
    case SCon{h, t}:
      match h:
        case '\n':
          acc
        case _:
          width.go(t, (acc + 1 : U32))

def width(s: String) -> U32:
  # the grid's width: its first line's length
  width.go(s, 0)

def cells.go(s: String, acc: U32) -> U32:
  # every char that is not a newline is a cell: width * height of them
  match s:
    case SNil{}:
      acc
    case SCon{h, t}:
      match h:
        case '\n':
          cells.go(t, acc)
        case _:
          cells.go(t, (acc + 1 : U32))

def cells(s: String) -> U32:
  # the grid's cells: its non-newline chars
  cells.go(s, 0)

def depth.step(p: Nat, small: Bool, +cap: U32, +max: U32, +depth: Nat) -> Nat:
  # doubling cap until it holds every cell, counting the doublings as
  # the array's depth; the Bool is a scrutinee parameter so the branch
  # is a match, never a pick around the recursive call (bend guide
  # pitfalls, runtime rule 1)
  match p small:
    case 0n, _:
      depth
    case 1n+q, True{}:
      +c2 : U32 = (cap + cap : U32)
      depth.step(q, U32.is_lt(c2, max), c2, max, (1n + depth : Nat))
    case 1n+q, False{}:
      depth

def depth(+max: U32) -> Nat:
  # the depth of the power-of-two array that holds every cell; 32
  # doublings bound every U32 count
  depth.step(32n, U32.is_lt(1, max), 1, max, 0n)
