import Base

import ../helpers.bend as H

# https://adventofcode.com/2026/day/4
#
# Perilous Pier
#
# part 1: every line is a barcode over six colors (r o y g b v), a '?'
# wherever a color is illegible. The printer takes one instruction list
# and repeats it to the barcode's length, cutting off mid-repeat, so a
# list of length k reproduces the line iff every residue class mod k
# holds at most one distinct known color: wildcards never absorb a
# conflict, they just don't start one. The line's cost is the smallest
# such k - k = n always works, every cell its class's lone head - and
# the answer is the sum of every line's cost.
#
# one pass per candidate k settles a line in place: walking i = k..n-1,
# a wildcard cell takes its predecessor's state forward and a known
# cell settles a wildcard predecessor, so a mismatch with the cell k
# back is exactly a class holding two different known colors, wildcards
# between them or not. Every candidate gets a fresh refill of the
# barcode (the pass dirties the cells), the first passer is kept, and
# every barcode carries its own scratch array - independent, so the
# fold may walk them in any order the runtime likes.
#
# part 2: the document is one barcode - the newlines were never really
# there - and the same class rule runs over all of it at once. The
# mutating pass cannot come: refilling per candidate would be O(N^2).
# Instead each residue class carries its own
# (verdict, settled color) state - the settled color playing the
# in-place propagation's role without the mutation - a class failing
# the candidate on its first clash, the later classes never running,
# and every candidate still tried: no early stop, which the
# measurements in d04/README.md show the input cannot feel.
#
# the forked twin (part2.parallel): the candidate ranges are disjoint
# and the class walks never write, so the same scan forks over a
# balanced tree of ranges - each leaf filling its own copy of the
# barcode, an affine array cannot branch but the document string can -
# joining ordered ranges by keeping the left's passer. d04/bench.bend
# races the two walkers and turns the fork-depth knob.
#
# the floored twin (part2.floored): cost(line) <= cost(document) - a
# period that reproduces the document reproduces every line - so the
# greatest per-line cost floors the candidate scan and the twin starts
# there. Measured (d04/README.md), the input cannot feel it; the twin
# stays as the witness its laws pin.
#
#   bend d04/run.bend
#   bend d04/run.bend d04/input.txt
#
#   bend d04/run.bend -o d04/run
#   d04/run
#   d04/run d04/input.txt

# ---- the barcodes: one list of lines --------------------------------------

def real.if(empty: Bool) -> Bool:
  # the not of empty, written out: match is the only branch (d01's
  # real.if)
  match empty:
    case True{}:
      False{}
    case False{}:
      True{}

def line.is_real(s: String) -> Bool:
  # a real barcode has at least one character, '?' included
  real.if(String.is_empty(String.trim(s)))

def barcodes.of(s: String) -> List<&2, String>:
  # the statement's list of barcodes, one per line; the trailing
  # newline's empty line is not a barcode (d01's phantom lesson)
  List.filter(~String, ~line.is_real, String.lines(s))

# ---- the scratch array: one per barcode ------------------------------------
#
# Each barcode gets its own array of U32 cells - 0 for an illegible
# color, its code for a known one - sized to the power of two that
# holds it whole.

def line.len(s: String, acc: U32) -> U32:
  # the cons-cell count
  match s:
    case SNil{}:
      acc
    case SCon{h, t}:
      line.len(t, (acc + 1 : U32))

def depth.step(p: Nat, small: Bool, +cap: U32, +max: U32, +depth: Nat) -> Nat:
  # doubling cap until it holds the barcode, counting the doublings as
  # the array's depth; the Bool is a scrutinee parameter so the branch
  # is a match, never a pick around the recursive call
  # (bend guide pitfalls, runtime rule 1). 32 doublings bound every U32 length
  match p small:
    case 0n, _:
      depth
    case 1n+q, True{}:
      +c2 : U32 = (cap + cap : U32)
      depth.step(q, U32.is_lt(c2, max), c2, max, (1n + depth : Nat))
    case 1n+q, False{}:
      depth

def array.depth(+max: U32) -> Nat:
  # the depth of the power-of-two array that holds the barcode whole
  depth.step(32n, U32.is_lt(1, max), 1, max, 0n)

def line.fill(s: String, a: Array<U32>, +i: U32) -> Array<U32>:
  # the barcode's colors into the array: 0 for a '?', the code for a
  # known color. The pass settles wildcards in place, so every
  # candidate refills first - a fresh copy of the barcode
  match s:
    case SNil{}:
      a
    case SCon{h, t}:
      match h:
        case '?':
          line.fill(t, Array.set(U32, a, i, 0), (i + 1 : U32))
        case _:
          line.fill(t, Array.set(U32, a, i, Char.to_u32(h)), (i + 1 : U32))

# ---- one pass: the classes of one period, settled in place -------------------
#
# For candidate k, walking i = k..n-1: the cell k back is the state of
# i's residue class, carried along the class by the settling. The
# positions before k are the classes' lone heads and impose nothing;
# fuel counts k..n-1 exactly.

def pass.second(av: Array<U32> & U32, +ci: U32, +k: U32, +i: U32, ok: Bool) -> Array<U32> & Bool:
  # the predecessor k back beside the current cell: picks and Base
  # bools only, never a call inside a pick branch (bend guide pitfalls,
  # runtime rule 1)
  match av:
    case (a, +cp):
      # a wildcard current is unconstrained and inherits; a known
      # current settles a wildcard predecessor; two knowns must agree
      +wci : Bool = U32.is_eq(ci, 0)
      +wcp : Bool = U32.is_eq(cp, 0)
      +same : Bool = U32.is_eq(ci, cp)
      kept : Array<U32> = Array.set(U32, Array.set(U32, a, i,
        Bool.pick(U32, wci, cp, ci)), (i - k : U32),
        Bool.pick(U32, Bool.and(Bool.not(wci), wcp), ci, cp))
      (kept, Bool.and(ok, Bool.or(wci, Bool.or(wcp, same))))

def pass.first(av: Array<U32> & U32, +k: U32, +i: U32, ok: Bool) -> Array<U32> & Bool:
  # the fetched cell beside the running verdict: its predecessor k
  # back joins it
  match av:
    case (a, ci):
      pass.second(Array.get(U32, a, (i - k : U32)), ci, k, i, ok)

def pass.walk(fuel: Nat, av: Array<U32> & Bool, +k: U32, +i: U32) -> Array<U32> & Bool:
  # one pass over the barcode: the positions i = k..n-1, fuel counting
  # them exactly; av is (array, verdict)
  match fuel av:
    case 0n, done:
      done
    case 1n+p, (a, ok):
      pass.walk(p, pass.first(Array.get(U32, a, i), k, i, ok), k, (i + 1 : U32))

# ---- one barcode: the first passing period wins ------------------------------

def period.keep(av: Array<U32> & Bool, +k: U32, +best: U32) -> Array<U32> & U32:
  # the pass's verdict beside the best-so-far: the first passing k
  # beats the none-yet (0), later ones never displace it
  match av:
    case (a, ok):
      (a, Bool.pick(U32, Bool.and(ok, U32.is_eq(best, 0)), k, best))

def period.try(a: Array<U32>, n: U32, +k: U32, best: U32) -> Array<U32> & U32:
  # the freshly refilled array: one pass for k, the verdict meeting
  # the best-so-far
  period.keep(pass.walk(U32.to_nat((n - k : U32)), (a, True{}), k, k), k, best)

def period.walk(fuel: Nat, +h: String, av: Array<U32> & U32, +n: U32, +k: U32) -> Array<U32> & U32:
  # every candidate k = 1..n (fuel counting them): a fresh refill, one
  # pass, the first passer kept. k = n always passes, so the best is
  # never the none-yet 0; av is (array, best-so-far)
  match fuel av:
    case 0n, done:
      done
    case 1n+p, (a, best):
      period.walk(p, h, period.try(line.fill(h, a, 0), n, k, best), n, (k + 1 : U32))

def best.of(av: Array<U32> & U32) -> U32:
  # the winning k side of the walk's answer
  match av:
    case (_, best):
      best

def line.cost(+h: String) -> U32:
  # one barcode's shortest instruction list: its own scratch array,
  # every candidate refilled and passed
  +len : U32 = line.len(h, 0)
  depth : Nat = array.depth(len)
  best.of(period.walk(U32.to_nat(len), h, ([0 : U32^depth], 0), len, 1))

# ---- the answer ---------------------------------------------------------------

def cost.step(acc: U32, h: String) -> U32:
  # the foldl step: state first, element second (B -> A -> B)
  (acc + line.cost(h) : U32)

def part1(s: String) -> U32:
  # every barcode's shortest instruction list, summed
  List.foldl(~&2, ~String, ~U32, ~cost.step, barcodes.of(s), 0)

# ---- part 2: the document is one barcode ------------------------------------
#
# The newlines were never really there: one giant barcode, the same
# class rule over all of it. The mutating pass of part 1 cannot come -
# its refill per candidate makes the scan O(N^2) - so the candidate
# check becomes a read-only class walk: each residue class r of period
# k carries its own (verdict, settled color) state, the settled color
# playing the in-place propagation's role without the mutation. A class
# fails the candidate on its first clash and the later classes never
# run; every candidate still runs (no early stop), which the
# measurements in d04/README.md show the input cannot feel.

def cells.of(s: String, acc: U32) -> U32:
  # every char that is not a newline is a cell of the one barcode
  # (d03's cells.of)
  match s:
    case SNil{}:
      acc
    case SCon{h, t}:
      match h:
        case '\n':
          cells.of(t, acc)
        case _:
          cells.of(t, (acc + 1 : U32))

def doc.fill(s: String, a: Array<U32>, +i: U32) -> Array<U32>:
  # the document into the array, newlines dropped: 0 for a '?', the
  # code for a known color - d03's map.fill with part 1's encoding
  match s:
    case SNil{}:
      a
    case SCon{h, t}:
      match h:
        case '\n':
          doc.fill(t, a, i)
        case '?':
          doc.fill(t, Array.set(U32, a, i, 0), (i + 1 : U32))
        case _:
          doc.fill(t, Array.set(U32, a, i, Char.to_u32(h)), (i + 1 : U32))

def class.fuel(n: U32, r: U32, +k: U32) -> Nat:
  # the positions of the class r, r+k, r+2k...: ceil((n - r) / k), the
  # class's exact step count (r < k <= n, so n - r never wraps)
  U32.to_nat(U32.div(((n - r : U32) + (k - 1 : U32) : U32), k))

def class.step(av: Array<U32> & U32, st: Bool & U32) -> Array<U32> & Bool & U32:
  # the fetched cell beside the class's state (verdict, settled color):
  # a wildcard constrains nothing, a known color settles the class or
  # must repeat the settled one - picks and Base bools only, never a
  # call inside a pick branch (bend guide pitfalls, runtime rule 1)
  match av st:
    case (a, +ci), (ok, +last):
      +wci : Bool = U32.is_eq(ci, 0)
      +same : Bool = U32.is_eq(ci, last)
      (a, (Bool.and(ok, Bool.or(wci, Bool.or(U32.is_eq(last, 0), same))),
        Bool.pick(U32, wci, last, ci)))

def class.walk(fuel: Nat, av: Array<U32> & Bool & U32, +k: U32, +i: U32) -> Array<U32> & Bool & U32:
  # one residue class of period k: the positions i, i+k, i+2k..., fuel
  # counting them exactly; av is (array, (verdict, settled color))
  match fuel av:
    case 0n, done:
      done
    case 1n+p, (a, st):
      class.walk(p, class.step(Array.get(U32, a, i), st), k, (i + k : U32))

def slots.step(av: Array<U32> & Bool & U32, ok: Bool) -> Array<U32> & Bool:
  # the finished class beside the running verdict: both must hold
  match av:
    case (a, (okc, _)):
      (a, Bool.and(ok, okc))

def slots.walk(fuel: Nat, av: Array<U32> & Bool, +k: U32, +r: U32, +n: U32) -> Array<U32> & Bool:
  # the k classes of candidate k, r from 0 up: the first failing class
  # fails the candidate then and there - the verdict dies in the pair
  # and the later classes never run
  match fuel av:
    case 0n, done:
      done
    case 1n+p, (a, True{}):
      # reached only while the verdict still lives, so the running
      # verdict joins as True
      slots.walk(p, slots.step(class.walk(class.fuel(n, r, k), (a, (True{}, 0)), k, r), True{}),
        k, (r + 1 : U32), n)
    case 1n+p, (a, False{}):
      (a, False{})

def period2.walk(fuel: Nat, av: Array<U32> & U32, +n: U32, +k: U32) -> Array<U32> & U32:
  # candidates k, k+1, ...: fuel counting them; av is (array,
  # best-so-far, 0 = none yet). The first passer is kept, later ones
  # never displace it (period.keep); every candidate runs, each dying
  # in its first failing class
  match fuel av:
    case 0n, done:
      done
    case 1n+p, (a, best):
      period2.walk(p, period.keep(slots.walk(U32.to_nat(k), (a, True{}), k, 0, n), k, best),
        n, (k + 1 : U32))

def part2(+s: String) -> U32:
  # the whole document one barcode: the newlines gone, the shortest
  # instruction list over all of it at once
  +n : U32 = cells.of(s, 0)
  depth : Nat = array.depth(n)
  best.of(period2.walk(U32.to_nat(n), (doc.fill(s, [0 : U32^depth], 0), 0), n, 1))

# ---- part 2's floored twin: the same scan, started at the floor ---------------
#
# cost(line) <= cost(document) for every line: a period that
# reproduces the document reproduces every line - a line is a
# contiguous chunk of it, its residue classes mod k sitting inside
# the document's - so the greatest per-line cost is a floor no
# candidate below can pass, and part 1's fold pays for it anyway
# (lines.max: part 1's own walk, maxed instead of summed). Measured
# (d04/README.md), the input cannot feel the floor - the candidates
# it skips die in their first class or two, the same cheap deaths the
# missing early stop was priced against - so the shipped part 2 keeps
# scanning from k = 1; the twin stays as the witness the laws pin.

def max.step(mx: U32, h: String) -> U32:
  # the foldl step: one line's cost against the max so far - plain
  # arguments only, a ~f callback cannot carry + (bend guide pitfalls, refusal 15)
  U32.max(mx, line.cost(h))

def lines.max(s: String) -> U32:
  # the greatest per-line cost: part 1's own walk, maxed instead of
  # summed - the floor part 2's scan may start from
  List.foldl(~&2, ~String, ~U32, ~max.step, barcodes.of(s), 0)

def floor.scan(s: String, +n: U32, +lo: U32) -> U32:
  # the shipped scan's candidates, from the floor up (n >= 1): the
  # floor is at least 1 and at most n, a line's cost never exceeding
  # its own length
  +start : U32 = Bool.pick(U32, U32.is_lt(1, lo), lo, 1)
  depth : Nat = array.depth(n)
  best.of(period2.walk(U32.to_nat(((n - start : U32) + 1 : U32)),
    (doc.fill(s, [0 : U32^depth], 0), 0), n, start))

def floor.pick(+s: String, lo: U32, empty: Bool) -> U32:
  # the empty document costs nothing without a scan; any other scans
  # from the floor up
  match empty:
    case True{}:
      0
    case False{}:
      floor.scan(s, cells.of(s, 0), lo)

def part2.floored(+s: String) -> U32:
  # the shipped scan, floored at the greatest per-line cost - the
  # twin the laws pin, not the walker the day ships
  floor.pick(s, lines.max(s), U32.is_eq(cells.of(s, 0), 0))

# ---- part 2's forked twin: the same scan, run wide ----------------------------
#
# The candidate ranges are disjoint and the class walks never write,
# so the scan forks: a balanced tree over k, each leaf filling its own
# copy of the barcode and walking its own range. The left range's
# passer is always the smaller, so joining two ranges is keeping the
# left's answer unless it has none.

def range.join(+left: U32, right: U32) -> U32:
  # two ordered ranges' answers: the left's passer, unless it has none
  Bool.pick(U32, U32.is_eq(left, 0), right, left)

def window.best(s: String, +n: U32, +lo: U32, hi: U32) -> U32:
  # one fork's range lo..hi: its own copy of the barcode, the first
  # passing candidate among them, 0 if none. An over-forked empty range
  # (lo > hi) wraps its fuel to zero and answers none
  sized : Nat = array.depth(n)
  best.of(period2.walk(U32.to_nat(((hi - lo : U32) + 1 : U32)),
    (doc.fill(s, [0 : U32^sized], 0), 0), n, lo))

def range.tree(+fuel: Nat, +s: String, +lo: U32, +hi: U32, +n: U32) -> U32:
  # the candidate range lo..hi, fuel counting the fork depth still to
  # go: 0 is one sequential window, every step two sibling subtrees the
  # runtime may run at once
  match fuel:
    case 0n:
      window.best(s, n, lo, hi)
    case 1n+p:
      +m : U32 = U32.div(((lo + hi : U32) + 1 : U32), 2)
      range.join(range.tree(p, s, lo, m, n), range.tree(p, s, (m + 1 : U32), hi, n))

def part2.parallel.depth(+s: String, depth: Nat) -> U32:
  # the forked walk: 2^depth windows over the same candidates
  +n : U32 = cells.of(s, 0)
  range.tree(depth, s, 1, n, n)

def part2.parallel(+s: String) -> U32:
  # the bench default: 16 windows - one fill each, wide enough to feel
  # the cores without paying the fill 256 times
  part2.parallel.depth(s, 4n)

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d04/sample.txt"), 100000)
    p1 : U32 = part1(text)
    p2 : U32 = part2(text)
    H.report(p1, p2)
