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
  # (guide/lessons.md, rule 7). 32 doublings bound every U32 length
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
  # bools only, never a call inside a pick branch (guide/lessons.md,
  # rule 7)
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

def part2(s: String) -> U32:
  # part 2 unlocks after part 1 is submitted; until then, the sample
  # run's second line is this placeholder
  42

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d04/sample.txt"), 100000)
    p1 : U32 = part1(text)
    p2 : U32 = part2(text)
    H.report(p1, p2)
