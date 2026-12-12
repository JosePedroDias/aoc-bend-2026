# Foggy Forest

The full statement of [Advent of Code 2026, day 3](https://adventofcode.com/2026/day/3),
both parts, as published. Every example map below is stored verbatim beside
this file: `sample*.txt` for the part 1 maps, `sample*_p2.txt` for the part 2
maps — each file named `sample<answer><letter>` after the count it proves.
Both parts' counts are pinned as laws in `LAWS.bend` and checked by this
folder's gate (`bend d03/PROOF.bend`).

## The story

The train comes to a stop in a large, misty forest. The Elves are here for
*petrichor*, and they need the highest quality petrichor possible. The best
petrichor comes from natural forests, but the Elves are having trouble
remembering whether this part of the forest is
[natural](https://en.wikipedia.org/wiki/Old-growth_forest) or
[artificial](https://en.wikipedia.org/wiki/Tree_plantation).

The local [afforestation](https://en.wikipedia.org/wiki/Afforestation)
protocols call for trees in artificial forests to be somewhat evenly spaced,
causing them to sometimes appear in predictable arrangements. Even if the
forest has been left unattended for a while, these predictable arrangements
can sometimes still be detected.

That's where you come in. The Elves hand you a map of all of the trees in the
area (your puzzle input).

The map is a grid where each position either contains a tree (`#`) or just
ground (`.`). Your job is to count the number of times that four trees occur
exactly at the four corners of a grid-aligned
[square](https://en.wikipedia.org/wiki/Square).

## --- Part One ---

For example, each of these small maps contains one square:

```
#...#
.....
.....
.....
#...#
```

```
.#..#
.....
.....
.#..#
.....
```

```
.....
.....
.##..
.##..
.....
```

```
#.###
.##.#
##.##
.#.#.
.##.#
```

These maps each contain two squares:

```
#..#
.##.
.##.
#..#
```

```
#...#
.....
..#.#
.....
#.#.#
```

```
#...#..
.......
..#...#
.......
#...#..
.......
..#...#
```

```
.##..
.##.#
.....
#.##.
..##.
```

This map contains `5` squares (four small and one large):

```
#.#.#
.....
#.#.#
.....
#.#.#
```

This map contains `30` squares:

```
#####
#####
#####
#####
#####
```

Analyze your map of all the trees in the area. *How many squares does the
map contain?*

## --- Part Two ---

As you're finishing your analysis, one of the Elves points out that the local
afforestation protocols don't actually require that the trees be planted in a
grid-aligned way. The resulting squares might be rotated!

Your job is once again to count squares, but now, you'll need to include
squares at any rotation. For example, these maps each contain one square:

```
#...#
.....
.....
.....
#...#
```

```
.#...
....#
.....
#....
...#.
```

```
..#..
.....
#...#
.....
..#..
```

```
....#..
.......
#......
.......
......#
.......
..#....
```

These maps each contain 6 squares (four small squares, a medium square, and a
large square):

```
#..#..#
.......
.......
#..#..#
.......
.......
#..#..#
```

```
..#....
....#..
.#....#
...#...
#....#.
..#....
....#..
```

This map contains 5 squares:

```
#.###
.##.#
##.##
.#.#.
.##.#
```

This map contains 196 squares:

```
#######
#######
#######
#######
#######
#######
#######
```

Analyze your map again. Allowing for rotated squares, how many squares does
the map contain?

## The sample corpus

Part 1 — every map from the statement above, answer in the name:

| file            | map  | squares |
|-----------------|------|---------|
| `sample1a.txt`  | 5×5  | 1       |
| `sample1b.txt`  | 5×5  | 1       |
| `sample1c.txt`  | 5×5  | 1       |
| `sample1d.txt`  | 5×5  | 1       |
| `sample2a.txt`  | 4×4  | 2       |
| `sample2b.txt`  | 5×5  | 2       |
| `sample2c.txt`  | 7×7  | 2       |
| `sample2d.txt`  | 5×5  | 2       |
| `sample5.txt`    | 5×5  | 5       |
| `sample30.txt`  | 5×5  | 30      |

Part 2 — same scheme, `_p2` suffix. Note the overlaps with part 1's corpus:
the first map is the same map as `sample1a.txt` (still one square), and
`sample5_p2.txt` is the same map as `sample1d.txt` — one square when only
grid-aligned squares count, five once rotations do.

| file                | map  | squares |
|---------------------|------|---------|
| `sample1a_p2.txt`   | 5×5  | 1       |
| `sample1b_p2.txt`   | 5×5  | 1       |
| `sample1c_p2.txt`   | 5×5  | 1       |
| `sample1d_p2.txt`   | 7×7  | 1       |
| `sample6a_p2.txt`   | 7×7  | 6       |
| `sample6b_p2.txt`   | 7×7  | 6       |
| `sample5_p2.txt`    | 5×5  | 5       |
| `sample196_p2.txt`  | 7×7  | 196     |

## Run calls

```bash
bend d03/PROOF.bend                      # the day's gate: the twenty laws
bend d03/run.bend                        # the sample (the default)
bend d03/run.bend d03/input.txt          # the real map
bend d03/viz.bend                        # the two span sheets, viz1 and viz2
```

## Time and memory, measured

How: each run call wrapped in `/usr/bin/time -l` (macOS's `time -v`),
which reports the wall clock beside the process's peak resident memory;
the build time came from the shell's `time` around the compile call.

Peak memory is the whole process - for the interpreted
run that includes the bun runtime the interpreter lives in.

All numbers are the real input (a 141×141 map), one M-series laptop
(macbook M2 Pro), measured on bend 2.0.41; your chip will differ.
(The compiled rows are the steady state; the first-ever run after a
build pays a one-off ~0.7 s warm-up, d04's README pins it.)

| run call | wall | peak memory |
|---|---|---|
| `bend d03/run.bend d03/input.txt` (interpreted) | 1.59 s | ~120 MB |
| `./d03/run d03/input.txt` (compiled) | 0.40 s | 2.0 MB |

The compiled build takes ~0.5 s.

Day 3's work is real at last: part 2's walk tests ~33M candidate squares,
four reads each, so the wall clock is earned and not startup - the
compiled binary wins on both time (4x) and memory (60x), day 2's
trade with the volume turned up.

The picture maker (`d03/viz.bend`) draws each part as a contact
sheet instead of one overloaded board: one panel per span, the board's
trees dimmed, that span's squares ringed and their corner trees marked
in the span's one hue, captioned `S<span> N<count>` with the span in
its own color. The caption counts sum to the part's answer, and each
panel doubles as the legend of its own hue. The canvas scales to the
map - 20-pixel cells on a 7×7 sample, 2-3 on the real one - so the
sample corpus reads as easily as the real input. It is the heavier
program: the same walks plus ~185 board repaints and ~1.4M stamps and
fills into the image quadtrees.

| run call | wall | peak memory |
|---|---|---|
| `bend d03/viz.bend` (interpreted) | 7.5 s | ~1.0 GB |
| `./d03/viz` (compiled) | 2.8 s | ~55 MB |

Re-take the numbers any time:

```bash
/usr/bin/time -l bend d03/run.bend d03/input.txt
bend d03/run.bend -o d03/run && /usr/bin/time -l ./d03/run d03/input.txt
/usr/bin/time -l bend d03/viz.bend
```
