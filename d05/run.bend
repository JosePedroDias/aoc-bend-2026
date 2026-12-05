import Base

import ../helpers.bend as H

# https://adventofcode.com/2026/day/5
#
# Rhythmic Factory
#
# part 1: a fancy microwave shows digits, starting at 0, and its
# buttons (the puzzle input, one word per button) come in six kinds:
#
#   [A]      append the digit A - a displayed value of 0 is replaced by A
#   [*A]     the value times A
#   [/A]     the value over A, floored
#   [A->B]   every digit A in the display becomes B
#   [oct]    the display becomes the value's octal digits
#   [bksp]   the rightmost digit gone, a lone digit leaving 0
#
# Asked for: the sum of every number reachable in at most three
# presses from 0. The parse (one Btn per word) and the six presses
# stand under it; the walk on top grows the reachable set three
# rounds - each round presses every display found so far and appends
# the answers, duplicates and all - then counts each distinct value
# once (a bag that admits a value only when absent) and sums it.
#
# The screen DISPLAYS digits, so the display is the digit string, not
# its value - the statement says so twice. [0->8] on 0 answers 8: the
# 0 display holds one 0 to swap. And [A] keys on "the displayed value
# was 0", not on the string "0". A swap can mint leading zeros
# ([1->0] on 10 shows "00"), and from there the digits differ from
# "0"'s: [0->8] answers 88 on "00", 8 on "0". So every press takes and
# answers a String; the arithmetic buttons read the display's value
# and show the canonical digits of the answer.
#
#   bend d05/run.bend
#   bend d05/run.bend d05/input.txt
#
#   bend d05/PROOF.bend

# ---- the buttons: six kinds, one type -----------------------------------------

type Btn is Data:
  Digit{a: U32}         # [A]     the digit A appended (a value 0 replaced)
  Mul{a: U32}           # [*A]    the value times A
  Div{a: U32}           # [/A]    the value over A, floored
  Swap{a: U32, b: U32}  # [A->B]  every digit A in the display becomes B
  Oct{}                 # [oct]   the value's octal digits, read as decimal
  Bksp{}                # [bksp]  the rightmost digit gone, a lone digit -> 0

# ---- the parse: one button per word ------------------------------------------
#
# The input is one row of bracketed words, spaces between: trim the
# ends, split on ' ', parse every word. A doubled space's empty word
# and any word without a button's shape answer None and never join
# the row.

def digit.of(c: Char) -> U32:
  # the digit a char carries ('0' is 48)
  (Char.to_u32(c) - 48 : U32)

def digit.char(a: U32) -> Char:
  # the glyph a digit shows
  Char.from_u32((a + 48 : U32))

def num.step(acc: U32, c: Char) -> U32:
  # one digit of a number joining it
  ((acc * 10 : U32) + digit.of(c) : U32)

def btn.mul(r: String, acc: U32) -> Maybe<&2, Btn>:
  # [*A]: A's digits, then ']' ends the word (r = "9]", "12]", ...)
  match r:
    case SCon{']', SNil{}}:
      Some{Mul{acc}}
    case SCon{h, t}:
      btn.mul(t, num.step(acc, h))
    case SNil{}:
      None{}            # dead: ']' always ends the number

def btn.div(r: String, acc: U32) -> Maybe<&2, Btn>:
  # [/A]: the same walk as [*A], the other operator
  match r:
    case SCon{']', SNil{}}:
      Some{Div{acc}}
    case SCon{h, t}:
      btn.div(t, num.step(acc, h))
    case SNil{}:
      None{}            # dead: ']' always ends the number

def btn.digit.go(a: U32, r: String) -> Maybe<&2, Btn>:
  # the digit's word ends ([A]) or points ([A->B]): "9]" or "->9]"
  match r:
    case SCon{']', SNil{}}:
      Some{Digit{a}}
    case SCon{'-', SCon{'>', SCon{e, SCon{']', SNil{}}}}}:
      Some{Swap{a, digit.of(e)}}
    case _:
      None{}            # dead: a digit button ends or points

def btn.digit(d: Char, r: String, is_digit: Bool) -> Maybe<&2, Btn>:
  # a digit opens [A] and [A->B]; any other char after '[' is no
  # button at all
  match is_digit:
    case True{}:
      btn.digit.go(digit.of(d), r)
    case False{}:
      None{}

def btn.first(t: String) -> Maybe<&2, Btn>:
  # the first char after '[' dispatches the button's kind; the two
  # lettered buttons are whole words, matched as one deep pattern
  # each
  match t:
    case SNil{}:
      None{}            # dead: '[' alone is not a button
    case SCon{'*', r}:
      btn.mul(r, 0)
    case SCon{'/', r}:
      btn.div(r, 0)
    case SCon{'o', SCon{'c', SCon{'t', SCon{']', SNil{}}}}}:
      Some{Oct{}}
    case SCon{'b', SCon{'k', SCon{'s', SCon{'p', SCon{']', SNil{}}}}}}:
      Some{Bksp{}}
    case SCon{+d, r}:
      btn.digit(d, r, Char.is_digit(d))
    case _:
      None{}            # dead: SNil and SCon are both matched

def btn.word(w: String) -> Maybe<&2, Btn>:
  # one word: every button opens with '['
  match w:
    case SNil{}:
      None{}            # a doubled space's empty word
    case SCon{'[', t}:
      btn.first(t)
    case _:
      None{}            # any other shape is no button

def btns.step(got: Maybe<&2, Btn>, acc: List<&2, Btn>) -> List<&2, Btn>:
  # a parsed button joins the row; a None - no word, no shape - never
  # does
  match got:
    case Some{b}:
      Con{b, acc}
    case None{}:
      acc

def btns.keep(ws: List<&2, String>, acc: List<&2, Btn>) -> List<&2, Btn>:
  # every word parsed back to front, turned around at the end, so the
  # row keeps the text's order
  match ws:
    case Nil{}:
      List.reverse(&2, Btn, acc)
    case Con{h, t}:
      btns.keep(t, btns.step(btn.word(h), acc))

def btns.of(s: String) -> List<&2, Btn>:
  # the statement's row of buttons: the ends trimmed (files end with
  # newlines), one button per word
  btns.keep(String.split(String.trim(s), ' '), Nil{})

def btns.count.go(btns: List<&2, Btn>, acc: U32) -> U32:
  # the row walked, one button per step (List.length answers a Nat)
  match btns:
    case Nil{}:
      acc
    case Con{h, t}:
      btns.count.go(t, (acc + 1 : U32))

def btns.count(s: String) -> U32:
  # the row's length - the parse's face for the laws
  btns.count.go(btns.of(s), 0)

# ---- the display: a string of digits ------------------------------------------
#
# The display starts "0" and never empties: digits replace or append,
# swaps keep the length, oct shows canonical digits, backspace maps
# the empty remainder to "0". Its VALUE is the digits read as a
# number, what the arithmetic buttons and the final sum read.

def value.got(got: Maybe<&2, U32>) -> U32:
  # U32.read's answer: the display is always digits, so Some always
  match got:
    case Some{v}:
      v
    case None{}:
      0                 # dead: the display always reads

def value.of(s: String) -> U32:
  # the display's digits as a number ("00" and "0" both 0)
  value.got(U32.read(s))

def digit.show(a: U32) -> String:
  # the one digit as the display shows it
  Char.show(digit.char(a))

# ---- the six presses -----------------------------------------------------------

def digit.if(s: String, a: U32, zero: Bool) -> String:
  # the value 0's display replaced by the digit; any other appended to
  match zero:
    case True{}:
      digit.show(a)
    case False{}:
      String.append(s, digit.show(a))

def digit.press(+s: String, a: U32) -> String:
  # [A]: A appended - unless the displayed value is 0, when A replaces
  # the display (the statement keys on the value, so "00" replaces
  # too)
  digit.if(s, a, U32.is_eq(value.of(s), 0))

def mul.press(s: String, a: U32) -> String:
  # [*A]: the value times A, its digits shown
  U32.show(U32.mul(value.of(s), a))

def div.press(s: String, a: U32) -> String:
  # [/A]: the value over A, floored, its digits shown
  U32.show(U32.div(value.of(s), a))

def swap.pick(+c: Char, a: U32, b: U32) -> Char:
  # the char's digit, B where it was A
  Bool.pick(Char, U32.is_eq(digit.of(c), a), digit.char(b), c)

def swap.walk(s: String, +a: U32, +b: U32) -> String:
  # the display's digits, each A swapped for B, rebuilt on the way
  # back
  match s:
    case SNil{}:
      SNil{}            # the walk's end: the empty tail
    case SCon{h, t}:
      SCon{swap.pick(h, a, b), swap.walk(t, a, b)}

def octal.go(fuel: Nat, +v: U32, zero: Bool) -> U32:
  # the value's octal digits, rightmost first, joined as if decimal
  # (123 -> 173). The walk cannot hang its recursion on U32.div - no
  # U32 shrinks before the checker's eyes - so Nat fuel bounds it,
  # 32n outlasting every U32's digits (11 of them), the zero ending it
  # early
  match fuel zero:
    case 0n, _:
      0                 # dead: the fuel always outlasts the digits
    case _, True{}:
      0                 # the walk's end: no digits left
    case 1n+p, False{}:
      (U32.mul(octal.go(p, U32.div(v, 8), U32.is_eq(U32.div(v, 8), 0)), 10)
        + U32.mod(v, 8) : U32)

def oct.press(s: String) -> String:
  # [oct]: the display becomes the value's octal digits, read as
  # decimal (octal 0 is "0", so the zero display stays)
  +v : U32 = value.of(s)
  U32.show(octal.go(32n, v, U32.is_eq(v, 0)))

def bksp.fin(+t: String) -> String:
  # the kept digits, still reversed: none at all - a lone digit's
  # remainder - shows 0. The + lets one read test t's shape and a
  # second turn it back around (guide/lessons.md, rule 2)
  match t:
    case SNil{}:
      "0"
    case SCon{h, r}:
      String.reverse(t)

def bksp.head(r: String) -> String:
  # the reversed display, its head the digit [bksp] drops
  match r:
    case SNil{}:
      "0"               # dead: the display always holds a digit
    case SCon{h, t}:
      bksp.fin(t)

def bksp.press(s: String) -> String:
  # [bksp]: the rightmost digit gone - one reversal reaches it, a
  # second shows the rest back around
  bksp.head(String.reverse(s))

# ---- the press: one button, one display ----------------------------------------

def press.step(s: String, btn: Btn) -> String:
  # the display after one press: the button's kind decides the walk.
  # The plain s carries: every case body is its own path, and each
  # reads it once (d02's wps.add shape)
  match btn:
    case Digit{a}:
      digit.press(s, a)
    case Mul{a}:
      mul.press(s, a)
    case Div{a}:
      div.press(s, a)
    case Swap{a, b}:
      swap.walk(s, a, b)
    case Oct{}:
      oct.press(s)
    case Bksp{}:
      bksp.press(s)

def press.all(btns: List<&2, Btn>, s: String) -> String:
  # the display after pressing the row left to right - the
  # statement's [9][oct][bksp] spellings
  List.foldl(~&2, ~Btn, ~String, ~press.step, btns, s)

# ---- part 1: everything three presses reach ------------------------------------
#
# The set grows a round per press budget: each round presses every
# display found so far and appends the answers to the set itself, so
# after k rounds the list holds every display k presses reach - early
# displays re-pressed each round, duplicates and all, the price of
# never carrying two lists. Three rounds end it; the values dedupe
# last.

def reach.press.all(btns: List<&2, Btn>, +s: String,
  acc: List<&2, String>) -> List<&2, String>:
  # every button pressed on the display, the answers collected; the
  # display feeds every press, so +
  match btns:
    case Nil{}:
      acc
    case Con{b, rest}:
      reach.press.all(rest, s, Con{press.step(s, b), acc})

def reach.walk(+btns: List<&2, Btn>, ds: List<&2, String>,
  acc: List<&2, String>) -> List<&2, String>:
  # every display expanded by every button, the answers consed onto
  # acc; the button row feeds every display's expansion, so +
  match ds:
    case Nil{}:
      acc
    case Con{d, rest}:
      reach.walk(btns, rest, reach.press.all(btns, d, acc))

def reach.rounds(fuel: Nat, +btns: List<&2, Btn>,
  +ds: List<&2, String>) -> List<&2, String>:
  # the reachable set, one round per fuel: each round presses every
  # display found so far and appends the answers to the set itself,
  # so after k rounds the list holds every display k presses reach
  match fuel:
    case 0n:
      ds
    case 1n+p:
      reach.rounds(p, btns, reach.walk(btns, ds, ds))

def uniq.seen(xs: List<&2, U32>, +v: U32) -> Bool:
  # whether v already sits in the bag; every look compares v, so +
  match xs:
    case Nil{}:
      False{}
    case Con{h, t}:
      Bool.or(U32.is_eq(h, v), uniq.seen(t, v))

def uniq.add.if(xs: List<&2, U32>, v: U32, seen: Bool) -> List<&2, U32>:
  # v consed onto the bag unless it is already there
  match seen:
    case True{}:
      xs
    case False{}:
      Con{v, xs}

def uniq.add(+xs: List<&2, U32>, +v: U32) -> List<&2, U32>:
  # v joins the bag unless it is already there; the bag feeds both
  # the look and the cons, so +
  uniq.add.if(xs, v, uniq.seen(xs, v))

def uniq.values(ds: List<&2, String>, acc: List<&2, U32>) -> List<&2, U32>:
  # every display's value, each counted once: the bag keeps a value's
  # first copy and refuses the rest, however many displays share it
  # ("0" and "00" both 0, both one entry)
  match ds:
    case Nil{}:
      acc
    case Con{h, t}:
      uniq.values(t, uniq.add(acc, value.of(h)))

def sum.step(acc: U32, v: U32) -> U32:
  # the foldl step: state first, element second (d04's cost.step)
  (acc + v : U32)

def part1(s: String) -> U32:
  # every display reachable in at most three presses from "0", each
  # distinct value once, summed
  btns : List<&2, Btn> = btns.of(s)
  List.foldl(~&2, ~U32, ~U32, ~sum.step,
    uniq.values(reach.rounds(3n, btns, Con{"0", Nil{}}), Nil{}), 0)

# ---- part 2: locked ------------------------------------------------------------

def part2(s: String) -> U32:
  # TODO: part 2's statement unlocks once part 1's answer is in
  42

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d05/sample.txt"), 100000)
    p1 : U32 = part1(text)
    p2 : U32 = part2(text)
    H.report(p1, p2)
