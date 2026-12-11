import Base

import ../helpers.bend as H

# https://adventofcode.com/2026/day/11
#
# Sprawling Warehouse
#
# part 1: the logistics software is a list of instructions over one
# register, the accumulator: `acc = acc + X` adds X to it, `acc = X - acc`
# stores X minus it, and either form may carry one condition - `if
# acc < Y` or `if acc > Y` - that gates the instruction on the
# accumulator's value at that moment. The program runs top to bottom,
# once, starting from the item number 2026; the accumulator at the end
# is the item's location ID.
#
# The catch is the width: the software's constants reach past 2^46 and
# run negative, and Bend's Base holds no signed 64-bit type - only Nat,
# U32 and F32. So the accumulator is a hand-built two's complement
# count of two base-2^32 digits (the Big below), with the add, the
# negation, the signed comparison, the decimal parse and the decimal
# spelling all carried by hand: every arithmetic step under 2^32, the
# wrap exactly mod 2^64.
#
#   bend d11/run.bend
#   bend d11/run.bend d11/input.txt
#
#   bend d11/PROOF.bend

# ---- the count: two's complement 64-bit, carried by hand -------------------------
#
# A Big is one signed 64-bit number as two base-2^32 digits: hi the high
# one, lo the low one, the pair read as two's complement (the high
# digit's top bit is the sign). Base's U32 already wraps exactly mod
# 2^32 on +, - and *, so the low digit's arithmetic is U32's own; the
# carry across the seam (and the borrow, and the sign for the compare)
# is the part carried by hand, every step under 2^32.

type Big is Data:
  # a signed count past U32's reach: two's complement 64-bit, two
  # base-2^32 digits
  Big{hi: U32, lo: U32}

def big.digit(c: Char) -> U32:
  # one decimal digit's value ('0' is 48)
  (Char.to_u32(c) - 48 : U32)

def big.push(a: Big, d: U32) -> Big:
  # the count times ten, plus the digit d: long multiplication in 16-bit
  # halves so every step stays under 2^32 - the low digit's halves
  # folded first, the middle carry joining the high digit's own
  # multiply, the high digit wrapping exactly as two's complement 64-bit
  # does
  match a:
    case Big{hi, +lo}:
      b : U32 = U32.and(lo, 65535)
      a2 : U32 = U32.shrn(lo, 16n)
      +pb : U32 = ((b * 10 : U32) + d : U32)
      pbl : U32 = U32.and(pb, 65535)
      pc : U32 = U32.shrn(pb, 16n)
      +mid : U32 = ((a2 * 10 : U32) + pc : U32)
      midl : U32 = U32.and(mid, 65535)
      carry : U32 = U32.shrn(mid, 16n)
      hi2 : U32 = ((hi * 10 : U32) + carry : U32)
      lo2 : U32 = ((midl * 65536 : U32) + pbl : U32)
      Big{hi2, lo2}

def big.word.go(s: String, acc: Big) -> Big:
  # the digits folded into the count, one char per step
  match s:
    case SNil{}:
      acc
    case SCon{h, t}:
      big.word.go(t, big.push(acc, big.digit(h)))

def big.neg(a: Big) -> Big:
  # the count negated: two's complement, the borrow from the low digit
  # crossing into the high one (0 - value, digit by digit)
  match a:
    case Big{hi, +lo}:
      borrow : U32 = Bool.to_u32(U32.is_ne(lo, 0))
      nhi : U32 = ((0 - hi : U32) - borrow : U32)
      nlo : U32 = (0 - lo : U32)
      Big{nhi, nlo}

def big.word.neg(neg: Bool, mag: Big) -> Big:
  # the sign's verdict: a leading '-' negates the folded digits
  match neg:
    case True{}:
      big.neg(mag)
    case False{}:
      mag

def big.word(+s: String) -> Big:
  # the number word spelled as a count: a leading '-' negates its
  # digits' fold (U32.read reads no sign, so the sign is parsed here)
  match s:
    case SCon{'-', t}:
      big.word.neg(True{}, big.word.go(t, Big{0, 0}))
    case _:
      big.word.neg(False{}, big.word.go(s, Big{0, 0}))

def big.add(a: Big, b: Big) -> Big:
  # the two counts added: the low digits summed in U32's own wrap, the
  # carry read off the wrapped sum - it sits below its own addend
  # exactly when the sum crossed 2^32 - the high digits summed with it
  match a b:
    case Big{hi1, +lo1}, Big{+hi2, +lo2}:
      +lo : U32 = (lo1 + lo2 : U32)
      carry : U32 = Bool.to_u32(U32.is_lt(lo, lo1))
      Big{((hi1 + hi2 : U32) + carry : U32), lo}

def big.is.lt(a: Big, b: Big) -> Bool:
  # the counts compared, a < b, signed: the sign bits folded away (xor
  # 2^31) so the high digits compare unsigned, the low digits breaking
  # ties - a negative count's folded high digit sits below every
  # non-negative one's
  match a b:
    case Big{hi1, lo1}, Big{hi2, lo2}:
      +s1 : U32 = U32.xor(hi1, 2147483648)
      +s2 : U32 = U32.xor(hi2, 2147483648)
      Bool.or(U32.is_lt(s1, s2),
        Bool.and(U32.is_eq(s1, s2), U32.is_lt(lo1, lo2)))

def big.is.gt(a: Big, b: Big) -> Bool:
  # the counts compared, a > b: the same comparison, the other way
  # around
  big.is.lt(b, a)

def big.is.neg(a: Big) -> Bool:
  # the sign verdict: the high digit's own top bit, set for a negative
  # count
  match a:
    case Big{hi, _}:
      U32.is_ne(U32.and(hi, 2147483648), 0)

def big.is.zero(a: Big) -> Bool:
  # the zero verdict: both digits zero - two's complement spells zero
  # exactly one way
  match a:
    case Big{hi, lo}:
      Bool.and(U32.is_zero(hi), U32.is_zero(lo))

def big.ten(a: Big) -> Big & U32:
  # the count divided by ten, the remainder beside it: long division
  # over its 16-bit halves, every step under 2^32 (the same walk d10's
  # Big spells over four digits); each half feeds a div and a mod, so
  # the pattern binders are +
  match a:
    case Big{+hi, +lo}:
      +d3 : U32 = U32.shrn(hi, 16n)
      +d2 : U32 = U32.and(hi, 65535)
      +d1 : U32 = U32.shrn(lo, 16n)
      +d0 : U32 = U32.and(lo, 65535)
      q3 : U32 = U32.div(d3, 10)
      r3 : U32 = U32.mod(d3, 10)
      +c2 : U32 = ((r3 * 65536 : U32) + d2 : U32)
      q2 : U32 = U32.div(c2, 10)
      r2 : U32 = U32.mod(c2, 10)
      +c1 : U32 = ((r2 * 65536 : U32) + d1 : U32)
      q1 : U32 = U32.div(c1, 10)
      r1 : U32 = U32.mod(c1, 10)
      +c0 : U32 = ((r1 * 65536 : U32) + d0 : U32)
      q0 : U32 = U32.div(c0, 10)
      r0 : U32 = U32.mod(c0, 10)
      (Big{((q3 * 65536 : U32) + q2 : U32), ((q1 * 65536 : U32) + q0 : U32)}, r0)

def big.step(got: Big & U32, acc: List<&2, U32>) -> Big & List<&2, U32>:
  # one division's answer beside the digit bag: the remainder consed
  match got:
    case (big2, r):
      (big2, Con{r, acc})

def big.digits(fuel: Nat, st: Big & List<&2, U32>) -> List<&2, U32>:
  # the count divided by ten until zero, the remainders consed onto the
  # digit bag - the last division answers the leading digit, so the bag
  # comes out most significant first; a count of zero answers an empty
  # bag, and 64 bits hold fewer than twenty decimal digits, so the fuel
  # need only outlast them
  match fuel st:
    case 0n, (_, acc):
      acc                              # dead: twenty divisions empty 64 bits
    case 1n+p, (Big{0, 0}, acc):
      acc
    case 1n+p, (big, acc):
      big.digits(p, big.step(big.ten(big), acc))

def big.str.go(ds: List<&2, U32>, acc: String) -> String:
  # the decimal digits, most significant first, walked onto the answer
  # string
  match ds:
    case Nil{}:
      acc
    case Con{h, t}:
      big.str.go(t, (acc ++ U32.show(h)))

def big.show.digits(zero: Bool, a: Big) -> String:
  # the zero verdict: zero never divides, so its bag spells the empty
  # string - zero spells "0"
  match zero:
    case True{}:
      "0"
    case False{}:
      big.str.go(big.digits(24n, (a, Nil{})), "")

def big.show.plain(+a: Big) -> String:
  # a non-negative count's decimal spelling
  big.show.digits(big.is.zero(a), a)

def big.show.neg(neg: Bool, a: Big) -> String:
  # the sign's verdict: a negative count prints its minus beside its
  # negated magnitude's digits, a non-negative one its own
  match neg:
    case True{}:
      "-" ++ big.show.plain(big.neg(a))
    case False{}:
      big.show.plain(a)

def big.show(+a: Big) -> String:
  # the count's decimal spelling, "-" before a negative one
  big.show.neg(big.is.neg(a), a)

# ---- the instruction: the operand's shape, the optional gate ----------------------
#
# One line is `acc = acc + X` or `acc = X - acc`, either one optionally
# ending in `if acc < Y` or `if acc > Y`. The gate is strict (an
# equality satisfies neither), and it reads the accumulator as it is
# when the instruction's turn comes.

type Cond is Data:
  # one instruction's gate: the comparison's direction beside its bound
  Cond{lt: Bool, y: Big}

type Ins is Data:
  # one instruction: the shape (False: acc + x; True: x - acc), the
  # operand, and the optional gate
  Ins{sub: Bool, x: Big, cond: Maybe<&2, Cond>}

def ins.gate.lt(lt: Bool, acc: Big, y: Big) -> Bool:
  # the gate's comparison: lt holds `acc < y`, else `acc > y`
  match lt:
    case True{}:
      big.is.lt(acc, y)
    case False{}:
      big.is.gt(acc, y)

def ins.gate(c: Cond, acc: Big) -> Bool:
  # the gate's verdict on the accumulator
  match c:
    case Cond{lt, y}:
      ins.gate.lt(lt, acc, y)

def ins.gate.of(cond: Maybe<&2, Cond>, acc: Big) -> Bool:
  # the optional gate's verdict: a gateless instruction always runs
  match cond:
    case Some{c}:
      ins.gate(c, acc)
    case None{}:
      True{}

def ins.step(sub: Bool, acc: Big, x: Big) -> Big:
  # the instruction's own step: acc + x, or x - acc (the second the
  # first on the negated accumulator)
  match sub:
    case True{}:
      big.add(x, big.neg(acc))
    case False{}:
      big.add(acc, x)

def ins.run(gate: Bool, sub: Bool, x: Big, acc: Big) -> Big:
  # the gate's verdict beside the instruction's pieces: the step runs
  # when the gate holds, the accumulator passes through untouched when
  # it does not
  match gate:
    case True{}:
      ins.step(sub, acc, x)
    case False{}:
      acc

def ins.apply(i: Ins, +acc: Big) -> Big:
  # one instruction applied to the accumulator: its gate's verdict
  # decides whether its step runs
  match i:
    case Ins{sub, x, cond}:
      ins.run(ins.gate.of(cond, acc), sub, x, acc)

# ---- the parse: words, lines, the program ----------------------------------------
#
# The line format is rigid and space-tokenized - word 2 is `acc` for an
# add (its operand at word 4) or the operand itself for a subtract;
# words 7 and 8 hold the gate. A line is short, so String.split on one
# line never grows past one line (guide/lessons.md, rule 16); the text's
# own line walk is the tail-recursive char walk (d10's regions.go
# shape), for the text is far deeper than one line.

def ins.word(got: Maybe<&2, String>) -> String:
  # List.get's answer unwrapped - the words a well-formed line holds
  match got:
    case Some{w}:
      w
    case None{}:
      ""    # dead: the shape's words exist

def cond.of.dir(lt: Bool, y: Big) -> Maybe<&2, Cond>:
  # the comparison word's verdict: "<" the less-than, ">" the
  # greater-than
  match lt:
    case True{}:
      Some{Cond{True{}, y}}
    case False{}:
      Some{Cond{False{}, y}}

def cond.of.cmp(cmp: String, y: Big) -> Maybe<&2, Cond>:
  # the comparison word beside its bound's count
  cond.of.dir(String.eq(cmp, "<"), y)

def cond.of.y(cmp: String, y: Maybe<&2, String>) -> Maybe<&2, Cond>:
  # the comparison word beside its bound word: the bound spelled as
  # the gate; a missing bound never joins
  match y:
    case Some{b}:
      cond.of.cmp(cmp, big.word(b))
    case None{}:
      None{}    # dead: the condition's words come in pairs

def cond.of.got(cmp: Maybe<&2, String>, y: Maybe<&2, String>) -> Maybe<&2, Cond>:
  # words 7 and 8: the gate, when the line carries one
  match cmp:
    case Some{c}:
      cond.of.y(c, y)
    case None{}:
      None{}

def ins.of.picked(is_add: Bool, cond: Maybe<&2, Cond>, ws: List<&2, String>) -> Ins:
  # the shape's verdict: an add reads its operand from word 4
  # (`acc = acc + X`), a subtract from word 2 (`acc = X - acc`)
  match is_add:
    case True{}:
      Ins{False{}, big.word(ins.word(List.get(&2, String, ws, 4n))), cond}
    case False{}:
      Ins{True{}, big.word(ins.word(List.get(&2, String, ws, 2n))), cond}

def ins.of.cond(cond: Maybe<&2, Cond>, w2: String, ws: List<&2, String>) -> Ins:
  # the gate beside the shape's word: "acc" the add, a number the
  # subtract
  ins.of.picked(String.eq(w2, "acc"), cond, ws)

def ins.of(line: String) -> Ins:
  # one line folded into one instruction: its words split on spaces -
  # a line is short, so String.split's per-char recursion never grows
  # past one line (guide/lessons.md, rule 16)
  +ws : List<&2, String> = String.split(line, ' ')
  ins.of.cond(cond.of.got(List.get(&2, String, ws, 7n), List.get(&2, String, ws, 8n)),
    ins.word(List.get(&2, String, ws, 2n)), ws)

def lines.push(chars: List<&2, Char>, lines: List<&2, String>) -> List<&2, String>:
  # the finished line: its chars turned around into a string, consed
  # onto the bag; an empty line pushes nothing
  match chars:
    case Nil{}:
      lines
    case _:
      Con{String.from_list(List.reverse(&2, Char, chars)), lines}

def lines.go(s: String, chars: List<&2, Char>, lines: List<&2, String>) -> List<&2, String>:
  # the text walked char by char, one char per step; a newline ends the
  # line
  match s:
    case SNil{}:
      lines.push(chars, lines)
    case SCon{'\n', t}:
      lines.go(t, Nil{}, lines.push(chars, lines))
    case SCon{h, t}:
      lines.go(t, Con{h, chars}, lines)

def lines.of(s: String) -> List<&2, String>:
  # the text's lines, top to bottom
  List.reverse(&2, String, lines.go(s, Nil{}, Nil{}))

def prog.go(lines: List<&2, String>, bag: List<&2, Ins>) -> List<&2, Ins>:
  # the lines walked, one instruction folded per step, consed onto the
  # bag (it comes out reversed)
  match lines:
    case Nil{}:
      bag
    case Con{h, t}:
      prog.go(t, Con{ins.of(h), bag})

def prog.of(s: String) -> List<&2, Ins>:
  # the software parsed: its instructions, top to bottom
  List.reverse(&2, Ins, prog.go(lines.of(s), Nil{}))

# ---- part 1: the software run ----------------------------------------------------

def prog.run(ins: List<&2, Ins>, acc: Big) -> Big:
  # the software run from the item number: the instructions walked top
  # to bottom, one applied per step, the accumulator travelling as a
  # plain parameter - a strict chain, each instruction reading what the
  # one before it left, so the fold is sequential by nature
  match ins:
    case Nil{}:
      acc
    case Con{h, t}:
      prog.run(t, ins.apply(h, acc))

def locate(s: String, item: Big) -> Big:
  # the location the software reports for the item number
  prog.run(prog.of(s), item)

def part1(s: String) -> Big:
  # the location of the official North Pole hard copy of pi: item 2026
  locate(s, Big{0, 2026})

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d11/sample.txt"), 100000)
    p1 : Big = part1(text)
    # part 2 lands with the statement's second half - the answer box
    # above unlocks it
    IO.print("part 1: " ++ big.show(p1))
