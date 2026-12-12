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
  # (bend guide pitfalls, runtime rule 1)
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

# ---- part 2: complete the circuit -------------------------------------------------------
#
# The machine works only when every trace forms ONE single closed
# circuit: each still-damaged trace gets a shape such that all traces
# together form one loop over every non-obstruction cell. Part 1's
# sweep already forced what it could; the rest is a search over the
# still-damaged cells:
#
# - Each still-damaged cell still needs b = 2 - (its forced
#   directions) more connections; the forced directions are the fixed
#   neighbors already pointing back at it. Its open directions lead to
#   other still-damaged cells - the candidate edges, in cm.
# - A chosen edge either merges two components or closes a cycle; a
#   closed cycle is legal only when the component already holds the
#   whole board (comps = 1) - a smaller cycle can never rejoin, so it
#   is dead.
# - A cell that cannot reach its count b is dead, and so is one that
#   would exceed it.
#
# One pass folds a verdict out of every free cell: picked > b is
# dead; picked = b bans its unknown candidates; picked + unknowns < b
# is dead; equal picks them all (each pick unions); more leaves the
# cell unfinished. The pass verdicts: dead beats done (no unfinished
# cell) beats changed beats stall, and passes repeat while anything
# changed. A stalling pass remembers the first unfinished cell's first
# unknown candidate - the branch edge, picked first, banned on
# failure.
#
# The state - the edge states, the per-cell picked counts, the
# union-find forest, the component count - RIDES the recursion: arrays
# are affine, so the branch point clones each (Array.clone answers
# the original beside the copy, and a computed pair can not be a
# scrutinee, so each clone crosses a def boundary as an argument),
# the copy taking the pick, the original the ban. The masks are
# constant through the search (only free cells are rewritten, at the
# completion), so they are re-deduced from the text at the leaf
# instead of riding - one extra sweep, once. The union-find:
# parent[x] = root+1 (0 = x is its own root), each union attaching
# the higher root under the lower.
#
# The union-find is over every non-obstruction cell: the definite
# edges (a fixed cell's own directions, a free cell's forced ones)
# merge their components once per run, before the search.
#
# The search's own shape: the checker forbids mutual recursion (a def
# calls only earlier defs), and the branch's two sub-searches cannot
# call back up the chain - so p2.solve is ONE self-recursive driver
# over a worklist, its results crossing def boundaries as arguments:
# a Job a step (a Run: the state arrays, the branch edge a stalling
# pass remembered, the mode; a Fin: a finished answer come back for
# inspection; a Both: a branch's two sides ferried to the driver's own
# scrutinee), a Next the pending stack - the ban sides pushed under
# the pick sides, the pick-first order the prototype's depth-first
# search kept. A dead job or a failed answer pops the stack; the fuel
# bounds the whole chain, a ceiling measured with the prototype's own
# search profile well under it.


type Fr is Data:
  # one free cell's record: its flat index k, the forced directions f
  # (the fixed neighbors already pointing back at it), the candidate
  # directions cm (the open directions toward other free cells), and
  # the connection count b still needed - two less the forced ones
  Fr{k: U32, f: U32, cm: U32, b: U32}

def p2.opp(+d: U32) -> U32:
  # the opposite direction's bit
  match d:
    case 1:
      2
    case 2:
      1
    case 4:
      8
    case _:
      4

def p2.eid(+pw: U32, +k: U32, +d: U32) -> U32:
  # the edge id of cell k's direction d: 2*cell + bit, bit 0 = the
  # right edge, 1 = the down edge - the left and up directions ride the
  # neighbor's own edges (the left neighbor's right edge, the up
  # neighbor's down edge)
  match d:
    case 8:
      (k + k : U32)
    case 2:
      ((k + k : U32) + 1 : U32)
    case 4:
      ((k + k : U32) - 2 : U32)
    case _:
      (((k + k : U32) - (pw + pw : U32)) + 1 : U32)

def p2.nof(+pw: U32, +k: U32, +d: U32) -> U32:
  # the cell one step from k in direction d
  match d:
    case 1:
      (k - pw : U32)
    case 2:
      (k + pw : U32)
    case 4:
      (k - 1 : U32)
    case _:
      (k + 1 : U32)

def p2.dirs() -> List<&2, U32>:
  # the four directions in scan order: right, down, left, up
  Con{8, Con{2, Con{4, Con{1, Nil{}}}}}

def p2.blank(depth: Nat) -> Array<U32>:
  # a fresh array of zeros, depth cells deep
  [0 : U32^depth]

def p2.verdict(+acc: U32) -> U32:
  # the pass verdict off the folded cell bits - 1 changed, 2
  # unfinished, 4 dead: dead first, then no unfinished cell is done
  # (3), then changed (1), else stall (2)
  match acc:
    case 0:
      3
    case 1:
      1
    case 2:
      2
    case 3:
      1
    case _:
      0

def p2.find.at(fuel: Nat, pv: Array<U32> & U32, +x: U32) -> Array<U32> & U32:
  # one hop of the root walk: parent[x] read beside the forest; 0 = x
  # is its own root, anything else one link up (a parent link is its
  # root plus one, so one less)
  match fuel pv:
    case 0n, (p, _):
      (p, x)
    case 1n+f, (p, 0):
      (p, x)
    case 1n+f, (p, pp):
      +up : U32 = (pp - 1 : U32)
      p2.find.at(f, Array.get(U32, p, up), up)

def p2.find(fuel: Nat, parent: Array<U32>, +x: U32) -> Array<U32> & U32:
  # x's root: the walk started - the fuel a ceiling only
  p2.find.at(fuel, Array.get(U32, parent, x), x)

def p2.union.cyc(p: Array<U32>, +comps: U32, +ru: U32, +rv: U32, eq: Bool) -> Array<U32> & (U32 & Bool):
  # the roots compared: a cycle changes nothing and is legal only when
  # the component already holds every cell; else the higher root under
  # the lower, the component count one down
  match eq:
    case True{}:
      (p, (comps, U32.is_eq(comps, 1)))
    case False{}:
      +hi : U32 = Bool.pick(U32, U32.is_lt(ru, rv), rv, ru)
      +lo : U32 = Bool.pick(U32, U32.is_lt(ru, rv), ru, rv)
      (Array.set(U32, p, hi, (lo + 1 : U32)), ((comps - 1 : U32), True{}))

def p2.union.v(pvv: Array<U32> & U32, +comps: U32, +ru: U32) -> Array<U32> & (U32 & Bool):
  # v's root read: the same root is a cycle, else the higher root goes
  # under the lower
  match pvv:
    case (p, +rv):
      p2.union.cyc(p, comps, ru, rv, U32.is_eq(ru, rv))

def p2.union.u(puv: Array<U32> & U32, +comps: U32, +v: U32) -> Array<U32> & (U32 & Bool):
  # u's root read: v's next
  match puv:
    case (p, ru):
      p2.union.v(p2.find(128n, p, v), comps, ru)

def p2.union(parent: Array<U32>, +comps: U32, +u: U32, +v: U32) -> Array<U32> & (U32 & Bool):
  # u and v offered the same edge: their roots found, then a merge or
  # a cycle verdict - a cycle is legal only when the one component is
  # already the whole board (comps = 1)
  p2.union.u(p2.find(128n, parent, u), comps, v)

def p2.bump.at(+x: U32, pv: Array<U32> & U32) -> Array<U32>:
  # the count read: one added back
  match pv:
    case (picked, +pv):
      Array.set(U32, picked, x, (pv + 1 : U32))

def p2.bump(picked: Array<U32>, +x: U32) -> Array<U32>:
  # one cell's picked count grown by one
  p2.bump.at(x, Array.get(U32, picked, x))

def p2.pick.up.unioned(+pw: U32, +k: U32, +cm: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, picked: Array<U32>, parented: Array<U32> & (U32 & Bool)) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the pick's union answered: a cycle is legal only when the one
  # component already holds every cell, else this cell is dead
  match parented:
    case (parent, (+comps2, legal)):
      match legal:
        case True{}:
          (st, picked, parent, comps2, U32.or(acc, 1), k0, d0)
        case False{}:
          (st, picked, parent, comps2, 4, k0, d0)

def p2.pick.up.at(+pw: U32, +k: U32, +cm: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s1: U32, +v1: U32, u1: Bool) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the up candidate (bit 1): picked if unknown - the
  # chain's last step, the cell changed at its end
  match u1:
    case True{}:
      p2.pick.up.unioned(pw, k, cm, acc, k0, d0, Array.set(U32, st, p2.eid(pw, k, 1), 1), p2.bump(p2.bump(picked, k), v1), p2.union(parent, comps, k, v1))
    case False{}:
      (st, picked, parent, comps, U32.or(acc, 1), k0, d0)

def p2.pick.up(+pw: U32, +k: U32, +cm: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s1: U32) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the up candidate offered: its edge state read
  +v1 : U32 = p2.nof(pw, k, 1)
  p2.pick.up.at(pw, k, cm, comps, acc, k0, d0, st, picked, parent, s1, v1,
    Bool.and(Bool.not(U32.is_zero(U32.and(cm, 1))), U32.is_zero(s1)))

def p2.pick.lf.unioned(+pw: U32, +k: U32, +cm: U32, +acc: U32, +k0: U32, +d0: U32, +s1: U32, st: Array<U32>, picked: Array<U32>, parented: Array<U32> & (U32 & Bool)) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the pick's union answered: a cycle is legal only when the one
  # component already holds every cell, else this cell is dead
  match parented:
    case (parent, (+comps2, legal)):
      match legal:
        case True{}:
          p2.pick.up(pw, k, cm, comps2, acc, k0, d0, st, picked, parent, s1)
        case False{}:
          (st, picked, parent, comps2, 4, k0, d0)

def p2.pick.lf.at(+pw: U32, +k: U32, +cm: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s4: U32, +s1: U32, +v4: U32, u4: Bool) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the left candidate (bit 4): picked if unknown, the
  # up candidate next
  match u4:
    case True{}:
      p2.pick.lf.unioned(pw, k, cm, acc, k0, d0, s1, Array.set(U32, st, p2.eid(pw, k, 4), 1), p2.bump(p2.bump(picked, k), v4), p2.union(parent, comps, k, v4))
    case False{}:
      p2.pick.up(pw, k, cm, comps, acc, k0, d0, st, picked, parent, s1)

def p2.pick.lf(+pw: U32, +k: U32, +cm: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s4: U32, +s1: U32) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the left candidate offered: its edge state read
  +v4 : U32 = p2.nof(pw, k, 4)
  p2.pick.lf.at(pw, k, cm, comps, acc, k0, d0, st, picked, parent, s4, s1, v4,
    Bool.and(Bool.not(U32.is_zero(U32.and(cm, 4))), U32.is_zero(s4)))

def p2.pick.dn.unioned(+pw: U32, +k: U32, +cm: U32, +acc: U32, +k0: U32, +d0: U32, +s4: U32, +s1: U32, st: Array<U32>, picked: Array<U32>, parented: Array<U32> & (U32 & Bool)) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the pick's union answered: a cycle is legal only when the one
  # component already holds every cell, else this cell is dead
  match parented:
    case (parent, (+comps2, legal)):
      match legal:
        case True{}:
          p2.pick.lf(pw, k, cm, comps2, acc, k0, d0, st, picked, parent, s4, s1)
        case False{}:
          (st, picked, parent, comps2, 4, k0, d0)

def p2.pick.dn.at(+pw: U32, +k: U32, +cm: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s2: U32, +s4: U32, +s1: U32, +v2: U32, u2: Bool) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the down candidate (bit 2): picked if unknown, the
  # left candidate next
  match u2:
    case True{}:
      p2.pick.dn.unioned(pw, k, cm, acc, k0, d0, s4, s1, Array.set(U32, st, p2.eid(pw, k, 2), 1), p2.bump(p2.bump(picked, k), v2), p2.union(parent, comps, k, v2))
    case False{}:
      p2.pick.lf(pw, k, cm, comps, acc, k0, d0, st, picked, parent, s4, s1)

def p2.pick.dn(+pw: U32, +k: U32, +cm: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s2: U32, +s4: U32, +s1: U32) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the down candidate offered: its edge state read
  +v2 : U32 = p2.nof(pw, k, 2)
  p2.pick.dn.at(pw, k, cm, comps, acc, k0, d0, st, picked, parent, s2, s4, s1, v2,
    Bool.and(Bool.not(U32.is_zero(U32.and(cm, 2))), U32.is_zero(s2)))

def p2.pick.rt.unioned(+pw: U32, +k: U32, +cm: U32, +acc: U32, +k0: U32, +d0: U32, +s2: U32, +s4: U32, +s1: U32, st: Array<U32>, picked: Array<U32>, parented: Array<U32> & (U32 & Bool)) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the pick's union answered: a cycle is legal only when the one
  # component already holds every cell, else this cell is dead
  match parented:
    case (parent, (+comps2, legal)):
      match legal:
        case True{}:
          p2.pick.dn(pw, k, cm, comps2, acc, k0, d0, st, picked, parent, s2, s4, s1)
        case False{}:
          (st, picked, parent, comps2, 4, k0, d0)

def p2.pick.rt.at(+pw: U32, +k: U32, +cm: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s8: U32, +s2: U32, +s4: U32, +s1: U32, +v8: U32, u8: Bool) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the right candidate (bit 8): picked if unknown, the
  # down candidate next
  match u8:
    case True{}:
      p2.pick.rt.unioned(pw, k, cm, acc, k0, d0, s2, s4, s1, Array.set(U32, st, p2.eid(pw, k, 8), 1), p2.bump(p2.bump(picked, k), v8), p2.union(parent, comps, k, v8))
    case False{}:
      p2.pick.dn(pw, k, cm, comps, acc, k0, d0, st, picked, parent, s2, s4, s1)

def p2.pick.rt(+pw: U32, +k: U32, +cm: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s8: U32, +s2: U32, +s4: U32, +s1: U32) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the right candidate offered: its edge state read
  +v8 : U32 = p2.nof(pw, k, 8)
  p2.pick.rt.at(pw, k, cm, comps, acc, k0, d0, st, picked, parent, s8, s2, s4, s1, v8,
    Bool.and(Bool.not(U32.is_zero(U32.and(cm, 8))), U32.is_zero(s8)))


def p2.ban.up.at(+pw: U32, +k: U32, +cm: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s1: U32, +v1: U32, u1: Bool) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the up candidate (bit 1): banned if unknown - the
  # chain's last step, the cell changed iff anything banned
  match u1:
    case True{}:
      (Array.set(U32, st, p2.eid(pw, k, 1), 2), picked, parent, comps, U32.or(acc, 1), k0, d0)
    case False{}:
      (st, picked, parent, comps, acc, k0, d0)

def p2.ban.up(+pw: U32, +k: U32, +cm: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s1: U32) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the up candidate offered: its edge state read
  +v1 : U32 = p2.nof(pw, k, 1)
  p2.ban.up.at(pw, k, cm, comps, acc, k0, d0, st, picked, parent, s1, v1,
    Bool.and(Bool.not(U32.is_zero(U32.and(cm, 1))), U32.is_zero(s1)))

def p2.ban.lf.at(+pw: U32, +k: U32, +cm: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s4: U32, +s1: U32, +v4: U32, u4: Bool) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the left candidate (bit 4): banned if unknown, the
  # up candidate next
  match u4:
    case True{}:
      p2.ban.up(pw, k, cm, comps, U32.or(acc, 1), k0, d0, Array.set(U32, st, p2.eid(pw, k, 4), 2), picked, parent, s1)
    case False{}:
      p2.ban.up(pw, k, cm, comps, acc, k0, d0, st, picked, parent, s1)

def p2.ban.lf(+pw: U32, +k: U32, +cm: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s4: U32, +s1: U32) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the left candidate offered: its edge state read
  +v4 : U32 = p2.nof(pw, k, 4)
  p2.ban.lf.at(pw, k, cm, comps, acc, k0, d0, st, picked, parent, s4, s1, v4,
    Bool.and(Bool.not(U32.is_zero(U32.and(cm, 4))), U32.is_zero(s4)))

def p2.ban.dn.at(+pw: U32, +k: U32, +cm: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s2: U32, +s4: U32, +s1: U32, +v2: U32, u2: Bool) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the down candidate (bit 2): banned if unknown, the
  # left candidate next
  match u2:
    case True{}:
      p2.ban.lf(pw, k, cm, comps, U32.or(acc, 1), k0, d0, Array.set(U32, st, p2.eid(pw, k, 2), 2), picked, parent, s4, s1)
    case False{}:
      p2.ban.lf(pw, k, cm, comps, acc, k0, d0, st, picked, parent, s4, s1)

def p2.ban.dn(+pw: U32, +k: U32, +cm: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s2: U32, +s4: U32, +s1: U32) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the down candidate offered: its edge state read
  +v2 : U32 = p2.nof(pw, k, 2)
  p2.ban.dn.at(pw, k, cm, comps, acc, k0, d0, st, picked, parent, s2, s4, s1, v2,
    Bool.and(Bool.not(U32.is_zero(U32.and(cm, 2))), U32.is_zero(s2)))

def p2.ban.rt.at(+pw: U32, +k: U32, +cm: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s8: U32, +s2: U32, +s4: U32, +s1: U32, +v8: U32, u8: Bool) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the right candidate (bit 8): banned if unknown, the
  # down candidate next
  match u8:
    case True{}:
      p2.ban.dn(pw, k, cm, comps, U32.or(acc, 1), k0, d0, Array.set(U32, st, p2.eid(pw, k, 8), 2), picked, parent, s2, s4, s1)
    case False{}:
      p2.ban.dn(pw, k, cm, comps, acc, k0, d0, st, picked, parent, s2, s4, s1)

def p2.ban.rt(+pw: U32, +k: U32, +cm: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s8: U32, +s2: U32, +s4: U32, +s1: U32) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the right candidate offered: its edge state read
  +v8 : U32 = p2.nof(pw, k, 8)
  p2.ban.rt.at(pw, k, cm, comps, acc, k0, d0, st, picked, parent, s8, s2, s4, s1, v8,
    Bool.and(Bool.not(U32.is_zero(U32.and(cm, 8))), U32.is_zero(s8)))
def p2.choose.ex(+pw: U32, +k: U32, +cm: U32, +b: U32, +pk: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, +unk: U32, +fd: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s8: U32, +s2: U32, +s4: U32, +s1: U32, ex: Bool) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # picked + unknowns = needed: every unknown candidate picked, each
  # union legal-checked; more leaves the cell unfinished - the first
  # unfinished cell is the branch edge
  match ex:
    case True{}:
      p2.pick.rt(pw, k, cm, comps, acc, k0, d0, st, picked, parent, s8, s2, s4, s1)
    case False{}:
      (st, picked, parent, comps, U32.or(acc, 2), Bool.pick(U32, U32.is_zero(k0), k, k0), Bool.pick(U32, U32.is_zero(k0), fd, d0))


def p2.choose.lt(+pw: U32, +k: U32, +cm: U32, +b: U32, +pk: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, +unk: U32, +fd: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s8: U32, +s2: U32, +s4: U32, +s1: U32, lt: Bool) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # picked + unknowns under needed: the cell can never fill - dead;
  # else equal picks, else unfinished
  match lt:
    case True{}:
      (st, picked, parent, comps, 4, k0, d0)
    case False{}:
      p2.choose.ex(pw, k, cm, b, pk, comps, acc, k0, d0, unk, fd, st, picked, parent, s8, s2, s4, s1, U32.is_eq((pk + unk : U32), b))


def p2.choose.eq(+pw: U32, +k: U32, +cm: U32, +b: U32, +pk: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, +unk: U32, +fd: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s8: U32, +s2: U32, +s4: U32, +s1: U32, eq: Bool) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # picked = needed: every unknown candidate banned; else the counts
  # compared
  match eq:
    case True{}:
      p2.ban.rt(pw, k, cm, comps, acc, k0, d0, st, picked, parent, s8, s2, s4, s1)
    case False{}:
      p2.choose.lt(pw, k, cm, b, pk, comps, acc, k0, d0, unk, fd, st, picked, parent, s8, s2, s4, s1, U32.is_lt((pk + unk : U32), b))


def p2.choose.go(+pw: U32, +k: U32, +cm: U32, +b: U32, +pk: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +s8: U32, +s2: U32, +s4: U32, +s1: U32) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the four edge states in hand: the unknown candidates counted, the
  # first unknown one remembered, the cell classified
  +u8 : U32 = Bool.to_u32(Bool.and(Bool.not(U32.is_zero(U32.and(cm, 8))), U32.is_zero(s8)))
  +u2 : U32 = Bool.to_u32(Bool.and(Bool.not(U32.is_zero(U32.and(cm, 2))), U32.is_zero(s2)))
  +u4 : U32 = Bool.to_u32(Bool.and(Bool.not(U32.is_zero(U32.and(cm, 4))), U32.is_zero(s4)))
  +u1 : U32 = Bool.to_u32(Bool.and(Bool.not(U32.is_zero(U32.and(cm, 1))), U32.is_zero(s1)))
  +unk : U32 = (u8 + u2 + u4 + u1 : U32)
  +fd : U32 = Bool.pick(U32, Bool.not(U32.is_zero(u8)), 8, Bool.pick(U32, Bool.not(U32.is_zero(u2)), 2, Bool.pick(U32, Bool.not(U32.is_zero(u4)), 4, Bool.pick(U32, Bool.not(U32.is_zero(u1)), 1, 0))))
  p2.choose.eq(pw, k, cm, b, pk, comps, acc, k0, d0, unk, fd, st, picked, parent, s8, s2, s4, s1, U32.is_eq(pk, b))



def p2.state.up(+pw: U32, +k: U32, +cm: U32, +b: U32, +pk: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, picked: Array<U32>, parent: Array<U32>, +s8: U32, +s2: U32, +s4: U32, sv: Array<U32> & U32) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the up edge's state read beside the array: the four in hand, the cell classified
  match sv:
    case (st, +s1):
      p2.choose.go(pw, k, cm, b, pk, comps, acc, k0, d0, st, picked, parent, s8, s2, s4, s1)

def p2.state.lf(+pw: U32, +k: U32, +cm: U32, +b: U32, +pk: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, picked: Array<U32>, parent: Array<U32>, +s8: U32, +s2: U32, sv: Array<U32> & U32) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the left edge's state read beside the array: the next read passed on
  match sv:
    case (st, +s4):
      p2.state.up(pw, k, cm, b, pk, comps, acc, k0, d0, picked, parent, s8, s2, s4, Array.get(U32, st, p2.eid(pw, k, 1)))

def p2.state.dn(+pw: U32, +k: U32, +cm: U32, +b: U32, +pk: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, picked: Array<U32>, parent: Array<U32>, +s8: U32, sv: Array<U32> & U32) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the down edge's state read beside the array: the next read passed on
  match sv:
    case (st, +s2):
      p2.state.lf(pw, k, cm, b, pk, comps, acc, k0, d0, picked, parent, s8, s2, Array.get(U32, st, p2.eid(pw, k, 4)))

def p2.state.rt(+pw: U32, +k: U32, +cm: U32, +b: U32, +pk: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, picked: Array<U32>, parent: Array<U32>, sv: Array<U32> & U32) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the right edge's state read beside the array: the next read passed on
  match sv:
    case (st, +s8):
      p2.state.dn(pw, k, cm, b, pk, comps, acc, k0, d0, picked, parent, s8, Array.get(U32, st, p2.eid(pw, k, 2)))


def p2.cell.class(+pw: U32, +k: U32, +cm: U32, +b: U32, +pk: U32, +comps: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, over: Bool) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the picked count against the needed: over is dead, else the four
  # edge states read in scan order
  match over:
    case True{}:
      (st, picked, parent, comps, U32.or(acc, 4), k0, d0)
    case False{}:
      p2.state.rt(pw, k, cm, b, pk, comps, acc, k0, d0, picked, parent, Array.get(U32, st, p2.eid(pw, k, 8)))

def p2.cell.read(+k: U32, +cm: U32, +b: U32, +comps: U32, +pw: U32, +acc: U32, +k0: U32, +d0: U32, st: Array<U32>, parent: Array<U32>, pkv: Array<U32> & U32) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # the picked count read beside the array
  match pkv:
    case (picked, +pk):
      p2.cell.class(pw, k, cm, b, pk, comps, acc, k0, d0, st, picked, parent, U32.is_lt(b, pk))

def p2.cell(+r: Fr, st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +comps: U32, +pw: U32, +acc: U32, +k0: U32, +d0: U32) -> Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32:
  # one free cell's scan: the record split, the picked count read
  match r:
    case Fr{+k, +f, +cm, +b}:
      p2.cell.read(k, cm, b, comps, pw, acc, k0, d0, st, parent, Array.get(U32, picked, k))


def p2.fold.cons(+r: Fr, got: Array<U32> & Array<U32> & Array<U32> & U32 & (List<&2, Fr>) & U32 & U32 & U32) -> Array<U32> & Array<U32> & Array<U32> & U32 & (List<&2, Fr>) & U32 & U32 & U32:
  # the folded tail's answer with this cell's record consed back on
  match got:
    case (st, picked, parent, comps, free, acc, k0, d0):
      (st, picked, parent, comps, Con{r, free}, acc, k0, d0)

def p2.fold.go(fuel: Nat, free: List<&2, Fr>, cellv: Array<U32> & Array<U32> & Array<U32> & U32 & U32 & U32 & U32, +pw: U32) -> Array<U32> & Array<U32> & Array<U32> & U32 & (List<&2, Fr>) & U32 & U32 & U32:
  # one pass over the free cells, the running state the scrutinee: each
  # cell scanned into the state, the verdict bits folded - the fuel a
  # ceiling over the walk only
  match fuel free cellv:
    case 0n, f, (st, picked, parent, comps, acc, k0, d0):
      (st, picked, parent, comps, f, acc, k0, d0)
    case 1n+f, Nil{}, (st, picked, parent, comps, acc, k0, d0):
      (st, picked, parent, comps, Nil{}, acc, k0, d0)
    case 1n+f, Con{+r, t}, (st, picked, parent, comps, acc, k0, d0):
      p2.fold.cons(r, p2.fold.go(f, t, p2.cell(r, st, picked, parent, comps, pw, acc, k0, d0), pw))

type Job is Type:
  # one search step: a Run is the state arrays with the component
  # count, the branch edge a stalling pass remembered (k0 the first
  # unfinished free cell, d0 its first unknown candidate), and the
  # mode - 1 a pass to run, 2 the stall to branch, 3 the completion, 0
  # dead. A Fin is a finished answer come back for inspection; a Both
  # is a branch's two sides ferried to the driver's own scrutinee
  Run{st: Array<U32>, picked: Array<U32>, parent: Array<U32>, comps: U32, k0: U32, d0: U32, mode: U32}
  Fin{answer: Maybe<&2, Score>}
  Both{pick: Job, ban: Job}

type Next is Type:
  # the pending work: a job over the rest, or nothing - the ban sides
  # stack here while the pick sides run
  Stop{}
  More{job: Job, rest: Next}

def p2.rec.up(got: Array<U32> & U32, +pw: U32, +k: U32, +f: U32, +cm: U32) -> Array<U32> & Fr:
  # the up neighbor (bit 1, its opposite down 2) read: the fourth done,
  # the record assembled - the needed count two less the forced bits.
  # A full two-bit forcing never survives part 1 (its shape unique), so
  # the count lives; a wider forcing wraps, and the cell reads dead in
  # the scan's under-count check either way
  match got:
    case (a, +n):
      +hits : Bool = Bool.not(U32.is_zero(U32.and(n, 2)))
      +trace : Bool = Bool.and(Bool.not(U32.is_zero(n)), Bool.not(U32.is_eq(n, 15)))
      +joins : Bool = Bool.and(trace, hits)
      +f2 : U32 = (f + Bool.pick(U32, joins, 1, 0) : U32)
      +q1 : U32 = Bool.to_u32(Bool.not(U32.is_zero(U32.and(f2, 1))))
      +q2 : U32 = Bool.to_u32(Bool.not(U32.is_zero(U32.and(f2, 2))))
      +q4 : U32 = Bool.to_u32(Bool.not(U32.is_zero(U32.and(f2, 4))))
      +q8 : U32 = Bool.to_u32(Bool.not(U32.is_zero(U32.and(f2, 8))))
      (a, Fr{k, f2, (cm + Bool.pick(U32, U32.is_zero(n), 1, 0) : U32), U32.sub(2, (q1 + q2 + q4 + q8 : U32))})

def p2.rec.lf(got: Array<U32> & U32, +pw: U32, +k: U32, +f: U32, +cm: U32) -> Array<U32> & Fr:
  # the left neighbor (bit 4, its opposite right 8) read; the up next
  match got:
    case (a, +n):
      +hits : Bool = Bool.not(U32.is_zero(U32.and(n, 8)))
      +trace : Bool = Bool.and(Bool.not(U32.is_zero(n)), Bool.not(U32.is_eq(n, 15)))
      +joins : Bool = Bool.and(trace, hits)
      p2.rec.up(Array.get(U32, a, (k - pw : U32)), pw, k,
        (f + Bool.pick(U32, joins, 4, 0) : U32),
        (cm + Bool.pick(U32, U32.is_zero(n), 4, 0) : U32))

def p2.rec.dn(got: Array<U32> & U32, +pw: U32, +k: U32, +f: U32, +cm: U32) -> Array<U32> & Fr:
  # the down neighbor (bit 2, its opposite up 1) read; the left next
  match got:
    case (a, +n):
      +hits : Bool = Bool.not(U32.is_zero(U32.and(n, 1)))
      +trace : Bool = Bool.and(Bool.not(U32.is_zero(n)), Bool.not(U32.is_eq(n, 15)))
      +joins : Bool = Bool.and(trace, hits)
      p2.rec.lf(Array.get(U32, a, (k - 1 : U32)), pw, k,
        (f + Bool.pick(U32, joins, 2, 0) : U32),
        (cm + Bool.pick(U32, U32.is_zero(n), 2, 0) : U32))

def p2.rec.rt(got: Array<U32> & U32, +pw: U32, +k: U32, +f: U32, +cm: U32) -> Array<U32> & Fr:
  # the right neighbor (bit 8, its opposite left 4) read: the forced
  # and candidate bits folded by plain arithmetic; the down neighbor
  # next
  match got:
    case (a, +n):
      +hits : Bool = Bool.not(U32.is_zero(U32.and(n, 4)))
      +trace : Bool = Bool.and(Bool.not(U32.is_zero(n)), Bool.not(U32.is_eq(n, 15)))
      +joins : Bool = Bool.and(trace, hits)
      p2.rec.dn(Array.get(U32, a, (k + pw : U32)), pw, k,
        (f + Bool.pick(U32, joins, 8, 0) : U32),
        (cm + Bool.pick(U32, U32.is_zero(n), 8, 0) : U32))

def p2.rec(a: Array<U32>, +pw: U32, +k: U32) -> Array<U32> & Fr:
  # one free cell's record: the four neighbors read in scan order -
  # the right one first - a fixed neighbor pointing back forcing this
  # direction, a damaged one offering it as a candidate
  p2.rec.rt(Array.get(U32, a, (k + 1 : U32)), pw, k, 0, 0)

def p2.union.drop(parented: Array<U32> & (U32 & Bool)) -> Array<U32> & U32:
  # a definite edge's union beside its legality: dropped - a cycle among
  # the definite edges merges nothing, and the init unions run blind on
  # the component count
  match parented:
    case (p, (+c, ok)):
      (p, c)

def p2.recs.un1.if(parent: Array<U32>, +comps: U32, +pw: U32, +k: U32, +f: U32, hit: Bool) -> Array<U32> & U32:
  # the up forced direction's verdict: the chain's end - the forest
  # beside the component count
  match hit:
    case True{}:
      p2.union.drop(p2.union(parent, comps, k, p2.nof(pw, k, 1)))
    case False{}:
      (parent, comps)

def p2.recs.un1(got: Array<U32> & U32, +pw: U32, +k: U32, +f: U32) -> Array<U32> & U32:
  # the up forced direction (bit 1): unioned when f holds it
  match got:
    case (parent, +comps):
      p2.recs.un1.if(parent, comps, pw, k, f, Bool.not(U32.is_zero(U32.and(f, 1))))

def p2.recs.un4.if(parent: Array<U32>, +comps: U32, +pw: U32, +k: U32, +f: U32, hit: Bool) -> Array<U32> & U32:
  # the left forced direction's verdict: the union run, the up one next
  match hit:
    case True{}:
      p2.recs.un1(p2.union.drop(p2.union(parent, comps, k, p2.nof(pw, k, 4))), pw, k, f)
    case False{}:
      p2.recs.un1((parent, comps), pw, k, f)

def p2.recs.un4(got: Array<U32> & U32, +pw: U32, +k: U32, +f: U32) -> Array<U32> & U32:
  # the left forced direction (bit 4): unioned when f holds it
  match got:
    case (parent, +comps):
      p2.recs.un4.if(parent, comps, pw, k, f, Bool.not(U32.is_zero(U32.and(f, 4))))

def p2.recs.un2.if(parent: Array<U32>, +comps: U32, +pw: U32, +k: U32, +f: U32, hit: Bool) -> Array<U32> & U32:
  # the down forced direction's verdict: the union run, the left one
  # next
  match hit:
    case True{}:
      p2.recs.un4(p2.union.drop(p2.union(parent, comps, k, p2.nof(pw, k, 2))), pw, k, f)
    case False{}:
      p2.recs.un4((parent, comps), pw, k, f)

def p2.recs.un2(got: Array<U32> & U32, +pw: U32, +k: U32, +f: U32) -> Array<U32> & U32:
  # the down forced direction (bit 2): unioned when f holds it
  match got:
    case (parent, +comps):
      p2.recs.un2.if(parent, comps, pw, k, f, Bool.not(U32.is_zero(U32.and(f, 2))))

def p2.recs.un8.if(parent: Array<U32>, +comps: U32, +pw: U32, +k: U32, +f: U32, hit: Bool) -> Array<U32> & U32:
  # the right forced direction's verdict: the union run, the down one
  # next
  match hit:
    case True{}:
      p2.recs.un2(p2.union.drop(p2.union(parent, comps, k, p2.nof(pw, k, 8))), pw, k, f)
    case False{}:
      p2.recs.un2((parent, comps), pw, k, f)

def p2.recs.un8(parent: Array<U32>, +comps: U32, +pw: U32, +k: U32, +f: U32) -> Array<U32> & U32:
  # the right forced direction (bit 8): unioned when f holds it
  p2.recs.un8.if(parent, comps, pw, k, f, Bool.not(U32.is_zero(U32.and(f, 8))))

def p2.recs.united(got: Array<U32> & U32, a: Array<U32>, +k: U32, +f: U32, +cm: U32, +b: U32, +recs: List<&2, Fr>) -> Array<U32> & Array<U32> & U32 & (List<&2, Fr>):
  # the forced unions answered beside the array: the record rebuilt from
  # its own binders and consed onto the list, the state answered
  match got:
    case (parent, +comps2):
      (a, parent, comps2, Con{Fr{k, f, cm, b}, recs})

def p2.recs.cons(recd: Array<U32> & Fr, parent: Array<U32>, +comps: U32, +recs: List<&2, Fr>, +pw: U32) -> Array<U32> & Array<U32> & U32 & (List<&2, Fr>):
  # the record beside the array: its forced bits' unions run inline - no
  # separate free-init family - the record consed on the way out
  match recd:
    case (a, Fr{+k, +f, +cm, +b}):
      p2.recs.united(p2.recs.un8(parent, comps, pw, k, f), a, k, f, cm, b, recs)

def p2.recs.cell(got: Array<U32> & U32, +i: U32, parent: Array<U32>, +comps: U32, +recs: List<&2, Fr>, +pw: U32) -> Array<U32> & Array<U32> & U32 & (List<&2, Fr>):
  # one cell's mask beside the array: a damaged cell gets its record
  # built, its forced unions run, the record consed; every other tile
  # leaves the state alone
  match got:
    case (a, m):
      match m:
        case 0:
          p2.recs.cons(p2.rec(a, pw, i), parent, comps, recs, pw)
        case _:
          (a, parent, comps, recs)

def p2.recs.go(fuel: Nat, +i: U32, st: Array<U32> & Array<U32> & U32 & (List<&2, Fr>), +pw: U32) -> Array<U32> & Array<U32> & U32 & (List<&2, Fr>):
  # the cells walked from the last down to the first: each free cell
  # offered the record walk, the records consed so the list ends
  # ascending - the prototype's own scan order - the board, the forest
  # and the count answered
  match fuel i st:
    case 0n, _, done:
      done
    case 1n+f, _, (a, parent, comps, recs):
      p2.recs.go(f, (i - 1 : U32), p2.recs.cell(Array.get(U32, a, i), i, parent, comps, recs, pw), pw)

def p2.obs.go(fuel: Nat, +i: U32, got: Array<U32> & U32, +acc: U32) -> Array<U32> & U32:
  # one cell read beside the array: a non-obstruction joins the count,
  # the cursor one on; the fuel spent, the board beside the count
  match fuel i got:
    case 0n, _, (a, m):
      (a, acc)
    case 1n+f, _, (a, m):
      p2.obs.go(f, (i + 1 : U32), Array.get(U32, a, (i + 1 : U32)),
        (acc + Bool.to_u32(Bool.not(U32.is_eq(m, 15))) : U32))

def p2.obs(a: Array<U32>, +pc: U32) -> Array<U32> & U32:
  # the cells counted: the non-obstructions one component each - the
  # initial figure the definite edges then merge
  p2.obs.go(U32.to_nat(pc), 0, Array.get(U32, a, 0), 0)

def p2.fx.done(got: Array<U32> & U32, a: Array<U32>) -> Array<U32> & Array<U32> & U32:
  # the last union answered: the state rebuilt with the array
  match got:
    case (parent, +comps):
      (a, parent, comps)

def p2.fx.un1.if(a: Array<U32>, +m: U32, +i: U32, parent: Array<U32>, +comps: U32, +pw: U32, hit: Bool) -> Array<U32> & Array<U32> & U32:
  # the up mask bit (1)'s verdict: the chain's end - the state answered
  # with the array
  match hit:
    case True{}:
      p2.fx.done(p2.union.drop(p2.union(parent, comps, i, p2.nof(pw, i, 1))), a)
    case False{}:
      (a, parent, comps)

def p2.fx.un1(got: Array<U32> & U32, a: Array<U32>, +m: U32, +i: U32, +pw: U32) -> Array<U32> & Array<U32> & U32:
  # the up mask bit (1): unioned when the mask holds it
  match got:
    case (parent, +comps):
      p2.fx.un1.if(a, m, i, parent, comps, pw, Bool.not(U32.is_zero(U32.and(m, 1))))

def p2.fx.un4.if(a: Array<U32>, +m: U32, +i: U32, parent: Array<U32>, +comps: U32, +pw: U32, hit: Bool) -> Array<U32> & Array<U32> & U32:
  # the left mask bit (4)'s verdict: the union run, the up bit next
  match hit:
    case True{}:
      p2.fx.un1(p2.union.drop(p2.union(parent, comps, i, p2.nof(pw, i, 4))), a, m, i, pw)
    case False{}:
      p2.fx.un1((parent, comps), a, m, i, pw)

def p2.fx.un4(got: Array<U32> & U32, a: Array<U32>, +m: U32, +i: U32, +pw: U32) -> Array<U32> & Array<U32> & U32:
  # the left mask bit (4): unioned when the mask holds it
  match got:
    case (parent, +comps):
      p2.fx.un4.if(a, m, i, parent, comps, pw, Bool.not(U32.is_zero(U32.and(m, 4))))

def p2.fx.un2.if(a: Array<U32>, +m: U32, +i: U32, parent: Array<U32>, +comps: U32, +pw: U32, hit: Bool) -> Array<U32> & Array<U32> & U32:
  # the down mask bit (2)'s verdict: the union run, the left bit next
  match hit:
    case True{}:
      p2.fx.un4(p2.union.drop(p2.union(parent, comps, i, p2.nof(pw, i, 2))), a, m, i, pw)
    case False{}:
      p2.fx.un4((parent, comps), a, m, i, pw)

def p2.fx.un2(got: Array<U32> & U32, a: Array<U32>, +m: U32, +i: U32, +pw: U32) -> Array<U32> & Array<U32> & U32:
  # the down mask bit (2): unioned when the mask holds it
  match got:
    case (parent, +comps):
      p2.fx.un2.if(a, m, i, parent, comps, pw, Bool.not(U32.is_zero(U32.and(m, 2))))

def p2.fx.un8.if(a: Array<U32>, +m: U32, +i: U32, parent: Array<U32>, +comps: U32, +pw: U32, hit: Bool) -> Array<U32> & Array<U32> & U32:
  # the right mask bit (8)'s verdict: the union run, the down bit next
  match hit:
    case True{}:
      p2.fx.un2(p2.union.drop(p2.union(parent, comps, i, p2.nof(pw, i, 8))), a, m, i, pw)
    case False{}:
      p2.fx.un2((parent, comps), a, m, i, pw)

def p2.fx.un8(a: Array<U32>, +m: U32, +i: U32, parent: Array<U32>, +comps: U32, +pw: U32) -> Array<U32> & Array<U32> & U32:
  # the right mask bit (8): unioned when the mask holds it
  p2.fx.un8.if(a, m, i, parent, comps, pw, Bool.not(U32.is_zero(U32.and(m, 8))))

def p2.fx.fixed(a: Array<U32>, +m: U32, +i: U32, parent: Array<U32>, +comps: U32, +pw: U32, fixed: Bool) -> Array<U32> & Array<U32> & U32:
  # a fixed cell unions along its own mask bits; a free cell or an
  # obstruction skips - the state alone answered. No frame check: a
  # fixed trace pointing off-board would make the board unsolvable,
  # and the real board solves
  match fixed:
    case True{}:
      p2.fx.un8(a, m, i, parent, comps, pw)
    case False{}:
      (a, parent, comps)

def p2.fx.cell(got: Array<U32> & U32, +i: U32, parent: Array<U32>, +comps: U32, +pw: U32) -> Array<U32> & Array<U32> & U32:
  # one cell's mask beside the array: the fixed test decided next - a
  # fixed cell a mask that is neither empty nor every direction
  match got:
    case (a, +m):
      p2.fx.fixed(a, m, i, parent, comps, pw,
        Bool.and(Bool.not(U32.is_zero(m)), Bool.not(U32.is_eq(m, 15))))

def p2.fx.go(fuel: Nat, +i: U32, st: Array<U32> & Array<U32> & U32, +pw: U32) -> Array<U32> & U32:
  # the cells walked from the last down to the first: each fixed cell
  # unioned along its own mask bits - the free cells and the
  # obstructions skipped by the mask checks; the board dropped at the
  # end (the search re-deduces from the text), the forest and the count
  # answered
  match fuel i st:
    case 0n, _, (a, parent, comps):
      (parent, comps)
    case 1n+f, _, (a, parent, comps):
      p2.fx.go(f, (i - 1 : U32), p2.fx.cell(Array.get(U32, a, i), i, parent, comps, pw), pw)

def p2.done.up(sv: Array<U32> & U32, +k: U32, +m: U32, +cm: U32, a: Array<U32>, +pw: U32) -> Array<U32> & Array<U32>:
  # the up edge's state read: the mask complete - the forced bits union
  # the picked candidates, two directions exactly - the shape planted
  match sv:
    case (st, +s1):
      (st, Array.set(U32, a, k,
        (m + Bool.pick(U32, Bool.and(Bool.not(U32.is_zero(U32.and(cm, 1))), U32.is_eq(s1, 1)), 1, 0) : U32)))

def p2.done.lf(sv: Array<U32> & U32, +k: U32, +m: U32, +cm: U32, a: Array<U32>, +pw: U32) -> Array<U32> & Array<U32>:
  # the left edge's state beside the array: a picked candidate joins
  # the mask; the up edge's state read next
  match sv:
    case (st, +s4):
      p2.done.up(Array.get(U32, st, p2.eid(pw, k, 1)), k,
        (m + Bool.pick(U32, Bool.and(Bool.not(U32.is_zero(U32.and(cm, 4))), U32.is_eq(s4, 1)), 4, 0) : U32),
        cm, a, pw)

def p2.done.dn(sv: Array<U32> & U32, +k: U32, +m: U32, +cm: U32, a: Array<U32>, +pw: U32) -> Array<U32> & Array<U32>:
  # the down edge's state beside the array: a picked candidate joins
  # the mask; the left edge's state read next
  match sv:
    case (st, +s2):
      p2.done.lf(Array.get(U32, st, p2.eid(pw, k, 4)), k,
        (m + Bool.pick(U32, Bool.and(Bool.not(U32.is_zero(U32.and(cm, 2))), U32.is_eq(s2, 1)), 2, 0) : U32),
        cm, a, pw)

def p2.done.rt(sv: Array<U32> & U32, +k: U32, +f: U32, +cm: U32, a: Array<U32>, +pw: U32) -> Array<U32> & Array<U32>:
  # the right edge's state beside the array: a picked candidate joins
  # the mask; the down edge's state read next
  match sv:
    case (st, +s8):
      p2.done.dn(Array.get(U32, st, p2.eid(pw, k, 2)), k,
        (f + Bool.pick(U32, Bool.and(Bool.not(U32.is_zero(U32.and(cm, 8))), U32.is_eq(s8, 1)), 8, 0) : U32),
        cm, a, pw)

def p2.done.cell(r: Fr, st: Array<U32>, a: Array<U32>, +pw: U32) -> Array<U32> & Array<U32>:
  # one free cell's shape planted: the record split, the right edge's
  # state read first
  match r:
    case Fr{+k, +f, +cm, +b}:
      p2.done.rt(Array.get(U32, st, p2.eid(pw, k, 8)), k, f, cm, a, pw)

def p2.done.go(free: List<&2, Fr>, boards: Array<U32> & Array<U32>, +pw: U32, +pc: U32) -> Job:
  # the free cells walked: each one's shape planted into the fresh
  # board; the list spent, the whole padded board timed - the answer
  # wrapped for the driver's inspection
  match free boards:
    case Nil{}, (st, a):
      Fin{Some{score.of(score.go(U32.to_nat(pc), (a, Score{0, 0}), pw, 0))}}
    case Con{r, rest}, (st, a):
      p2.done.go(rest, p2.done.cell(r, st, a, pw), pw, pc)

def p2.done.check(free: List<&2, Fr>, st: Array<U32>, +pw: U32, +pc: U32, +s: String, one: Bool) -> Job:
  # the completing leaf: one component is the closed circuit - the masks
  # re-deduced from the text (they never ride the search), the free
  # cells' shapes planted into them, the board timed. Anything else
  # dead: a cycle closed before the whole board joined can never rejoin
  match one:
    case True{}:
      p2.done.go(free, (st, deduce.board(s)), pw, pc)
    case False{}:
      Fin{None{}}

def p2.branch.unioned(got: Array<U32> & (U32 & Bool), st_c: Array<U32>, picked_c: Array<U32>, st_ban: Array<U32>, picked_o: Array<U32>, parent_o: Array<U32>, +comps: U32) -> Job:
  # the pick's union answered: a cycle is legal only as the whole
  # board's own closing edge - an illegal pick dies at once, the ban
  # side still answered under it
  match got:
    case (parent_c, (+comps2, legal)):
      match legal:
        case True{}:
          Both{Run{st_c, picked_c, parent_c, comps2, 0, 0, 1}, Run{st_ban, picked_o, parent_o, comps, 0, 0, 1}}
        case False{}:
          Both{Fin{None{}}, Run{st_ban, picked_o, parent_o, comps, 0, 0, 1}}

def p2.branch.st(ss: Array<U32> & Array<U32>, picked_o: Array<U32>, picked_c: Array<U32>, parent_o: Array<U32>, parent_c: Array<U32>, +comps: U32, +k0: U32, +d0: U32, +pw: U32) -> Job:
  # the edge states cloned: both sides of the branch edge set - the copy
  # picked, the original banned - and the pick's bumps and union run,
  # the union's legality the pick side's own life
  match ss:
    case (st_o, st_c):
      +e : U32 = p2.eid(pw, k0, d0)
      +v : U32 = p2.nof(pw, k0, d0)
      p2.branch.unioned(p2.union(parent_c, comps, k0, v),
        Array.set(U32, st_c, e, 1),
        p2.bump(p2.bump(picked_c, k0), v),
        Array.set(U32, st_o, e, 2),
        picked_o, parent_o, comps)

def p2.branch.parent(pp: Array<U32> & Array<U32>, st: Array<U32>, picked_o: Array<U32>, picked_c: Array<U32>, +comps: U32, +k0: U32, +d0: U32, +pw: U32) -> Job:
  # the forest cloned: the copy takes the pick's union, the edge states
  # cloned next
  match pp:
    case (parent_o, parent_c):
      p2.branch.st(Array.clone(U32, st), picked_o, picked_c, parent_o, parent_c, comps, k0, d0, pw)

def p2.branch.picked(pp: Array<U32> & Array<U32>, st: Array<U32>, parent: Array<U32>, +comps: U32, +k0: U32, +d0: U32, +pw: U32) -> Job:
  # the picked counts cloned: the copy takes the pick's two bumps - both
  # ends of the edge counted - the forest cloned next
  match pp:
    case (picked_o, picked_c):
      p2.branch.parent(Array.clone(U32, parent), st, picked_o, picked_c, comps, k0, d0, pw)

def p2.branch(st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +comps: U32, +k0: U32, +d0: U32, +pw: U32) -> Job:
  # the stalling branch edge: the three state arrays cloned once each -
  # each clone's pair crossed in its own def - the copies taking the
  # pick, the originals the ban
  p2.branch.picked(Array.clone(U32, picked), st, parent, comps, k0, d0, pw)

def p2.solve.passed(got: Array<U32> & Array<U32> & Array<U32> & U32 & (List<&2, Fr>) & U32 & U32 & U32) -> Job:
  # the pass's answer repacked: the rebuilt free list dropped (the
  # driver's own +free is the same list), the folded verdict bits the
  # new job's mode
  match got:
    case (st, picked, parent, comps, free, acc, k0, d0):
      Run{st, picked, parent, comps, k0, d0, p2.verdict(acc)}

def p2.solve(fuel: Nat, job: Job, next: Next, +free: List<&2, Fr>, +pw: U32, +pc: U32, +s: String) -> Maybe<&2, Score>:
  # the search driver, one job a step: a changed state runs another
  # pass, a dead job or a failed answer pops the Next stack - the ban
  # sides pending there while the pick sides run - a stall branches
  # (the pick searched first, its ban pushed under it), a done job
  # completes into a Fin for inspection. The fuel a ceiling over the
  # whole chain; the pass walk's fuel a ceiling over the free list
  match fuel job next:
    case 0n, _, _:
      None{}                # dead: the fuel only bounds a search that solves
    case 1n+f, Fin{ans}, nx:
      match ans:
        case Some{sc}:
          Some{sc}
        case None{}:
          match nx:
            case Stop{}:
              None{}
            case More{j, rest}:
              p2.solve(f, j, rest, free, pw, pc, s)
    case 1n+f, Run{st, picked, parent, comps, k0, d0, mode}, nx:
      match mode:
        case 0:
          match nx:
            case Stop{}:
              None{}
            case More{j, rest}:
              p2.solve(f, j, rest, free, pw, pc, s)
        case 1:
          p2.solve(f, p2.solve.passed(p2.fold.go(32768n, free, (st, picked, parent, comps, 0, 0, 0), pw)), nx, free, pw, pc, s)
        case 2:
          p2.solve(f, p2.branch(st, picked, parent, comps, k0, d0, pw), nx, free, pw, pc, s)
        case _:
          p2.solve(f, p2.done.check(free, st, pw, pc, s, U32.is_eq(comps, 1)), nx, free, pw, pc, s)
    case 1n+f, Both{pick, ban}, nx:
      p2.solve(f, pick, More{ban, nx}, free, pw, pc, s)

def p2.answer(got: Maybe<&2, Score>) -> Score:
  # the search's answer: the repair's print time. None never lives on
  # a solvable board - the statement's boards all repair
  match got:
    case Some{sc}:
      sc
    case None{}:
      Score{0, 0}

def p2.setup.fx(got: Array<U32> & U32, +depth: Nat, +pw: U32, +pc: U32, +s: String, +free: List<&2, Fr>) -> Score:
  # the forest and the component count answered: the search begun - the
  # edge states one depth deeper than the board (two per cell), the
  # counts at the board's own depth, the first job a pass to run,
  # nothing pending under it
  match got:
    case (parent, +comps):
      p2.answer(p2.solve(16384n, Run{p2.blank((1n + depth : Nat)), p2.blank(depth), parent, comps, 0, 0, 1}, Stop{}, free, pw, pc, s))

def p2.setup.free(got: Array<U32> & Array<U32> & U32 & (List<&2, Fr>), +depth: Nat, +pw: U32, +pc: U32, +s: String) -> Score:
  # the free records beside the forest: the fixed traces unioned next -
  # every definite edge merged, the records riding out
  match got:
    case (a, parent, comps, free):
      p2.setup.fx(p2.fx.go(U32.to_nat(pc), (pc - 1 : U32), (a, parent, comps), pw), depth, pw, pc, s, free)

def p2.setup.obs(got: Array<U32> & U32, +depth: Nat, +pw: U32, +pc: U32, +s: String) -> Score:
  # the board beside the component count: the records fold next, the
  # forest riding the state
  match got:
    case (a, +comps):
      p2.setup.free(p2.recs.go(U32.to_nat(pc), (pc - 1 : U32), (a, p2.blank(depth), comps, Nil{}), pw), depth, pw, pc, s)

def p2.setup(+depth: Nat, +pw: U32, +pc: U32, +s: String, a: Array<U32>) -> Score:
  # the setup: the cells counted (the non-obstructions one component
  # each), the free records built with their forced unions inline, the
  # fixed traces unioned along their own mask bits - every definite
  # edge merged - then the search on the fresh state arrays
  p2.setup.obs(p2.obs(a, pc), depth, pw, pc, s)

def part2(+s: String) -> Score:
  # the statement's second half: the repair search - the board deduced
  # to its fixpoint, the free cells' records built, the definite edges
  # merged into the forest, the search run over the edge states
  +w : U32 = width.of(s, 0)
  +cs : U32 = cells.of(s, 0)
  +pw : U32 = (w + 2 : U32)
  +pc : U32 = U32.mul(pw, (U32.div(cs, w) + 2 : U32))
  p2.setup(map.depth(pc), pw, pc, s, deduce.board(s))

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d09/sample6x6a.txt"), 100000)
    p1 : Score = part1(text)
    p2 : Score = part2(text)
    IO.print("part 1: " ++ score.show(p1) ++ "\npart 2: " ++ score.show(p2))
