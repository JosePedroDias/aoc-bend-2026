import Base

import ../helpers.bend as H

# https://adventofcode.com/2026/day/1
# 
# Dusty Shed: container IDs, one per line.
# 
# Part 1: the product of the three most common IDs.
# Part 2: the product of the three least frequent IDs that appear.
#
# A pipeline:
#   the lines -- keep the real ones -> ids
#   the ids   -- one counter per id -> histogram
#   the histogram --(id, count) for the nonzero -> tallies
#   the tallies --sorted by count -> first three / last three
#   each three, multiplied
#
#   bend d01/run.bend                       # the sample
#   bend d01/run.bend d01/input.txt    # the real list
#
#   bend d01/run.bend -o d01/run
#   d01/run
#   d01/run d01/input.txt

# ---- the lines to ids -----------------------------------------------------

def real.if(empty: Bool) -> Bool:
  # the not of empty, written out: match is the only branch
  match empty:
    case True{}:
      False{}
    case False{}:
      True{}

def line.is_real(s: String) -> Bool:
  # a real line has something besides whitespace
  real.if(String.is_empty(String.trim(s)))

def read_num.of(got: Maybe<&2, U32>) -> U32:
  match got:
    case Some{v}:
      v
    case None{}:
      0

def read_id(s: String) -> U32:
  # every kept line is a number, so the 0 fallback never fires
  read_num.of(U32.read(s))

def rev_ids(xs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}:
      acc
    case Con{h, t}:
      rev_ids(t, Con{h, acc})

def ids.of(lines: List<&2, String>, acc: List<&2, U32>) -> List<&2, U32>:
  # each kept line as a number, collected back to front, turned around
  # at the end
  match lines:
    case Nil{}:
      rev_ids(acc, Nil{})
    case Con{line, rest}:
      ids.of(rest, Con{read_id(line), acc})

def to_list_of_integers(s: String) -> List<&2, U32>:
  # the trailing newline's empty line is not an id; drop it here, or it
  # would count as a phantom id 0
  ids.of(List.filter(~String, ~line.is_real, String.lines(s)), Nil{})

# ---- the histogram: one counter per id --------------------------------------

def histogram() -> Array<U32>:
  # 1024 counters, one per id; this puzzle's ids stay below that
  [0 : U32^10n]

def histogram.got(av: Array<U32> & U32, +id: U32) -> Array<U32>:
  # Array.get's answer beside the bumped counter
  match av:
    case (a2, v):
      Array.set(U32, a2, id, (v + 1 : U32))

def histogram.add(a: Array<U32>, +id: U32) -> Array<U32>:
  histogram.got(Array.get(U32, a, id), id)

def histogram.of(ids: List<&2, U32>, a: Array<U32>) -> Array<U32>:
  match ids:
    case Nil{}:
      a
    case Con{h, t}:
      histogram.of(t, histogram.add(a, h))

# ---- the tallies: (id, count) for every id that appears ---------------------

type Tally is Data:
  Tally{id: U32, n: U32}

def rev_tallies(xs: List<&2, Tally>, acc: List<&2, Tally>) -> List<&2, Tally>:
  match xs:
    case Nil{}:
      acc
    case Con{h, t}:
      rev_tallies(t, Con{h, acc})

def tallies.of(fuel: Nat, av: Array<U32> & U32, +id: U32, +acc: List<&2, Tally>) -> List<&2, Tally>:
  # one counter per step, ids ascending; every id that appears becomes
  # a Tally, collected back to front and turned around at the end
  # (av is Array.get's (array, count) answer for the current id)
  match fuel av:
    case 0n, _:
      rev_tallies(acc, Nil{})
    case 1n+q, (a2, +v):
      tallies.of(q, Array.get(U32, a2, (id + 1 : U32)), (id + 1 : U32),
        Bool.pick(List<&2, Tally>, U32.is_eq(v, 0), acc, Con{Tally{id, v}, acc}))

# ---- sorted by count ----------------------------------------------------------

def tally.n(a: Tally) -> U32:
  # the count side of a tally
  match a:
    case Tally{id, n}:
      n

def tally.le(a: Tally, b: Tally) -> Bool:
  # a's count is at most b's count: the sort order
  U32.is_le(tally.n(a), tally.n(b))

def by_count(ts: List<&2, Tally>) -> List<&2, Tally>:
  List.sort(~Tally, ~tally.le, ts)

def first_three(ts: List<&2, Tally>) -> List<&2, Tally>:
  List.take(&2, Tally, ts, 3n)

def last_three(ts: List<&2, Tally>) -> List<&2, Tally>:
  # the back of the list, read front first
  first_three(List.reverse(&2, Tally, ts))

# ---- the answers ----------------------------------------------------------------

def input_path.of(got: Maybe<&1, String>) -> String:
  match got:
    case Some{p}:
      p
    case None{}:
      "d01/sample.txt"

def input_path(args: List<String>) -> String:
  # the sample by default, or the file a run argument names
  input_path.of(List.get(&1, String, args, 1n))

def report(got: List<&2, Tally> & List<&2, Tally>) -> IO(Unit):
  # part 1: the last three of the ascending sort, multiplied.
  # part 2: the first three, multiplied.
  match got:
    case (top, bottom):
      match top:
        case Con{Tally{+i1, +n1}, Con{Tally{+i2, +n2}, Con{Tally{+i3, +n3}, _}}}:
          match bottom:
            case Con{Tally{+j1, +m1}, Con{Tally{+j2, +m2}, Con{Tally{+j3, +m3}, _}}}:
              do IO<Unit>:
                IO.print("part 1, most common: " ++ U32.show(i1) ++ " (x" ++ U32.show(n1)
                  ++ "), " ++ U32.show(i2) ++ " (x" ++ U32.show(n2)
                  ++ "), " ++ U32.show(i3) ++ " (x" ++ U32.show(n3) ++ ")")
                IO.print("part 1 answer: " ++ U32.show(((i1 * i2 : U32) * i3 : U32)))
                IO.print("part 2, least common: " ++ U32.show(j1) ++ " (x" ++ U32.show(m1)
                  ++ "), " ++ U32.show(j2) ++ " (x" ++ U32.show(m2)
                  ++ "), " ++ U32.show(j3) ++ " (x" ++ U32.show(m3) ++ ")")
                IO.print("part 2 answer: " ++ U32.show(((j1 * j2 : U32) * j3 : U32)))
            case _:
              IO.pure(Unit, Unit{})
        case _:
          IO.pure(Unit, Unit{})

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    text : String <- H.read_file(input_path(args), 100000)
    ids : List<&2, U32> = to_list_of_integers(text)
    +sorted : List<&2, Tally> = by_count(tallies.of(1024n,
      Array.get(U32, histogram.of(ids, histogram()), 0), 0, Nil{}))
    report((last_three(sorted), first_three(sorted)))
