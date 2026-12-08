import Base

import ../helpers.bend as H

# https://adventofcode.com/2026/day/8
#
# Word Pass
#
# part 1: the pass password word is generated anticryptographically
# from a seed and two parameters. The seed is extended step by step:
# step N takes the N letters that start at the Nth letter of the
# string (positions N..2N-1, the string 1-indexed), copies them in
# reverse order to the end. Step 1 doubles the first letter, step 2
# appends the reverse of letters 2 and 3, and so on - every step adds
# N letters, so the length grows by 1, 2, 3, ... and reaches any
# password boundary in about sqrt of it steps. Once the string is long
# enough to contain the password - position start+len-1 exists - the
# password is the len letters from the start-th.
#
# The whole string stays small - the growth is quadratic, so the
# string a password asks for is about as long as the password is deep
# - and the walk keeps the letters-still-missing count beside the
# string so no length is ever re-walked: one Nat.sub per step
# (saturating, so the last step's overshoot lands on exactly zero).
#
#   bend d08/run.bend
#   bend d08/run.bend d08/input.txt
#
#   bend d08/PROOF.bend

# ---- the parameters -------------------------------------------------------------------

type Par is Data:
  # the puzzle input: the seed the growth starts from, and where the
  # password lives once the string is long enough - the position and
  # the length, both 1-indexed counts of letters
  Par{seed: String, start: Nat, len: Nat}

# ---- the parse -----------------------------------------------------------------------
#
# "Seed: abcde" is the seed line, "Password start: 60" and "Password
# length: 8" the parameter lines: each line split on its spaces, then
# read by its shape - two words a seed line, three a parameter line,
# the label's second word telling which parameter. A bag, so the line
# order never matters. Base's String.split recurses once per character
# of its text, and a parameter file is three short lines, so the split
# is safe here (guide/lessons.md rule 16); the lines themselves come
# out of the tail-recursive char walk anyway - the statement's own
# shape (d06's lines.of).

def num.got(got: Maybe<&2, Nat>) -> Nat:
  # Nat.read's answer unwrapped (dos 2; d07's num.got)
  match got:
    case Some{v}:
      v
    case None{}:
      0n                # dead: the statement's numbers are well-formed digits

def num.of(w: String) -> Nat:
  num.got(Nat.read(w))

def lines.step(chars: List<&2, Char>, acc: List<&2, String>) -> List<&2, String>:
  # the line done: its chars turned around into a string, consed onto
  # the bag; an empty line never joins
  match chars:
    case Nil{}:
      acc
    case _:
      Con{String.from_list(List.reverse(&2, Char, chars)), acc}

def lines.go(s: String, cur: List<&2, Char>, acc: List<&2, String>) -> List<&2, String>:
  # the text walked char by char, tail-recursively
  match s:
    case SNil{}:
      lines.step(cur, acc)      # the last line, if any
    case SCon{'\n', t}:
      lines.go(t, Nil{}, lines.step(cur, acc))
    case SCon{h, t}:
      lines.go(t, Con{h, cur}, acc)

def lines.of(s: String) -> List<&2, String>:
  # the parameter file's lines, back to front - a bag, so order never matters
  lines.go(s, Nil{}, Nil{})

def par.with.seed(p: Par, seed: String) -> Par:
  # the seed line's word kept as the seed
  match p:
    case Par{_, start, len}:
      Par{seed, start, len}

def par.with.start(p: Par, v: Nat) -> Par:
  # the start label's number kept as the password's position
  match p:
    case Par{seed, _, len}:
      Par{seed, v, len}

def par.with.len(p: Par, v: Nat) -> Par:
  # the length label's number kept as the password's length
  match p:
    case Par{seed, start, _}:
      Par{seed, start, v}

def par.num(p: Par, is_start: Bool, w: String) -> Par:
  # the parameter line's label read: its word is the start or the length
  match is_start:
    case True{}:
      par.with.start(p, num.of(w))
    case False{}:
      par.with.len(p, num.of(w))

def line.ws(ws: List<&2, String>, p: Par) -> Par:
  # the line's words, read by the shape the statement pins: two words
  # a seed line, three a parameter line - the second word telling
  # which parameter the third word is
  match ws:
    case Con{_, Con{seed, Nil{}}}:
      par.with.seed(p, seed)
    case Con{_, Con{label, Con{w, Nil{}}}}:
      par.num(p, String.eq(label, "start:"), w)
    case _:
      p                 # dead: every line has one of the two shapes

def par.line(p: Par, line: String) -> Par:
  # one line offered to the parameters
  line.ws(String.split(line, ' '), p)

def par.lines(ls: List<&2, String>, p: Par) -> Par:
  # every line offered to the parameters - a bag, so order never matters
  match ls:
    case Nil{}:
      p
    case Con{h, t}:
      par.lines(t, par.line(p, h))

def par.of(s: String) -> Par:
  # the parameter file read whole: the seed, the password's position
  # and its length
  par.lines(lines.of(s), Par{"", 0n, 0n})

# ---- the growth -----------------------------------------------------------------------
#
# Step N takes the N letters from the Nth (positions N..2N-1,
# 1-indexed) and copies them reversed to the end - String.drop walks
# to the window, String.take cuts it, String.reverse turns it around,
# ++ glues it on. The window always fits: the string before step N
# holds 2N-1 letters for every N once the seed holds two (the
# statement's seeds are five and eight), so the take never runs short.
#
# The loop carries the letters-still-missing count, not the length:
# Nat.sub saturates, so the count reaches exactly zero the step the
# boundary is crossed, overshoot and all - 0n IS the stop verdict, no
# length re-walked, no comparison run. The fuel is the ceiling only:
# every step adds at least one letter, so `need` fuel outlasts every
# honest growth, and the exit is the count's own shape.

def step.of(+s: String, +n: Nat) -> String:
  # step n applied to the string: the n letters from the nth, reversed,
  # copied to the end - the string feeds both the window and the glue,
  # the step number both the window's start and its width, so +
  s ++ String.reverse(String.take(String.drop(s, (n - 1n : Nat)), n))

def grow(fuel: Nat, +missing: Nat, s: String, +n: Nat) -> String:
  # the string grown step by step until it holds the password:
  # `missing` counts the letters the string still misses - 0n the
  # stop, 1n+m one more step, each step spending its own n of them.
  # The fuel is the ceiling (dead at 0n: every step adds at least one
  # letter, so `need` fuel outlasts the growth) - missing feeds the
  # spend and rides the call, and n feeds the spend, the step and the
  # next step's number, so +
  match fuel missing:
    case 0n, _:
      s                 # dead: the fuel outlasts the steps
    case 1n+p, 0n:
      s                 # long enough: the password is inside
    case 1n+p, 1n+_:
      grow(p, Nat.sub(missing, n), step.of(s, n), (n + 1n : Nat))

def grow.of(+seed: String, +need: Nat) -> String:
  # the seed grown until position `need` exists: the count starts at
  # the letters the seed itself misses, the fuel at the boundary (a
  # ceiling only), the first step is step 1 - the seed feeds both the
  # count and the growth, need both the count and the fuel, so +
  grow(need, Nat.sub(need, String.length(seed)), seed, 1n)

# ---- part 1 --------------------------------------------------------------------------------

def pass.of(s: String, start: Nat, len: Nat) -> String:
  # the password itself: the len letters from the start-th, the string
  # 1-indexed - drop the start-1 before them, take the len of them
  String.take(String.drop(s, (start - 1n : Nat)), len)

def p1.of(p: Par) -> String:
  # the parameters peeled: the seed grown until it holds the password
  # (position start+len-1), the password read out - the length feeds
  # both the boundary and the read, so +
  match p:
    case Par{seed, +start, +len}:
      pass.of(grow.of(seed, (start + len - 1n : Nat)), start, len)

def part1(s: String) -> String:
  # the pass password word
  p1.of(par.of(s))

def part2(s: String) -> String:
  # TODO: part 2 is not published yet - the stub answers empty until
  # the statement's second half arrives
  ""

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d08/sample.txt"), 100000)
    p1 : String = part1(text)
    IO.print("part 1: " ++ p1)
