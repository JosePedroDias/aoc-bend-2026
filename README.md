# advent of code 2026 in bend

The spine of this repo is the puzzles:
each day is solved in Bend 2 under the repo's proof gate,
and each day picks the Data its access pattern wants.

## The pieces

- `d01/`, `d02/`, ... - one folder per day. `run.bend` reads
  `sample.txt` by default and takes the puzzle input as an argument;
  the inputs are yours and gitignored - drop them in beside the
  samples. A day can keep its claims as laws beside it, proven by its
  own gate - `d01` does. Start a day from
  `guide/examples/aoc_template.bend`.
- `draw/` - the drawing library and its exercisers. `draw/draw.bend` is
  a pure 2D library over Base's `Image` quadtree: every primitive is an
  `Image -> Image` function, no effects, so it runs on every lane, and
  the window and PPM demos just look at the values it builds. One idea -
  polygons: even-odd fill and width-weighing stroke over point lists,
  the circle as a generated polygon, text as stroke-segment glyphs,
  pixel set/read as the atoms. Its claims are its own, one folder down:
  `draw/LAWS.bend`, proven by `draw/PROOF.bend`. Beside it: five one-
  primitive demos written through one shared PPM shell, and all_demos,
  the native window shell that steps through every scene on a key
  press (`draw/README.md` has the commands).
- `guide/` - the verified reference library: the IO cheatsheet,
  do/don't combinations with the checker's real messages, runnable
  examples, and `lessons.md`, the runtime semantics learned the hard
  way (the 172x pick-strictness story lives there).
- `helpers.bend` - the linear-handle kit (`hok`/`htry`/`hgive`/
  `hfinish`) that makes file-like effects usable in do-blocks.

## Status

- d01 - done, both parts. Dusty Shed, the opener, as a pipeline: keep
  the real lines (the trailing newline's empty one would count as a
  phantom id 0), one Array counter per id (IDs stay under 1024; Base's
  Map is string-keyed), collect the nonzero slots as (id, count)
  tallies, sort by count - the first three are the least common, the
  last three the most - and multiply each three. Sample: 186276 /
  193050; the run defaults to the sample until the real list is
  wanted.

## Commands

```sh
bend d01/PROOF.bend                  # day 1's own gate
bend draw/PROOF.bend                 # the drawing library's gate

bend d01/run.bend
bend d01/run.bend d01/input.txt
bend d01/run.bend -o d01/run
d01/run
d01/run d01/input.txt
```
