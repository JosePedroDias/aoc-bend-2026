# d10, parallel: a design note

*The history of part 2's search, in three designs: the scored draft
(deleted), the parallel forward BFS (this note's design - built,
measured, superseded), and the shipped A* (the last section, which
made the parallelism unnecessary by not visiting the states at all).
The measured numbers are from the runs noted beside them; anything
marked ESTIMATE is arithmetic, not measurement.*

## The baseline and its cost model

The first shipped part-2 search was a plain level-synchronous BFS over
joint states (one `Char` per robot, the state's key), single-core, all
linear walks, with the visited set a functional crit-bit tree
(`Set`). On the real input it walks roughly thirty million states,
peaks near 14 GB of resident memory, and finishes in the ten-to-twenty
minute range on one core - about 40M reductions per second.

Per state, the work divides roughly as:

| work | share | reads | writes |
|---|---|---|---|
| expansion: 4 letters x per-robot `step.at` | ~60% | walls (read-only), the state key | none |
| dedup + frontier bookkeeping | ~40% | visited set (read-write) | visited, next |

(The first draft also carried K=3 completion-profile scoring; the
retrospective in this note's last section shows it saved no states
and was deleted before the parallel rewrite.)

## The one rule that shapes everything

bend guide pitfalls, runtime rule 5: a fork reads its shared value twice, so
the shared value must be Data. Crit-bit Sets and Maps are Type-valued
and affine - one read each. They cannot fan out across sibling calls.
The first draft was deliberately free of forks for exactly this
reason.

## The trap: the obvious design is illegal (worth writing down)

The tempting sketch - "each branch checks the round-start snapshot of
the visited set and collects a delta; branches may duplicate states
but duplicates get filtered next round; merge deltas at round end" -
is wrong at its first step. A *snapshot* of a fifteen-million-key
crit-bit tree is still a Set: the second branch that tries to read it
finds it consumed. The affine rule does not distinguish fresh copies
from stale ones. (And rebuilding a snapshot per branch per round is
O(|V|) - a non-starter at 15M keys.) Any design where a branch
*consults* the global visited set is dead on this rule.

## The second design as built: chunk strings, four-way forks at both halves

*(Superseded by the A* in the resolution section below - kept because
it was built, measured, and the fork spelling it teaches is general.)*

The observation the build rests on: everything a state's expansion
needs is read-only except the visited set, and the visited set is only
needed *after* the candidates exist. So each round has two halves, and
both halves fork:

1. **The frontier lives as chunk strings.** The dedup's own emission
   builds them: each fresh key's chars and a `Chr{1}` separator consed
   onto the current string, every 1024th key closing it and starting
   another. Nothing ever converts between list and string - the
   expansion walks the string directly (chars collected until the
   separator, the key re-spelled with `String.from_list`, moved,
   consed onto the bag).
2. **Fork-parallel expansion (pure).** One chunk's four letters are
   a *parallel call* sharing the chunk string and the walls text as
   `+`-bound Data; each branch rebuilds its own walls set from the
   text once at entry (d04's shared-document pattern) and returns a
   bag of candidate keys. Returning is legal where sharing is not -
   results are joined, not read twice.
3. **Fork-parallel dedup (affine, no protocol).** The four bags are
   concatenated and routed by the key's first position code mod four:
   the visited set is split into four shards, each owned by one arm
   of a four-way parallel call. No snapshot problem exists - a key
   belongs to exactly one shard forever, so the shards never
   communicate, and correctness is exact sequential BFS: every
   candidate is checked against exactly the visited set it can
   duplicate. Fresh keys are emitted into the next round's chunk
   strings and goal-checked; the four found verdicts OR-fold at the
   join.

The region searches fork the same way - `answers` spells each
region's search and the rest as a parallel call, and the launch
seeds the start state through the first shard's out stream, so level
zero is the same machinery as every level after.

**The spelling is the whole trick.** A fork is only the parallel call
notation (`a b c d = f(0) f(1) f(2) f(3)`, the guide's Parallelism
section). The first splice of this design spelled every fork as a
tuple of calls and measured ONE core end to end - the runtime demands
a tuple's components one at a time. `bend guide pitfalls` (runtime rule 5) records the
probe that isolated it: on four equal 3.5 s spins, compiled, the
parallel call notation runs 3.9x wide while the tuple of the same
calls and sibling calls as joiner arguments both stay on one core
(d04's forked twin is the joiner shape, and its own compiled 98% cpu
at depth 12 agrees). The notation is also the scheduler's balance
promise: the four letters are equal by construction, and the shards
are near-equal because the first position's low bits spread.

Amdahl still applies inside a region: within a round the parallel
calls are independent, but the round's join and the chunk-string
rebuild are sequential glue.

## What the build dropped from the sketch

- **No fat-round gating.** The sketch sized K to the frontier and
  skipped forking skinny rounds; the build forks every chunk
  unconditionally (four letters, four shards, fixed 1024-key chunks).
  The walls rebuild is per letter-branch per chunk, not per round, so
  a deep region's long skinny rounds pay it 4x per chunk - the cost
  the region fork overlaps with the fat region's heavy levels.
- **No worker pool.** The fully sharded design - persistent workers
  owning hash-partitioned visited slices, `Chan` routing, a barrier
  per level - remains unbuilt. The four-shard dedup gets the same
  no-snapshot correctness without any protocol, because the routing
  is a pure function of the key.

## The resolution: A*, or don't visit the states at all

The parallel forward BFS ran ~80 minutes (measured: ~2.5 cores
average on the fat levels, one core on the deep tail, 19.8 GB peak)
before being killed - correct, but the wrong battle: no fork spelling
changes how many states the walk MUST visit, and level-synchronous
BFS visits every one of them.

The admissible bound was sitting in the structure all along. Each
robot is sealed in a tiny component with exactly one shelter; its
own BFS distance to that shelter (precomputed into one shared array,
a slice per robot) changes by at most one per broadcast instruction -
so a joint state's FARTHEST robot's own distance is a lower bound on
the instructions remaining. A* expands only states with g + h within
the answer: measured in Python on the real input, the dominant region
collapses from tens of millions of states to tens of thousands (same
answers region by region, cross-checked against forward BFS and a
bidirectional run). The bound also orders the queue for free - a step
raises g by one and moves h by at most one, so f never falls - which
turns the priority queue into a ring of THREE buckets (f, f+1, f+2).
The goal is caught at push time into a `best` field; pushes at or
past `best` are suppressed, which is both the pruning and the
termination (the ring empties once f catches up).

The shipped search (`run.bend`, `bc.*`) is that A*, one sequential
loop over leaves - at tens of thousands of states a region needs no
cores - with only the region-level parallel call kept. The compiled
real-input run: 2.3 seconds, 64 MB. The parallel machinery of this
note remains documented (and the fork-spelling lesson is general:
`bend guide pitfalls`, runtime rule 5), but the design it speeds up is gone from
the day.

## The retrospective that motivates all of this

The first draft carried the K=3 completion profiles - the "scored"
design chosen when the fork rule blocked my first backward search.
Two things became clear while it ran:

1. The profiles were never needed for correctness - plain forward BFS
   on the joint graph answers exactly, the answer being the goal
   state's BFS depth.
2. They do not even save work: the stop rule fires at `depth >= best`
   and `best` settles at the goal's own depth, so the scored walk
   expands the same levels plain forward does (measured in Python:
   2496 vs 2461 states on the sample's first region - a rounding
   error).

So the profile apparatus - ~1s per cell of proof-normalizer time - was
overhead, not optimization. The rewrite deleted it: the per-state cost
dropped to expansion plus dedup, the profile build vanished, and the
region laws still live with the run rather than the gate - now because
a region search's own reductions are more than the normalizer pays.

## Measurement

The gate cost of the A* rewrite: twenty laws, `bend d10/PROOF.bend`,
~10 s (was ~25 s with the scored draft's neighbors). The real-input
run, compiled (`./d10/run d10/input.txt`):

| variant | wall | peak RSS |
|---|---|---|
| scored draft (sequential, single-core) | ~20 min projected, killed | 14.2 GB at kill |
| forward BFS, tuple-of-calls splice | killed at 13:20, one core | 14.4 GB at kill |
| forward BFS, parallel calls (this note's design) | killed at ~80 min, ~2.5 cores avg | 19.8 GB peak |
| **A* (shipped)** | **2.3 s** | **64 MB** |

(The part-2 answers were verified against three independent Python
ground-truth runs - forward-only BFS, bidirectional, and A* - which
agree with the binary on the product; the product itself goes to the
submission box alone.)
