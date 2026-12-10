- I have installed bend into `~/.bend`
- You can make it executable in the fish shell by running: `fish_add_path $HOME/.bend/bin`

When using Bend:
- run `bend guide` to learn it
- keep runtime rules in `guide/lessons.md`, and the library's
  falsifiable laws in `draw/LAWS.bend`
- run the gate of every folder you touched before committing:
  `bend d01/PROOF.bend`, `bend draw/PROOF.bend` (helpers.bend is
  checked through any day's gate)
- keep each gate under about a minute: a PROOF.bend that runs longer
  stops being a gate. Check a heavy end-to-end answer with the day's
  run on the statement sample instead (`bend dNN/run.bend`, the
  statement's own number), and gate a fast, effectful subset of laws
  (d05 set the pattern: its part-2 closure law moved to the run)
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

The `guide/` folder is this repo's verified reference library — prefer its
patterns over inventing new I/O shapes:

- `guide/io_cheatsheet.md` — every IO binding with a runnable example; the
  helper kit (`hok`/`htry`/`hgive`/`hfinish`) that makes handle effects usable
  in do-blocks; a gotchas list. Read before writing any I/O.
- `guide/dos_and_donts.md` — construct combinations that work and that the
  checker rejects, quoted with its real error messages.
- `guide/lessons.md` — runtime semantics verified in this repo: pick
  strictness differs by lane (the 172x story), `+` reuse, scrutinee
  order, checker blind spots. Read before writing branchy or recursive
  code; the falsifiable laws live in `draw/LAWS.bend`.
- `guide/examples/` — runnable programs, each executed or typechecked with the
  installed bend:
  - `aoc_template.bend` — the puzzle-day loop the way the days run it
    (sample-first: `sample.txt` by default, the real input as an argument,
    empty lines dropped); start each day from this.
  - `io_basics.bend` — console, env, time, random, and stdin (open
    `/dev/stdin` once, early).
  - `lists.bend` — the argmax trio (entry point, comparator, loop — d02's
    pick, distilled) and find/remove/map/fold over one bag, beside Base's
    own `List.find`/`List.show`/`List.sort`/`List.foldl` calls.
  - `strings.bend` — string iteration as the SNil/SCon walk (count,
    collect), with `String.to_list`/`from_list` as the bridge to the
    whole List kit; and Base's own string kit rolled as runnable
    checks — split/trim, take/drop/get, the searches, the case pair,
    append/repeat/join, the number bridge `U32.read`/`U32.show` with
    the Char kit, and `Set` (the string-keyed crit-bit tree d05's
    closure lives on).
  - `files.bend` — every `File.*` effect plus the helper kit.
  - `concurrency.bend` — `IO.fork`/`join`/`spawn`/`within` and `Chan.*`.
  - `forks.bend` — the three fork spellings measured (parallel call
    notation vs. tuple vs. joiner args): only the parallel call
    notation actually runs wide, on the compiled lane; the numbers are
    in the header and in lessons.md rule 13.
  - `process.bend` — `Process.run`, `IO.args_bytes`, `IO.pass`, `IO.pure`.
  - `network.bend` — a TCP echo server/client and UDP self-ping covering every
    `TCP.*`/`UDP.*` binding.
  - `audio_and_app.bend` — `Audio.*` (a silent device on the JS lane) and
    `App.play` driving an app headlessly on a list of event frames.
  - `window_demo.bend`, `window_animate.bend` — windows need a native build
    (`bend x.bend -o x`); contents are pure `Image` quadtrees swapped per
    frame — there are no draw calls.
  - `window_events.bend` — window event IO: every `Event` constructor with
    its own branch (key presses, typed text, pointer buttons, motion,
    scrolls, focus, `Close`) in one native window.
  - `sample.txt` — sample input for `aoc_template.bend`.
- `guide/zed_highlight.md` — how Bend 2 highlighting is installed in Zed (a
  dev extension; the store's "Bend" is the old language — do not install it).
- `guide/index.md`, `guide/effects.md`, `guide/shaders.md` — the official
  texts, also printed by `bend guide`, `bend guide effects`, `bend guide
  shaders`.
