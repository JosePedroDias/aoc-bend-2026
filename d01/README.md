# Dusty Shed - advent of code 2026, day 1, in bend

Container IDs, one per line.
- Part 1: the product of the three most common IDs;
- Part 2: the product of the three least frequent IDs that appear.

The pipeline is `run.bend`; its falsifiable claims - the phantom
line, the counts, the sort, the sample answers - are `LAWS.bend`
beside it, proven by `PROOF.bend`.

## Run calls

```bash
bend d01/PROOF.bend                      # the day's gate: the five laws
bend d01/run.bend                        # the sample (the default)
bend d01/run.bend d01/input.txt     # the real list
```

## Time and memory, measured

How: each run call wrapped in `/usr/bin/time -l` (macOS's `time -v`),
which reports the wall clock beside the process's peak resident memory;
the build time came from the shell's `time` around the compile call.

Peak memory is the whole process - for the interpreted
run that includes the bun runtime the interpreter lives in.

All numbers are the sample, one M-series laptop (macbook M2 Pro); your chip will differ.

| run call | wall | peak memory |
|---|---|---|
| `bend d01/run.bend` (interpreted) | 0.15 s | ~104 MB |
| `./d01/run` (compiled) | 0.47 s | 1.4 MB |

The compiled build takes ~0.8 s: the day imports no library,
so the emitted C is small and clang is quick with it.

At this size the interpreted run wins on wall clock - the compiled binary's startup
dominates a 21-line sample - and loses 74x on memory.
Real work flips the trade the other way; take new numbers before believing either direction.

Re-take the numbers any time:

```bash
/usr/bin/time -l bend d01/run.bend
bend d01/run.bend -o d01/run && /usr/bin/time -l ./d01/run
```
