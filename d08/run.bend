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
# is safe here (bend guide pitfalls, runtime rule 6); the lines themselves come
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

# ---- part 2: the deep positions -----------------------------------------------------------
#
# The warden's protocol adds 10^14 to the password start. The grown
# string would hold a hundred trillion letters - past storing, and
# the positions past U32's own 4.29e9 - so part 2 never grows the
# string at all: every letter is DERIVED. A position p past the seed
# was written by exactly one step - the unique n with L_{n-1} < p <=
# L_n, where L_n = l0 + n(n+1)/2 is the string's length after n steps
# - written as that step's k-th appended letter, k = p - L_{n-1}.
# The k-th letter appended is the window's k-th from its end, so p
# traces back to the source position
#
#   2n + L_{n-1} - p
#
# and the source is smaller than p (it sits at 2n-k <= 2n-1 while p
# itself sits past L_{n-1} >= n): the window is a mirror, and every
# hop descends. A handful of hops lands inside the seed, whose own
# letter is the answer. The trace and part 1's growth agree letter
# for letter - the zero-shift law runs this machinery on the sample's
# own unshifted password - and the protocol's own example answers
# edebcaac, gated in full.
#
# The arithmetic is an unsigned 64-bit kit over U32 pairs: 10^14 is
# past a U32, and a unary Nat of 10^14 is past memory. The one mul -
# the triangle n(n+1) - is the schoolbook over 16-bit halves, every
# wrap detected and carried, exact; the halving of the even n(n+1) is
# exact. The writing step is found by binary search: the cover is p
# itself once p fits a U32 (L_p >= p always), else the 2^26-step
# cover (its length ~2.25e15, past any start a 48-bit Nat can spell).

type Big is Data:
  # an unsigned 64-bit integer: hi*2^32 + lo, the deep positions
  Big{hi: U32, lo: U32}

def big.of(w: U32) -> Big:
  # a U32 lifted to the deep positions
  Big{0, w}

def big.add.fin(ah: U32, bh: U32, sum: U32, c: U32) -> Big:
  # the low limbs' sum beside its carry: the high limbs summed with
  # the carry carried in
  Big{U32.add(U32.add(ah, bh), c), sum}

def big.add(a: Big, b: Big) -> Big:
  # a + b, mod 2^64 - the low limbs' carry crossing the word boundary
  # (dead: the honest positions never wrap)
  match a b:
    case Big{ah, +al}, Big{bh, bl}:
      +s : U32 = U32.add(al, bl)
      big.add.fin(ah, bh, s, Bool.to_u32(U32.is_lt(s, al)))

def big.sub.fin(ah: U32, bh: U32, diff: U32, br: U32) -> Big:
  # the low limbs' difference beside its borrow: the high limbs
  # lessened by the borrow
  Big{U32.sub(U32.sub(ah, bh), br), diff}

def big.sub(a: Big, b: Big) -> Big:
  # a - b, mod 2^64 - the low limbs' borrow crossing back (dead: the
  # honest subtractions never borrow)
  match a b:
    case Big{ah, +al}, Big{bh, +bl}:
      big.sub.fin(ah, bh, U32.sub(al, bl), Bool.to_u32(U32.is_lt(al, bl)))

def big.is.lt.verdict(c: Cmp, al: U32, bl: U32) -> Bool:
  # the high limbs' verdict: less answers less, equal hands the low
  # limbs the decision
  match c:
    case LT{}:
      True{}
    case GT{}:
      False{}
    case EQ{}:
      U32.is_lt(al, bl)

def big.is.lt(a: Big, b: Big) -> Bool:
  # whether a < b, the high limbs first
  match a b:
    case Big{ah, al}, Big{bh, bl}:
      big.is.lt.verdict(U32.cmp(ah, bh), al, bl)

def big.is.le(a: Big, b: Big) -> Bool:
  # whether a <= b - b < a, negated
  Bool.not(big.is.lt(b, a))

def u32.hi16(fuel: Nat, u: U32) -> U32:
  # the sixteen one-bit shifts: the walk to u's top half
  match fuel:
    case 0n:
      u
    case 1n+f:
      u32.hi16(f, U32.shr(u))

def u32.top(u: U32) -> U32:
  # u's top sixteen bits: u div 2^16
  u32.hi16(16n, u)

def big.mul.go(+uh: U32, +ul: U32, +vh: U32, +vl: U32) -> Big:
  # the schoolbook: the four partials of the 16-bit halves, the
  # middle two summed with their 33rd bit kept (the wrap U32.add
  # leaves), the low limb assembled so it cannot wrap -
  # (s mod 2^16)*2^16 + t0l < 2^32 - the high limb the rest, exactly
  +t0 : U32 = U32.mul(ul, vl)
  +t1 : U32 = U32.mul(uh, vl)
  +t2 : U32 = U32.mul(ul, vh)
  +t3 : U32 = U32.mul(uh, vh)
  +m : U32 = U32.add(t1, t2)
  +b1 : U32 = Bool.to_u32(U32.is_lt(m, t1))
  +s : U32 = U32.add(U32.and(m, 65535), u32.top(t0))
  Big{
    U32.add(U32.add(U32.add(t3, U32.mul(b1, 65536)), u32.top(m)), u32.top(s)),
    U32.add(U32.mul(U32.and(s, 65535), 65536), U32.and(t0, 65535))}

def big.mul(+u: U32, +v: U32) -> Big:
  # the full 64-bit product of two U32s - the product U32.mul wraps,
  # assembled from 16-bit halves instead; both operands feed their
  # two halves, so +
  big.mul.go(u32.top(u), U32.and(u, 65535), u32.top(v), U32.and(v, 65535))

def big.halve(a: Big) -> Big:
  # the exact halving: the low limb's lost bit the high limb's own
  # last bit, brought down as 2^31
  match a:
    case Big{+hi, lo}:
      Big{U32.shr(hi), U32.add(U32.shr(lo), U32.mul(U32.and(hi, 1), 2147483648))}

# ---- part 2: the trace ----------------------------------------------------------------------

def len.at(l0: U32, +n: U32) -> Big:
  # the string's length after n steps of the growth: l0 + n(n+1)/2 -
  # the triangle number, the halving exact (n(n+1) is even); n feeds
  # both the product and its +1, so +
  big.add(big.halve(big.mul(n, U32.add(n, 1))), big.of(l0))

def written.find(fuel: Nat, mode: U32, +lo: U32, +hi: U32, +p: Big, +l0: U32, mid: U32, ok: Bool) -> U32:
  # the binary search for the writing step - the first n whose L_n
  # reaches p - the interval [lo, hi] halving per probe under the
  # cover L_hi >= p; one def, for the probe and its verdicts are a
  # cycle: mode 1 asks the interval open, 2 judges it, 3 judges the
  # probe's own mid. The fuel is the ceiling only (dead at 0n: three
  # fuel per probe, and no cover needs half the fuel)
  match fuel mode:
    case 0n, _:
      hi                  # dead: the fuel outlasts the probes
    case 1n+f, 1:
      written.find(f, 2, lo, hi, p, l0, 0, U32.is_eq(lo, hi))
    case 1n+f, 2:
      match ok:
        case True{}:
          lo             # lo = hi: the writing step
        case False{}:
          +m : U32 = U32.shr(U32.add(lo, hi))
          written.find(f, 3, lo, hi, p, l0, m, big.is.le(p, len.at(l0, m)))
    case 1n+f, 3:
      match ok:
        case True{}:
          written.find(f, 1, lo, mid, p, l0, 0, False{})   # L_m >= p: m or below
        case False{}:
          written.find(f, 1, U32.add(mid, 1), hi, p, l0, 0, False{})
    case _, _:
      hi                  # dead: the modes 1 to 3 are the whole machine

def written.cover(+p: Big, l0: U32, phi: U32, plo: U32, tiny: Bool) -> U32:
  # the cover chosen by p's own size: p itself once it fits a U32
  # (L_p >= p always), else the 2^26-step cover - its length ~2.25e15,
  # past any start a 48-bit Nat can spell
  match tiny:
    case True{}:
      written.find(256n, 1, 1, plo, p, l0, 0, False{})
    case False{}:
      written.find(256n, 1, 1, 67108864, p, l0, 0, False{})

def written.by(+p: Big, l0: U32) -> U32:
  # the step that wrote position p - the first n whose length L_n
  # reaches p; p feeds the cover's verdict and rides the search, so +
  match p:
    case Big{phi, plo}:
      written.cover(p, l0, phi, plo, U32.is_zero(phi))

def trace.back(p: Big, l0: U32, +n: U32) -> Big:
  # the position letter p traces to: step n wrote p as its k-th
  # appended letter (k = p - L_{n-1}), and the k-th letter appended is
  # the window's k-th from its end - the source 2n + L_{n-1} - p; n
  # feeds both the length and its double, so +
  big.sub(big.add(len.at(l0, U32.sub(n, 1)), big.of(U32.add(n, n))), p)

def letter.got(got: Maybe<&2, Char>) -> Char:
  # String.get's answer unwrapped (dos 2)
  match got:
    case Some{c}:
      c
    case None{}:
      ' '               # dead: a traced position is a seed position

def letter.read(p: Big, seed: String) -> Char:
  # the seed's own p-th letter, the string 1-indexed
  match p:
    case Big{_, lo}:
      letter.got(String.get(seed, U32.to_nat(U32.sub(lo, 1))))

def letter.at(fuel: Nat, mode: U32, +p: Big, +l0: U32, +seed: String, seeded: Bool) -> Char:
  # the letter at position p, traced back hop by hop to the seed -
  # one def, for the hop and its verdicts are a cycle: mode 1 asks
  # whether p sits inside the seed, 2 judges it. The fuel is the
  # ceiling only (dead at 0n: two fuel per hop, and no honest trace
  # needs half the fuel - every hop descends past 2*sqrt(2p))
  match fuel mode:
    case 0n, _:
      ' '               # dead: the trace reaches the seed in a handful of hops
    case 1n+f, 1:
      letter.at(f, 2, p, l0, seed, big.is.le(p, big.of(l0)))
    case 1n+f, 2:
      match seeded:
        case True{}:
          letter.read(p, seed)   # inside: the seed's own letter
        case False{}:
          letter.at(f, 1, trace.back(p, l0, written.by(p, l0)), l0, seed, False{})
    case _, _:
      ' '               # dead: the modes 1 and 2 are the whole machine

# ---- part 2: the password --------------------------------------------------------------------

def p2.go(len: Nat, +cur: Big, +l0: U32, +seed: String, acc: List<&2, Char>) -> List<&2, Char>:
  # the len positions from the start traced, each letter derived on
  # its own - no string ever stored - the letters consed back to
  # front, turned around at the end; the position feeds both its own
  # letter and its successor, so +
  match len:
    case 0n:
      acc
    case 1n+k:
      p2.go(k, big.add(cur, big.of(1)), l0, seed,
        Con{letter.at(64n, 1, cur, l0, seed, False{}), acc})

def p2.of(+seed: String, start: Big, len: Nat) -> String:
  # the password the trace answers: the len letters from position
  # start, each traced back to the seed; the seed feeds both its own
  # length and the walk, so +
  String.from_list(List.reverse(&2, Char,
    p2.go(len, start, U32.from_nat(String.length(seed)), seed, Nil{})))

def p2.shift() -> Big:
  # the protocol's change: 10^14 added to the start - the position
  # shift as a 64-bit product, Big{23283, 276447232} (pinned by law)
  big.mul(1000000, 100000000)

def p2.par(p: Par) -> String:
  # the parameters peeled: the start shifted by 10^14, the password
  # traced letter by letter - the grown string is past materializing,
  # but every letter still traces back to the seed through the
  # writing steps
  match p:
    case Par{seed, start, len}:
      p2.of(seed, big.add(p2.shift(), big.of(U32.from_nat(start))), len)

def part2(s: String) -> String:
  # the pass password word under the new protocol
  p2.par(par.of(s))

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d08/sample.txt"), 100000)
    p1 : String = part1(text)
    p2 : String = part2(text)
    IO.print("part 1: " ++ p1 ++ "\npart 2: " ++ p2)
