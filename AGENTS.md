- I have installed bend into `~/.bend`
- You can make it executable in the fish shell by running: `fish_add_path $HOME/.bend/bin`

When using Bend:
- run `bend guide` to learn it
- the reference notes this project contributed upstream are the repo's
  guides now: `bend guide io` (every IO binding with runnable recipes,
  the result-shape table, the `(handle & Result)` helper kit, the
  stdin recipe) and `bend guide pitfalls` (the checker's refusals with
  its real messages, and the runtime rules measured here: pick
  strictness per lane, the fork spelling, Array re-walks,
  String.split's stack ceiling, F32 gating). They live in
  bendlang/bend (PR #2400) — until that ships, read them in the PR or
  in `~/Personal/bend/guide/`. `guide/zed_highlight.md` stays local
  (Zed setup, no upstream counterpart).
- keep the library's falsifiable laws in `draw/LAWS.bend`
- run the gate of every folder you touched before committing:
  `bend d01/PROOF.bend`, `bend draw/PROOF.bend`, `bend lib/PROOF.bend`
  (helpers.bend is checked through any day's gate; each lib module
  through lib's own gate and through every day that imports it)
- keep each gate under about a minute: a PROOF.bend that runs longer
  stops being a gate. Check a heavy end-to-end answer with the day's
  run on the statement sample instead (`bend dNN/run.bend`, the
  statement's own number), and gate a fast, effectful subset of laws
  (d05 set the pattern: its part-2 closure law moved to the run)
- a d*/viz.bend needs no PROOF — testing it against the statement
  sample is its whole check. After touching run.bend, run each touched
  day's viz once on its sample (d03's default is the real input, so
  pass a sample file)
- parallelize the code whenever possible

Puzzle privacy (AoC etiquette, learned the hard way on d04):
- the real puzzle input and either part's answer to it never enter a
  committed file — not in code comments, day READMEs, intros or laws.
  `d*/input.txt` stays gitignored, the answers go to the submission box
  alone, and input-derived facts (line counts, total lengths, cell
  totals) count as the input. Only the published statement samples —
  the `sample*.txt` files and laws over their literal strings — may be
  committed. Timings measured on the input are fine: they identify
  nothing.

The `guide/` folder keeps only what has no upstream counterpart:
`guide/zed_highlight.md` — how Bend 2 highlighting is installed in Zed
(a dev extension; the store's "Bend" is the old language — do not
install it).
