# Rhythmic Factory

The full statement of [Advent of Code 2026, day 5](https://adventofcode.com/2026/day/5),
as published. The statement's sample row is stored verbatim beside this
file: `sample.txt` (the six buttons `[9] [*9] [/2] [1->9] [oct] [bksp]`,
reachable sum 4268). Every example the statement gives — each button
kind's presses, the sequences its reachable list spells, and the sample
row itself — is pinned as a law in `LAWS.bend` and checked by this
folder's gate (`bend d05/PROOF.bend`).

## The story

Past the mountain pass stands a manufacturing facility, and in one of
its rooms the Elves are stuck in front of what turns out to be a
*fancy microwave*. Its screen displays digits, starting at `0`, and its
buttons — the puzzle input, one bracketed word per button — are
unusual:

| button | a press does | the statement's example |
|---|---|---|
| `[A]` | appends digit `A`; a displayed value of `0` is replaced | `[3]` on `0` → `3`, again → `33` |
| `[*A]` | multiplies the value by `A` | `[*11]` on `123` → `1353` |
| `[/A]` | divides the value by `A`, floored | `[/7]` on `118` → `16`, again → `2` |
| `[A->B]` | rewrites every digit `A` in the display to `B` | `[1->8]` on `101` → `808` |
| `[oct]` | shows the value's octal digits, read as decimal | `[oct]` on `123` → `173`, again → `255` |
| `[bksp]` | drops the rightmost digit; a lone digit leaves `0` | `[bksp]` on `26` → `2` → `0` → `0` |

Part 1 asks for the sum of every number reachable in **at most three
presses** from `0` — the sample row's answer is 4268. Part 2 unlocks
once part 1's answer is in; per AoC etiquette (AGENTS.md) neither the
input nor either answer enters this repo — the statement samples and
the laws over them are the committed record.

## The display is digits, not a number

The screen *displays digits*, so the display is the digit string
itself, and the statement says so twice:

- `[0->8]` on `0` answers `8` — the `0` display holds **one `0` to
  swap**. A bare number has no `0` in it; a digit string does.
- `[A]`'s parenthetical keys on *"the displayed value was 0"* — not on
  the string `"0"`.

The two readings agree until a swap mints leading zeros: `[1->0]` on
`10` shows `00`, a value 0 whose digits differ from `"0"`'s — and the
next press tells them apart (`[0->8]` answers 88 on `"00"`, 8 on
`"0"`; `[3]` replaces either, keying on the value). So every press
takes and answers a `String`, the arithmetic buttons read the
display's value (`U32.read`, unwrapped once in `value.got`) and show
the canonical digits of their answer (`U32.show`), and three
beyond-the-statement laws pin the string model: `swap_can_show_leading_zeros`,
`a_zero_valued_display_is_replaced`, `swap_counts_the_leading_zeros`.

For part 1 the distinction is provably moot — a leading-zero display
takes at least three presses to build (`[1][0][1->0]`), lands on a
value already reachable with none, and a fourth press never comes —
but the model is the statement's, and part 2 has not shown its hand
yet.

## The build so far

`run.bend` holds the parse, the six presses, and part 1's reachability
walk on top, all gated:

- **The parse** — `btns.of`: trim the row's ends, split on spaces,
  parse each word. Each button kind is one deep pattern
  (`[oct]` is `SCon{'o', SCon{'c', SCon{'t', SCon{']', SNil{}}}}}`), a
  digit-lead word is checked with `Char.is_digit`, and anything
  without a button's shape answers `None` and never joins the row.
- **The six presses** — `digit.press`, `mul.press`, `div.press`,
  `swap.walk`, `oct.press` (a Nat-fueled digit walk — no `U32`
  shrinks before the termination checker's eyes), `bksp.press` (two
  reversals; the `+` scrutinee of `bksp.fin` is lessons.md rule 2's
  witness). `press.step` dispatches one button, `press.all` folds a
  row — the statement's `[9][oct][bksp]` spellings.
- **The walk** (`part1`) — the reachable set grows one round per
  press budget: each round presses every display found so far and
  appends the answers to the set itself (`reach.rounds`), so after
  three rounds the list holds every display three presses reach —
  early displays re-pressed each round, duplicates and all, the
  price of never carrying two lists. Then `uniq.values` walks the
  displays into a bag that admits a value only when absent
  (`uniq.seen`/`uniq.add`), and a fold sums it. The statement's
  twenty-two sample values — including the `[bksp]`-on-`"0"` and
  `[1->9]`-on-`"9"` edges — are the gate's law.

What remains is part 2, whose statement unlocks once part 1's answer
is in.

## Time and memory, measured

The day as shipped — part 1's three-round walk plus the parts the
sample carries. Single runs beside the interpreted median of 3;
compiled row is the steady state after its one-off build warm-up
(d04's README pins that warm-up):

| run call | wall | peak memory |
|---|---|---|
| `bend d05/run.bend d05/input.txt` (interpreted) | 0.48 s | ~330 MB |
| `./d05/run d05/input.txt` (compiled) | ~10 ms | 1.3 MB |

The interpreted lane holds its ~117 MB print-only floor (d04's
measurement) plus the reachable list's growth — a thousand
duplicated entries by round three, each a cons of a short string —
and runs ~300% CPU while it walks (the runtime forks the bag looks;
d04 measured the same spread on its sequential walker). Re-take any
time:

```sh
/usr/bin/time -l bend d05/run.bend d05/input.txt
bend d05/run.bend -o d05/run && /usr/bin/time -l ./d05/run d05/input.txt
```

## Files

- `run.bend` — the parse, the six presses, part 1's walk; part 2
  lands here once its statement unlocks
- `LAWS.bend` / `PROOF.bend` — the gate: thirty-two laws over the
  statement's examples, the string model, and part 1
- `sample.txt` — the statement's six buttons (reachable sum 4268)

## Commands

```sh
bend d05/PROOF.bend                      # the day's gate: the thirty-two laws
bend d05/run.bend                        # the sample row (part 1: 4268)
bend d05/run.bend d05/input.txt          # the real input
```
