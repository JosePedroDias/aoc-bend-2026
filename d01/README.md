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

All numbers are the sample, one M-series laptop (macbook M2 Pro),
measured on bend 2.0.41; your chip will differ.

| run call | wall | peak memory |
|---|---|---|
| `bend d01/run.bend` (interpreted) | 0.11 s | ~89 MB |
| `./d01/run` (compiled, first run after the build) | 0.46 s | 1.7 MB |
| `./d01/run` (compiled, steady state) | 0.01 s | 1.7 MB |

The compiled build takes ~1.2 s: the day imports no library,
so the emitted C is small and clang is quick with it.

The binary's first run after the build pays a one-off ~0.45 s warm-up
(d04's README pins it); after that a 21-line sample answers in 0.01 s
against the interpreter's 0.11 s, at ~50x less memory (1.7 MB against
~89 MB). Real work only widens the gap; take new numbers before
believing either direction.

Re-take the numbers any time:

```bash
/usr/bin/time -l bend d01/run.bend
bend d01/run.bend -o d01/run && /usr/bin/time -l ./d01/run
```
