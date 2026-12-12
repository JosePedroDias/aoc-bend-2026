import Base

# ===================================================================
# A count past U32's reach: a 64-bit integer as two U32 words,
# hi*2^32 + lo.
# ===================================================================
# Unsigned reads it straight; signed reads it as two's complement:
# neg flips all bits plus one, and is.slt folds the sign bit away
# before an unsigned compare. mul is the full 64-bit product of two
# U32s - the schoolbook over 16-bit halves, every wrap detected and
# carried, exact; mul.u32 is the count times one U32. read parses a
# signed decimal word, show spells one; inf is the unreachable
# distance. Everything wraps mod 2^64, exactly as two's complement
# does.
#
# Distilled from four days that each hand-rolled their own: d08
# (add/sub/mul/halve), d10 (mul by a small count, show), d11
# (signed, parse), d12 (infinity) - three had converged on this very
# shape. The laws live in lib/LAWS.bend, gated by `bend lib/PROOF.bend`.

type Big is Data:
  # a 64-bit integer: hi*2^32 + lo
  Big{hi: U32, lo: U32}

def of(w: U32) -> Big:
  # a U32 lifted to the full width
  Big{0, w}

def add(a: Big, b: Big) -> Big:
  # a + b, mod 2^64: the low words summed in U32's own wrap, the
  # carry read off the wrapped sum - it sits below its own addend
  # exactly when the sum crossed 2^32 - the high words summed with it
  match a b:
    case Big{hi1, +lo1}, Big{+hi2, +lo2}:
      +lo : U32 = (lo1 + lo2 : U32)
      carry : U32 = Bool.to_u32(U32.is_lt(lo, lo1))
      Big{((hi1 + hi2 : U32) + carry : U32), lo}

def sub.fin(ah: U32, bh: U32, diff: U32, br: U32) -> Big:
  # the low words' difference beside its borrow: the high words
  # lessened by the borrow
  Big{U32.sub(U32.sub(ah, bh), br), diff}

def sub(a: Big, b: Big) -> Big:
  # a - b, mod 2^64: the low words' borrow crossing back
  match a b:
    case Big{ah, +al}, Big{bh, +bl}:
      sub.fin(ah, bh, U32.sub(al, bl), Bool.to_u32(U32.is_lt(al, bl)))

def mul.go(+uh: U32, +ul: U32, +vh: U32, +vl: U32) -> Big:
  # the schoolbook: the four partials of the 16-bit halves, the
  # middle two summed with their 33rd bit kept (the wrap U32.add
  # leaves), the low word assembled so it cannot wrap, the high word
  # the rest, exactly
  +t0 : U32 = U32.mul(ul, vl)
  +t1 : U32 = U32.mul(uh, vl)
  +t2 : U32 = U32.mul(ul, vh)
  +t3 : U32 = U32.mul(uh, vh)
  +m : U32 = U32.add(t1, t2)
  +b1 : U32 = Bool.to_u32(U32.is_lt(m, t1))
  +s : U32 = U32.add(U32.and(m, 65535), U32.shrn(t0, 16n))
  Big{
    U32.add(U32.add(U32.add(t3, U32.mul(b1, 65536)), U32.shrn(m, 16n)), U32.shrn(s, 16n)),
    U32.add(U32.mul(U32.and(s, 65535), 65536), U32.and(t0, 65535))}

def mul(+u: U32, +v: U32) -> Big:
  # the full 64-bit product of two U32s - the product U32.mul wraps,
  # so it is assembled from 16-bit halves instead; both operands feed
  # their two halves, so +
  mul.go(U32.shrn(u, 16n), U32.and(u, 65535), U32.shrn(v, 16n), U32.and(v, 65535))

def mul.u32(a: Big, +n: U32) -> Big:
  # the count times n, mod 2^64: the low word's full product beside
  # the high word's own wrapped product shifted up, summed - both
  # within the 64-bit wrap
  match a:
    case Big{hi, lo}:
      add(mul(lo, n), Big{U32.mul(hi, n), 0})

def halve(a: Big) -> Big:
  # the exact halving: the low word's lost bit is the high word's
  # own last bit, brought down as 2^31
  match a:
    case Big{+hi, lo}:
      Big{U32.shr(hi), U32.add(U32.shr(lo), U32.mul(U32.and(hi, 1), 2147483648))}

def is.lt(a: Big, b: Big) -> Bool:
  # whether a < b, unsigned: the high words first, the low words
  # breaking ties
  match a b:
    case Big{+hi1, +lo1}, Big{+hi2, +lo2}:
      Bool.or(U32.is_lt(hi1, hi2),
        Bool.and(U32.is_eq(hi1, hi2), U32.is_lt(lo1, lo2)))

def is.le(a: Big, b: Big) -> Bool:
  # whether a <= b, unsigned: b < a, negated
  Bool.not(is.lt(b, a))

def is.gt(a: Big, b: Big) -> Bool:
  # whether a > b, unsigned: the same comparison, the other way around
  is.lt(b, a)

def is.eq(a: Big, b: Big) -> Bool:
  # the counts' equality: both words equal
  match a b:
    case Big{+hi1, +lo1}, Big{+hi2, +lo2}:
      Bool.and(U32.is_eq(hi1, hi2), U32.is_eq(lo1, lo2))

def is.zero(a: Big) -> Bool:
  # the zero verdict: both words zero - two's complement spells zero
  # exactly one way
  match a:
    case Big{+hi, +lo}:
      Bool.and(U32.is_zero(hi), U32.is_zero(lo))

def neg(a: Big) -> Big:
  # the count negated: two's complement, the borrow from the low word
  # crossing into the high one (0 - value, word by word)
  match a:
    case Big{hi, +lo}:
      borrow : U32 = Bool.to_u32(U32.is_ne(lo, 0))
      Big{((0 - hi : U32) - borrow : U32), (0 - lo : U32)}

def is.neg(a: Big) -> Bool:
  # the sign verdict: the high word's own top bit, set for a negative
  # count
  match a:
    case Big{hi, _}:
      U32.is_ne(U32.and(hi, 2147483648), 0)

def is.slt(a: Big, b: Big) -> Bool:
  # whether a < b, signed: the sign bits folded away (xor 2^31) so
  # the high words compare unsigned, the low words breaking ties - a
  # negative count's folded high word sits below every non-negative
  # one's
  match a b:
    case Big{hi1, lo1}, Big{hi2, lo2}:
      +s1 : U32 = U32.xor(hi1, 2147483648)
      +s2 : U32 = U32.xor(hi2, 2147483648)
      Bool.or(U32.is_lt(s1, s2),
        Bool.and(U32.is_eq(s1, s2), U32.is_lt(lo1, lo2)))

def is.sgt(a: Big, b: Big) -> Bool:
  # whether a > b, signed: the same comparison, the other way around
  is.slt(b, a)

def is.sle(a: Big, b: Big) -> Bool:
  # whether a <= b, signed: b < a, negated
  Bool.not(is.slt(b, a))

def min(+a: Big, +b: Big) -> Big:
  # the smaller of the two counts, signed
  Bool.pick(Big, is.slt(a, b), a, b)

def max(+a: Big, +b: Big) -> Big:
  # the larger of the two counts, signed
  Bool.pick(Big, is.slt(b, a), a, b)

def inc(a: Big) -> Big:
  # the count one more
  add(a, Big{0, 1})

def dec(a: Big) -> Big:
  # the count one less
  add(a, neg(Big{0, 1}))

def ten(a: Big) -> Big & U32:
  # the count divided by ten, the remainder beside it: long division
  # over its 16-bit halves, every step under 2^32; each half feeds a
  # div and a mod, so the pattern binders are +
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

def step(got: Big & U32, acc: List<&2, U32>) -> Big & List<&2, U32>:
  # one division's answer beside the digit bag: the remainder consed
  match got:
    case (big2, r):
      (big2, Con{r, acc})

def digits(fuel: Nat, st: Big & List<&2, U32>) -> List<&2, U32>:
  # the count divided by ten until zero, the remainders consed onto
  # the digit bag - the last division answers the leading digit, so
  # the bag comes out most significant first; a count of zero answers
  # an empty bag, and 64 bits hold fewer than twenty decimal digits,
  # so the fuel need only outlast them
  match fuel st:
    case 0n, (_, acc):
      acc                              # dead: twenty divisions empty 64 bits
    case 1n+p, (Big{0, 0}, acc):
      acc
    case 1n+p, (big, acc):
      digits(p, step(ten(big), acc))

def str.go(ds: List<&2, U32>, acc: String) -> String:
  # the decimal digits, most significant first, walked onto the answer
  # string
  match ds:
    case Nil{}:
      acc
    case Con{h, t}:
      str.go(t, (acc ++ U32.show(h)))

def show.digits(zero: Bool, a: Big) -> String:
  # the zero verdict: zero never divides, so its bag spells the empty
  # string - zero spells "0"
  match zero:
    case True{}:
      "0"
    case False{}:
      str.go(digits(24n, (a, Nil{})), "")

def show.plain(+a: Big) -> String:
  # a non-negative count's decimal spelling
  show.digits(is.zero(a), a)

def show.neg(minus: Bool, a: Big) -> String:
  # the sign's verdict: a negative count prints its minus beside its
  # negated magnitude's digits, a non-negative one its own
  match minus:
    case True{}:
      "-" ++ show.plain(neg(a))
    case False{}:
      show.plain(a)

def show(+a: Big) -> String:
  # the count's decimal spelling, "-" before a negative one
  show.neg(is.neg(a), a)

def digit(c: Char) -> U32:
  # one decimal digit's value ('0' is 48)
  (Char.to_u32(c) - 48 : U32)

def push(a: Big, d: U32) -> Big:
  # the count times ten, plus the digit d: long multiplication in
  # 16-bit halves so every step stays under 2^32 - the low word's
  # halves folded first, the middle carry joining the high word's own
  # multiply, the high word wrapping exactly as two's complement
  # 64-bit does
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

def word.go(s: String, acc: Big) -> Big:
  # the digits folded into the count, one char per step
  match s:
    case SNil{}:
      acc
    case SCon{h, t}:
      word.go(t, push(acc, digit(h)))

def word.neg(minus: Bool, mag: Big) -> Big:
  # the sign's verdict: a leading '-' negates the folded digits
  match minus:
    case True{}:
      neg(mag)
    case False{}:
      mag

def read(+s: String) -> Big:
  # the number word spelled as a count: a leading '-' negates its
  # digits' fold (U32.read reads no sign, so the sign is parsed here)
  match s:
    case SCon{'-', t}:
      word.neg(True{}, word.go(t, Big{0, 0}))
    case _:
      word.neg(False{}, word.go(s, Big{0, 0}))

def inf() -> Big:
  # the unreachable distance: 2^64 - 1, a value no real path answers
  Big{4294967295, 4294967295}

def is.inf(a: Big) -> Bool:
  # the infinity verdict
  is.eq(a, inf())
