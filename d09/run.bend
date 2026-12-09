import Base

import ../helpers.bend as H

# https://adventofcode.com/2026/day/9
#
# Peaceful Parlor
#
# part 1: the soft serve machine's mainboard is a grid of tiles: '#'
# obstructs (no trace passes through), '.' is a damaged trace, and the
# six trace shapes each connect exactly two of their four neighbors -
#
#   '|' above+below   '-' left+right
#   'F' below+right   '7' below+left
#   'L' above+right   'J' above+left
#
# A damaged trace is deduced by constraint propagation: one of its four
# directions may connect when the neighbor is neither an obstruction
# (the off-board frame is built of them) nor a trace pointing elsewhere,
# and is forced when a known trace points back - traces connect exactly
# two ways. A cell whose valid and forced directions admit exactly one
# of the six shapes takes it, and the sweeps repeat until a full pass
# deduces nothing.
#
# The answer is the board's print time: each trace costs its base
# microseconds ('|' 2, '-' 3, 'F' 5, '7' 7, 'L' 11, 'J' 13) times its
# position factor 1 + tiles-above + 1000*tiles-left (0-indexed);
# obstructions and left-over damaged traces cost nothing. The real
# board's total is past a U32, so the sum is a decimal pair (billions,
# rest below a billion) carried by hand: every product fits a U32 with
# room to spare, and the low limb's carry crosses at a billion.
#
#   bend d09/run.bend                        the 6x6 walkthrough (290521)
#   bend d09/run.bend d09/sample10x10a.txt   the 10x10 (1853455)
#   bend d09/run.bend d09/input.txt          the real mainboard
#
#   bend d09/PROOF.bend

# ---- the board -----------------------------------------------------------------------
#
# The board is one flat Array<U32> of direction masks - up 1, down 2,
# left 4, right 8 - framed by a ring of obstructions: cell (r, c) sits
# at flat (r+1)*pw + (c+1) over the padded width pw = w + 2, so every
# real cell has all four neighbors present and the frame answers exactly
# what the off-board would. The masks: the six shapes '|-F7LJ' are their
# two directions, '#' is all four (nothing may connect to it), '.' is
# none (a damaged trace: no shape known yet).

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
  # every char that is not a newline is a tile: width * height of them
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
  # doubling cap until it holds every cell, counting the doublings as
  # the array's depth; the Bool is a scrutinee parameter so the branch
  # is a match, never a pick around the recursive call
  # (guide/lessons.md, rule 7)
  match p small:
    case 0n, _:
      depth
    case 1n+q, True{}:
      +c2 : U32 = (cap + cap : U32)
      depth.step(q, U32.is_lt(c2, cells), c2, cells, (1n + depth : Nat))
    case 1n+q, False{}:
      depth

def map.depth(+cells: U32) -> Nat:
  # the depth of the power-of-two array that holds every cell
  depth.step(32n, U32.is_lt(1, cells), 1, cells, 0n)

def mask.of(h: Char) -> U32:
  # one tile's direction mask: up 1, down 2, left 4, right 8
  match h:
    case '|':
      3                 # up + down
    case '-':
      12                # left + right
    case 'F':
      10                # down + right
    case '7':
      6                 # down + left
    case 'L':
      9                 # up + right
    case 'J':
      5                 # up + left
    case '#':
      15                # all four: an obstruction, nothing may connect
    case _:
      0                 # a damaged trace: no shape known yet

def fill(s: String, a: Array<U32>, +i: U32) -> Array<U32>:
  # the board born all-obstruction, the text walked char by char: each
  # tile planted at the cursor, '\n' stepping over this row's right
  # frame cell and the next row's left one - the cursor already sits on
  # the right frame cell, so two flat steps land on the next row's first
  # inner cell, whatever the width
  match s:
    case SNil{}:
      a
    case SCon{'\n', t}:
      fill(t, a, (i + 2 : U32))
    case SCon{h, t}:
      fill(t, Array.set(U32, a, i, mask.of(h)), (i + 1 : U32))

def board.of(s: String, +pw: U32, depth: Nat) -> Array<U32>:
  # the parsed board, the frame included: the cursor starts at the first
  # inner cell, row 1 column 1 of the padded board
  fill(s, [15 : U32^depth], (pw + 1 : U32))

# ---- the deduction -------------------------------------------------------------------
#
# One cell's deduction folds its four neighbors into two masks: the
# directions that may connect (valid) and the directions a known trace
# already connects (forced). A neighbor joins a direction when it is a
# trace pointing back this way; a damaged neighbor leaves the direction
# open without joining it; an obstruction closes it. The six shapes are
# candidates: a shape fits when it covers every forced direction and
# reaches only valid ones, and exactly one fitting shape is the
# deduction.

def shape.hit(+s: U32, +valid: U32, +forced: U32) -> Bool:
  # one shape fitting the masks: it covers every forced direction
  # (s and forced = forced) and reaches only valid ones (s and the
  # invalid set is empty - four-bit masks, so 15 - valid complements)
  Bool.and(U32.is_zero(U32.and(s, U32.sub(15, valid))), U32.is_eq(U32.and(s, forced), forced))

def shapes() -> List<&2, U32>:
  # the six trace masks, in statement order
  Con{3, Con{12, Con{10, Con{6, Con{9, Con{5, Nil{}}}}}}}

def shape.fold(shs: List<&2, U32>, +valid: U32, +forced: U32, +best: U32, +count: U32) -> U32:
  # the shapes folded to the unique one that fits: best keeps it while
  # count is one, and none or several both answer 0 - stay damaged
  match shs:
    case Nil{}:
      Bool.pick(U32, U32.is_eq(count, 1), best, 0)
    case Con{+s, rest}:
      +hit : Bool = shape.hit(s, valid, forced)
      shape.fold(rest, valid, forced, Bool.pick(U32, hit, s, best), (count + Bool.to_u32(hit) : U32))

def deduce.set(m: U32, a: Array<U32>, +i: U32, ch: Bool) -> Array<U32> & Bool:
  # the unique fitting shape planted, the pass flagged changed; none or
  # several fitting, the trace stays damaged
  match m:
    case 0:
      (a, ch)
    case _:
      (Array.set(U32, a, i, m), True{})

def look.rt.got(av: Array<U32> & U32, +pw: U32, +i: U32, +valid: U32, +forced: U32, ch: Bool) -> Array<U32> & Bool:
  # the right neighbor (bit 8, its opposite left 4) - the fourth read
  # done, the fold decided, the cell written
  match av:
    case (a, +n):
      +hits : Bool = Bool.not(U32.is_zero(U32.and(n, 4)))
      +trace : Bool = Bool.and(Bool.not(U32.is_zero(n)), Bool.not(U32.is_eq(n, 15)))
      +joins : Bool = Bool.and(trace, hits)
      +valid2 : U32 = (valid + Bool.pick(U32, joins, 8, Bool.pick(U32, U32.is_zero(n), 8, 0)) : U32)
      +forced2 : U32 = (forced + Bool.pick(U32, joins, 8, 0) : U32)
      deduce.set(shape.fold(shapes(), valid2, forced2, 0, 0), a, i, ch)

def look.lf.got(av: Array<U32> & U32, +pw: U32, +i: U32, +valid: U32, +forced: U32, ch: Bool) -> Array<U32> & Bool:
  # the left neighbor (bit 4, its opposite right 8), then the right one
  match av:
    case (a, +n):
      +hits : Bool = Bool.not(U32.is_zero(U32.and(n, 8)))
      +trace : Bool = Bool.and(Bool.not(U32.is_zero(n)), Bool.not(U32.is_eq(n, 15)))
      +joins : Bool = Bool.and(trace, hits)
      look.rt.got(Array.get(U32, a, (i + 1 : U32)), pw, i,
        (valid + Bool.pick(U32, joins, 4, Bool.pick(U32, U32.is_zero(n), 4, 0)) : U32),
        (forced + Bool.pick(U32, joins, 4, 0) : U32), ch)

def look.dn.got(av: Array<U32> & U32, +pw: U32, +i: U32, +valid: U32, +forced: U32, ch: Bool) -> Array<U32> & Bool:
  # the down neighbor (bit 2, its opposite up 1), then the left neighbor
  match av:
    case (a, +n):
      +hits : Bool = Bool.not(U32.is_zero(U32.and(n, 1)))
      +trace : Bool = Bool.and(Bool.not(U32.is_zero(n)), Bool.not(U32.is_eq(n, 15)))
      +joins : Bool = Bool.and(trace, hits)
      look.lf.got(Array.get(U32, a, (i - 1 : U32)), pw, i,
        (valid + Bool.pick(U32, joins, 2, Bool.pick(U32, U32.is_zero(n), 2, 0)) : U32),
        (forced + Bool.pick(U32, joins, 2, 0) : U32), ch)

def look.up.got(av: Array<U32> & U32, +pw: U32, +i: U32, ch: Bool) -> Array<U32> & Bool:
  # the up neighbor (bit 1, its opposite down 2): its tile joins this
  # cell's direction when it is a trace pointing back this way; a damaged
  # tile leaves the direction open, an obstruction closes it - then the
  # down neighbor
  match av:
    case (a, +n):
      +hits : Bool = Bool.not(U32.is_zero(U32.and(n, 2)))
      +trace : Bool = Bool.and(Bool.not(U32.is_zero(n)), Bool.not(U32.is_eq(n, 15)))
      +joins : Bool = Bool.and(trace, hits)
      look.dn.got(Array.get(U32, a, (i + pw : U32)), pw, i,
        Bool.pick(U32, joins, 1, Bool.pick(U32, U32.is_zero(n), 1, 0)),
        Bool.pick(U32, joins, 1, 0), ch)

def cell.damaged(zero: Bool, a: Array<U32>, +pw: U32, +i: U32, ch: Bool) -> Array<U32> & Bool:
  # a damaged cell gets its neighbors read; every other tile stands as
  # it is
  match zero:
    case True{}:
      look.up.got(Array.get(U32, a, (i - pw : U32)), pw, i, ch)
    case False{}:
      (a, ch)

def cell.fresh(av: Array<U32> & U32, +pw: U32, +i: U32, ch: Bool) -> Array<U32> & Bool:
  # one cell offered the deduction: its own mask read first
  match av:
    case (a, m):
      cell.damaged(U32.is_zero(m), a, pw, i, ch)

def pass.go(fuel: Nat, av: Array<U32> & Bool, +pw: U32, +i: U32) -> Array<U32> & Bool:
  # one pass: every cell offered the deduction, the flat board walked
  # start to end - a cell deduced early in the pass is a neighbor later
  # in it, exactly the statement's own walkthrough
  match fuel av:
    case 0n, done:
      done
    case 1n+f, (a, ch):
      pass.go(f, cell.fresh(Array.get(U32, a, i), pw, i, ch), pw, (i + 1 : U32))

def sweep(fuel: Nat, av: Array<U32> & Bool, +pw: U32, +cells: U32) -> Array<U32>:
  # passes until one deduces nothing: the flag rides the pair (True: the
  # last pass changed something, run another), the fuel a ceiling only -
  # every passing pass deduces at least one trace, so the fuel only has
  # to outlast the tiles
  match fuel av:
    case 0n, (a2, _):
      a2
    case 1n+f, (a2, True{}):
      sweep(f, pass.go(U32.to_nat(cells), (a2, False{}), pw, 0), pw, cells)
    case 1n+f, (a2, False{}):
      a2

def deduce.board(+s: String) -> Array<U32>:
  # the statement's board parsed and swept to its deduction fixpoint
  +w : U32 = width.of(s, 0)
  +cs : U32 = cells.of(s, 0)
  +pw : U32 = (w + 2 : U32)
  +pc : U32 = U32.mul(pw, (U32.div(cs, w) + 2 : U32))
  sweep(U32.to_nat(pc), (board.of(s, pw, map.depth(pc)), True{}), pw, pc)

# ---- the print time ------------------------------------------------------------------
#
# Each trace costs base * (1 + rows-above + 1000*cols-left), 0-indexed -
# in padded coordinates, 1 + (pr - 1) + 1000*(pc - 1). The real board's
# total is past a U32, so the sum is a decimal pair: g billions and a
# rest below a billion. The low limb never wraps: the rest stays under
# 1e9, each product under 1.9e6, so the pair sums under 1.002e9 - and
# the carry crossing at a billion is one pick and one subtraction.

type Score is Data:
  # the print time in microseconds: g billions, s the rest
  Score{g: U32, s: U32}

def base.of(m: U32) -> U32:
  # one trace's base print time: '|' 2, '-' 3, 'F' 5, '7' 7, 'L' 11,
  # 'J' 13 - an obstruction or a left-over damaged trace prints nothing
  match m:
    case 3:
      2
    case 12:
      3
    case 10:
      5
    case 6:
      7
    case 9:
      11
    case 5:
      13
    case _:
      0

def score.summed(+g: U32, +s2: U32) -> Score:
  # the pair with one product folded in: the carry crosses at a billion
  Bool.pick(Score, U32.is_lt(999999999, s2),
    Score{(g + 1 : U32), U32.sub(s2, 1000000000)},
    Score{g, s2})

def score.cell(av: Array<U32> & U32, +g: U32, +s: U32, +pw: U32, +i: U32) -> Array<U32> & Score:
  # one cell timed into the pair: the mask's base times its position
  # factor - the padded coordinates carry the frame (1 + (pr-1) +
  # 1000*(pc-1)), the frame's own cells and the damaged traces
  # multiplying a base of zero. A frame cell's factor wraps, but its
  # product is zero anyway
  match av:
    case (a, m):
      +pr : U32 = U32.div(i, pw)
      +pc : U32 = U32.mod(i, pw)
      +f : U32 = (U32.sub((pr + U32.mul(1000, pc) : U32), 1000) : U32)
      (a, score.summed(g, (s + U32.mul(base.of(m), f) : U32)))

def score.go(fuel: Nat, av: Array<U32> & Score, +pw: U32, +i: U32) -> Array<U32> & Score:
  # the whole padded board walked flat, every cell timed - the frame and
  # the damaged traces cost nothing, so no cell is ever skipped
  match fuel av:
    case 0n, done:
      done
    case 1n+f, (a, Score{g, s}):
      score.go(f, score.cell(Array.get(U32, a, i), g, s, pw, i), pw, (i + 1 : U32))

def score.of(av: Array<U32> & Score) -> Score:
  # the score side of the walk's answer
  match av:
    case (_, sc):
      sc

def part1(+s: String) -> Score:
  # the board deduced to its fixpoint, then every trace timed and summed
  +w : U32 = width.of(s, 0)
  +cs : U32 = cells.of(s, 0)
  +pw : U32 = (w + 2 : U32)
  +pc : U32 = U32.mul(pw, (U32.div(cs, w) + 2 : U32))
  a : Array<U32> = deduce.board(s)
  score.of(score.go(U32.to_nat(pc), (a, Score{0, 0}), pw, 0))

# ---- the boards back as text ---------------------------------------------------------
#
# The laws render the deduced board back to text, so the published
# deductions (the b-files) gate cell for cell.

def char.of(m: U32) -> Char:
  # the mask back as its tile
  match m:
    case 0:
      '.'
    case 3:
      '|'
    case 12:
      '-'
    case 10:
      'F'
    case 6:
      '7'
    case 9:
      'L'
    case 5:
      'J'
    case _:
      '#'

def grid.go(fuel: Nat, av: Array<U32> & U32, +pw: U32, +w: U32, +i: U32, +c: U32, +acc: String) -> String:
  # the inner board walked cell by cell: each tile appended, every row
  # after the first opened with '\n' - a row's first cell sits flat past
  # the frame's first, and from a row's last cell to the next row's first
  # is two flat steps, the frame's pair
  match fuel av:
    case 0n, _:
      acc
    case 1n+f, (a, m):
      +c2 : U32 = U32.mod((c + 1 : U32), w)
      +i2 : U32 = (i + Bool.pick(U32, U32.is_zero(c2), 3, 1) : U32)
      +tile : String = Char.show(char.of(m))
      +acc2 : String = (acc ++ Bool.pick(String,
        Bool.and(U32.is_zero(c), U32.is_gt(i, (pw + 1 : U32))), "\n", "") ++ tile)
      grid.go(f, Array.get(U32, a, i2), pw, w, i2, c2, acc2)

def grid.of(+s: String) -> String:
  # the statement's board, deduced, rendered back as text
  +w : U32 = width.of(s, 0)
  +cs : U32 = cells.of(s, 0)
  +pw : U32 = (w + 2 : U32)
  a : Array<U32> = deduce.board(s)
  grid.go(U32.to_nat(cs), Array.get(U32, a, (pw + 1 : U32)), pw, w, (pw + 1 : U32), 0, "")

# ---- printing ------------------------------------------------------------------------

def pad.go(fuel: Nat, +v: U32, +acc: String) -> String:
  # fuel digits of v, least significant first, each consed onto the
  # front of acc
  match fuel:
    case 0n:
      acc
    case 1n+f:
      pad.go(f, U32.div(v, 10), (Char.show(Char.from_u32((U32.mod(v, 10) + 48 : U32))) ++ acc))

def score.show(sc: Score) -> String:
  # the score as decimal text: the low limb zero-padded to nine digits
  # behind the billions, or alone when there are none
  match sc:
    case Score{+g, +s}:
      Bool.pick(String, U32.is_zero(g), U32.show(s), (U32.show(g) ++ pad.go(9n, s, "")))

# ---- the day -------------------------------------------------------------------------

def part2(s: String) -> Score:
  # the statement's second half: the repair search, not yet ported
  Score{0, 42}

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d09/sample6x6a.txt"), 100000)
    p1 : Score = part1(text)
    p2 : Score = part2(text)
    IO.print("part 1: " ++ score.show(p1) ++ "\npart 2: " ++ score.show(p2))
