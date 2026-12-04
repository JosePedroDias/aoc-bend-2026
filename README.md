# advent of code 2026 in bend

Trying to exercise and eventually learn some [Bend 2](https://bend-lang.com/).

It is unlikely that I'll be able to do the full advent and I'm unsure how many
day's solutions I'll submitted unassisted by AI (I'll report in a section below).
May still be still useful to see how human-readable solutions are,
which proofs can be set in place and the overall performance of bend.

Besides the solutions for the days I manage to exercise, there are also related proofs.  
I prepared an abstract set of drawing tools I expect to need to understand future problems.

## Structure

- `d01/`, `d02/`, ... - one folder per day. `run.bend` reads
  `sample.txt` by default and takes the puzzle input as an argument;
  the actual inputs `input.txt` are yours and gitignored - drop them in beside the
  samples. A day can keep its claims as laws beside it, proven by its
  own gate.
- `intros/` - one entry per day, `dNN.md`: the puzzle with the story's
  prose boiled off - rules, both parts, a worked example verified against
  the day's laws - so the challenge can be re-coded without re-reading
  the original.
- `draw/` - the drawing library and its exercisers. `draw/draw.bend` is
  a pure 2D library over Base's `Image` quadtree: every primitive is an
  `Image -> Image` function, no effects. May present on a window and/or save to PPM file. Super crude, without antialiasing. In OSX, bundled `sips` utility can convert PPMs to PNGs: `sips -s format png input.ppm --out output.png`
- `guide/` - content to help me study bend in practice - the language
  itself, not the puzzles; nothing in it is AoC-specific. The IO
  cheatsheet, dos and don'ts with the checker's real error messages,
  runtime lessons, and runnable examples in `guide/examples/`, each
  executed or typechecked with the installed bend.
- `helpers.bend` - common functions I'll use on multiple days.

## Status

- d01 - the agent did this all this day, unfortunately.
- d02 - this time i was able to create 90% of part 1's type and functions, with some back and forth. part 2 was fully AI authored.
- d03 - did the analysis, which to be fair is pretty simple today. the code is all AI today.
- d04 - the analysis was mine for part 1 (the shortest repeating
  instruction list per line); the agent filled in the subtleties and wrote
  all the code. part 2 was agent-only, including the parallel-vs-sequential
  experiment we asked for (the fork loses; the numbers are in d04/README.md).

## Commands

```sh
bend d01/PROOF.bend                  # day 1's own gate
#... (per day)
bend draw/PROOF.bend                 # the drawing library's gate

bend d01/run.bend                    # run the daily sample interpreted (via bun)
bend d01/run.bend d01/input.txt      # pass the actual challenge interpreted
bend d01/run.bend -o d01/run         # compile solution to C
d01/run                              # run the daily sample in C
d01/run d01/input.txt                # run the actual challenge in C
#... (per day)
```
