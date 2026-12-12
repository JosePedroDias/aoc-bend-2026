# Fulminating Farmland - advent of code 2026, day 2, in bend

Waypoints in a repeating `roygbv` cycle; a program is a string of colors.
- Part 1: the distance travelled reaching for each waypoint color in
  program order, starting in red (a reached color is a full round);
- Part 2: the same bag of colors rearranged, so every step spends the
  furthest remaining color from where the robot stands.

The pipeline is `run.bend`; its falsifiable claims - the cycle, the
walk, the full round, the Elves' picks, the sample answers - are
`LAWS.bend` beside it, proven by `PROOF.bend`.

## Run calls

```bash
bend d02/PROOF.bend                      # the day's gate
bend d02/run.bend                        # the sample (the default)
bend d02/run.bend d02/input.txt     # the real program
```

## Time and memory, measured

How: each run call wrapped in `/usr/bin/time -l` (macOS's `time -v`),
which reports the wall clock beside the process's peak resident memory.

Peak memory is the whole process - for the interpreted
run that includes the bun runtime the interpreter lives in.

All numbers are the real input (~1000 colors), one M-series laptop
(macbook M2 Pro), measured on bend 2.0.41; your chip will differ.
(The compiled row is the steady state; its first-ever run after a
build pays a one-off ~0.4 s warm-up, d04's README pins it.)

| run call | wall | peak memory |
|---|---|---|
| `bend d02/run.bend d02/input.txt` (interpreted) | 0.20 s | ~121 MB |
| `./d02/run d02/input.txt` (compiled) | 0.03 s | 1.6 MB |

Unlike day 1's sample, the work is real here: part 2 picks the
furthest of the remaining colors at every step, so the walk rescans
the bag per instruction and the wall clock is earned, not startup -
the compiled binary wins on both time (7x) and memory (75x).

Re-take the numbers any time:

```bash
/usr/bin/time -l bend d02/run.bend d02/input.txt
bend d02/run.bend -o d02/run && /usr/bin/time -l ./d02/run d02/input.txt
```