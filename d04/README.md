# Perilous Pier

The full statement of [Advent of Code 2026, day 4](https://adventofcode.com/2026/day/4),
both parts, as published. Both sample documents are stored verbatim beside
this file: `sample.txt` for part 1's six barcodes, `sample_p2.txt` for part
2's 14-line document. Both parts' answers are pinned as laws in
`LAWS.bend` and checked by this folder's gate (`bend d04/PROOF.bend`).

## The story

The train stops at the North Pole container port; the Elves are looking
for a shipment of *parabolas*. The weather has thrown the port into
disarray and the container barcodes are too damaged to read: a list
(your puzzle input) has a barcode per line, over six colors — *red*
(`r`), *orange* (`o`), *yellow* (`y`), *green* (`g`), *blue* (`b`) and
*violet* (`v`) — with a `?` wherever a color is illegible.

The barcode printer charges per instruction, not per barcode: each
instruction is one color, and once you push print it repeats that list
until the barcode reaches the desired length, cutting off mid-repeat.
Its memory is cleared between barcodes, so instructions cannot be
reused. A barcode's cost is the shortest list that reproduces it.

## The rule both parts share

A list of length k reproduces a barcode iff every residue class mod k
holds at most one distinct known color. Three consequences worth
naming:

- **The list length need not divide the barcode length.** `vr` covers
  `?rv` (printing `vrv`), so `?rv` costs 2, not 3.
- **Wildcards never absorb a conflict, they just don't start one.**
  `o??v???y` refuses `k=1` even though no adjacent pair clashes: `o`
  and `v` both pin the single instruction, three wildcards between them
  or not. It costs 5.
- **The cost is at least the number of distinct known colors** — every
  instruction slot is one color.

## --- Part One ---

One barcode per line; the answer is the sum of every line's cost. The
statement's six barcodes:

```
rgbrgbrgbr      3   rgb
?rv             2   vr, cut off mid-repeat
o??v???y        5   ovyvo
??bg?v??        4   bvbg
??b?????        1   b
???             1   any
```

16 in total. Each line gets its own scratch array and an in-place pass
per candidate k: walking i = k..n-1, a wildcard cell takes its
predecessor's state forward and a known cell settles a wildcard
predecessor, so a mismatch with the cell k back is exactly a class
holding two different known colors. The per-line costs are independent
computations and the fold may walk them in any order the runtime likes.

The real input's total is the first line `bend d04/run.bend
d04/input.txt` prints. Per AoC etiquette (AGENTS.md) neither the input
nor either part's answer enters this repo — the statement samples
above, and the laws over them, are the committed record.

## --- Part Two ---

The document was never a list: it is **one barcode**, and the newlines
were a miscommunication. Remove them and find the shortest
instruction list over the whole thing at once. The
statement's 14-line document concatenates to 70 cells and answers 16,
witness `rrovbrgogryybvro`.

The mutating pass of part 1 cannot come: refilling per candidate is
O(N²). The candidate check becomes a **read-only class walk**: each
residue class carries its own `(verdict, settled color)` state — the
settled color playing the in-place propagation's role without the
mutation — a class fails its candidate on its first clash and the
later classes never run. There is no early stop between candidates;
measured, the input cannot feel one (bad candidates die in their first
class or two, so the whole scan from k = 1 up stays cheap).

The real input's cost is the same command's second line.

## The forked twin, measured

`part2.parallel` runs the same scan as a balanced fork over candidate
ranges (`range.tree`): two sibling subtrees per step, which the runtime
may run at once, each leaf filling its own copy of the barcode — an
affine array cannot branch, but the document string can
(bend guide pitfalls, runtime rule 5). `d04/bench.bend` races the walkers and
turns the depth knob: `2^depth` windows, one barcode fill per window.

Every row of the table below answers the same question — part 2's
answer on the real input — and every row printed the same number,
cross-checked across both walkers, both lanes and every depth: that
agreement is the drift check the bench exists for. The table itself
measures what the number costs to compute.

Both lanes against the real input, wall and peak memory, median of 3
(the slowest interpreted row measured once), all on bend 2.0.41;
`seq` is the shipped `part2`, each `depth` row the forked twin:

| lane | mode | wall | peak RSS |
|---|---|---|---|
| interpreted | `seq` | 0.14 s | ~136 MB |
| interpreted | depth 4 (16 windows) | 0.16 s | ~140 MB |
| interpreted | depth 8 (256) | 0.31 s | ~178 MB |
| interpreted | depth 12 (4096) | 2.7 s | ~221 MB |
| compiled | `seq` | 10 ms | 2.2 MB |
| compiled | depth 4 | 10 ms | 2.2 MB |
| compiled | depth 8 | 40 ms | 2.2 MB |
| compiled | depth 12 | 520 ms | 2.2 MB |

The verdict: **at this scale the fork has nothing to win.** Compiled,
both walkers finish inside process startup; the fork's entry fee — one
whole-barcode fill per window — is all it ever collects, and the fee
grows with the depth while the scan it buys never grows at all: 4096
windows cost half a second of refills compiled, five times that
interpreted. Memory tells the same story — on top of the interpreted
lane's ~24 MB floor (a print-only program; the next section pins it),
the fork holds tens of MB of per-window barcode copies (the runtime
reclaiming the finished windows' arrays) while the compiled lane never
leaves its 2.2 MB baseline. The runtime really does run sibling subtrees
concurrently — the interpreted lane runs ~330% cpu on the sequential
walker, and the compiled fork approaches a full core (96% cpu) only at
depth 12 — but that concurrency is spent rebuilding what the
sequential walker fills once. Forks pay where per-branch work dwarfs
the rebuild; measure before forking. The sequential walker ships.

## The floored twin, measured

`part2.floored` starts the same scan at a floor instead of k = 1.
Any instruction list that reproduces the document reproduces every
line — a line is a contiguous chunk of it, its residue classes mod k
sitting inside the document's — so cost(line) ≤ cost(document) for
every line, and the greatest per-line cost (`lines.max`, part 1's
own fold maxed instead of summed) is a floor no candidate can pass
below. The floor is free to compute: part 1's fold walks every
line's cost anyway.

Measured on the input, there is nothing to collect. Single runs put
the shipped scan at 0.19 s and the floored one at 0.16 s (interpreted
— the same startup-dominated band as the tables' 0.14–0.17 s medians
of 3), and the gap is the handful of candidate deaths the floor skips
minus the line-cost fold the floored run carries for it — the same
fold part 1 pays anyway: bad candidates die in their first class or
two, too cheap to feel in either direction. The shipped part 2 keeps
scanning from k = 1; the twin
stays as the lemma's witness, its soundness pinned by three laws —
the statement's dearest line costs six, the floored scan still
answers the statement's 16, and the floor may sit exactly on the
answer without skipping past it.

## Time and memory, measured

The day as shipped, apart from the experiment above: `run.bend`
answering the full input in one run — part 1's independent per-line
fold plus part 2's sequential walk, the strategy the verdict settled on.
All numbers on bend 2.0.41:

| run call | wall | peak memory |
|---|---|---|
| `bend d04/run.bend d04/input.txt` (interpreted) | 0.17 s | ~149 MB |
| `./d04/run d04/input.txt` (compiled) | ~20 ms | 3.3 MB |

(The compiled row's first-ever run after a build pays a one-off ~0.3 s
warm-up; the table is the steady state.)

(The interpreted row's memory wants its floor known: a bend program
that only prints already peaks at ~24 MB interpreted, so the bun
runtime is a sixth of the day's total — the rest is the two parts'
reduction graphs, arrays and strings.)

Re-take the numbers any time:

```sh
/usr/bin/time -l bend d04/run.bend d04/input.txt
bend d04/run.bend -o d04/run && /usr/bin/time -l ./d04/run d04/input.txt
```

## Files

- `run.bend` — both parts, part 2's forked and floored twins beside them
- `LAWS.bend` / `PROOF.bend` — the gate: twenty laws, both parts
- `sample.txt` — the statement's six barcodes (16)
- `sample_p2.txt` — the statement's 14-line document (16)
- `bench.bend` — the race: `seq` / `par` / a fork depth / both

## Commands

```sh
bend d04/PROOF.bend                      # the day's gate: the twenty laws
bend d04/run.bend                        # the part 1 sample (the default)
bend d04/run.bend d04/sample_p2.txt      # the part 2 sample
bend d04/run.bend d04/input.txt          # the real input, both parts
bend d04/run.bend -o d04/run && d04/run d04/input.txt

bend d04/bench.bend d04/input.txt        # both walkers, answers side by side
bend d04/bench.bend d04/input.txt seq    # the shipped walker alone
bend d04/bench.bend d04/input.txt 6      # the fork at depth 6
bend d04/bench.bend -o d04/bench && d04/bench d04/input.txt 8
```
