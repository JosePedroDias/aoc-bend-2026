# Lessons: runtime semantics, verified here

Rules learned the hard way in this repo, each one verified with a
program or a measurement before it moved here. They were prose comments
in the laws file while the drawing library had no falsifiable laws; they
moved to guide/ when the laws became real, so the laws file could hold
only what its proof gate can check. Read this before writing branchy or
recursive code.

1. **Bool.pick is lazy in its unchosen branch on the JS lane**
   (verified: a 20M-step Nat countdown sat in the unpicked branch and
   the call returned in 0.17s). Guarding an expensive call with a pick
   is safe there - but see rule 7 before trusting it on a native build.

2. Reuse comes from `+` on PARAMETERS. Matching a `+` parameter makes
   its pattern binders reusable: `def f(+depth: Nat, ...)` then
   `case 1n+p:` may use `p` in several recursive calls. A plain
   parameter's binder is affine (consumed more than once). A `+`
   parameter also survives being the scrutinee itself: match it, then
   read the original name again in the case body — `def
   bksp.fin(+t: String)` matching `t` and answering `String.reverse(t)`
   typechecks and runs. (Found while writing d05's [bksp]; the probe
   is reverted, the fact stays.)

3. `+` binders also work inside constructor patterns: `case Con{+c, t}:`
   when the field is read more than once. Do not put `+` through nested
   TUPLE patterns (the checker cannot infer the dependent hole - see
   guide/dos_and_donts.md don't 19).

4. Local imports need an alias: `import ./draw/draw.bend as D` - a bare
   `import ./file.bend` is a parse error. Defs then answer as
   `D.Draw.px`.

5. App takes both fields: `~App{view_lambda, tick}`, and tick's S
   argument is affine by App's type - keep it to one use per event
   (the tick in guide/examples/window_events.bend), and push any
   multi-use into a small helper def.

6. The checker fully evaluates erased/template arguments (~app lambdas):
   passing a big-scene lambda makes `bend --check-only` minutes-slow.
   Typecheck a scene as a plain def call instead when possible.

7. **Pick strictness differs by lane: the JS lane evaluates only the
   chosen branch, the native runtime evaluates BOTH eagerly.** Never put
   a recursive call or a division inside a pick branch - branch with a
   match instead (a small helper def taking the Bool as a parameter, or
   a verdict Data value computed by the caller and passed down, like
   FillV in draw/draw.bend). Picks are fine for arithmetic and tiny
   constructors. This one cost 172x on the native lane (4^8 evaluations
   per pixel); the bench that measured it is gone - the number stays.

8. pick(A, c, a, b) answers a when c is True - write the TRUE branch
   first. Listing "left" first for a "is x in the right half" test
   mirrored every drawing to 255-x (found via a two-pixel probe: the
   first pixel vanished; positions 20,21 showed up at 234,235). The
   law that now pins this is `pixel_lands_where_asked` in
   draw/LAWS.bend - the bug would have been a failing check instead of
   a debugging
   session.

9. Multi-scrutinee matches must scrutinize parameters in parameter
   order (match depth img v: works; match v depth img: is rejected).

10. `+x = expr` lets (also with `: T`) are legal in def bodies and in
    do-blocks (`+c : T <- ...`); use them for any local read twice.

11. **A function called per element must be a `~` template argument.**
    A closure is callable at most once and functions are `Type`, so no
    `+` exists for them: no runtime function value can survive a loop.
    A `~` argument is syntax, inlined at compile time, so it costs
    nothing at runtime and may be called as many times as the loop
    likes; a function called at most once may stay a runtime closure.
    Base's own `List.find` holds both in one def: `~f` for the
    per-element predicate, the `u => List.find(~A, ~f, t)` closure
    handed to `List.find.if` for the at-most-once rest. `bend guide`
    states each half (Templates, Closures) but never the join;
    `guide/examples/lists.bend` rolls the pair monomorphic.

12. **Only the special-form Array surface is callable: the
    `[v : T^d]` literal (`Array.new`), `Array.get`, `Array.set`.** The
    element-reading internals (`Array.get.at`, `Array.get.go`) are
    reference implementations for the checker; calling one from user
    code fails the *build* on both lanes — JS and native — with
    `an open Array element type`. The structure-only helpers still
    answer fine (`Array.size`, `Array.swap`, `Array.clone`). Read a
    cell with `Array.get` and let it walk the size itself.
    (Found while writing d03: a `get.at` fast path that threaded the
    array's own capacity through the loops died at build; the probes
    are gone, the fact stays.)

13. **A fork reads its shared value twice, so the shared value must be
    Data — and a fork is only the parallel call notation.** The shape
    of parallel divide-and-conquer is calls sharing `+`-bound input,
    and a value read twice needs `+`, which is Data-only (dos and
    don'ts 23). Arrays and affine lists are Types: they cannot fan
    out, and `Array.clone`'s (original, copy) pair does not help,
    since both children still need the value in the one body. The
    Data side can: thread the document string (`+s`) through the tree
    and let every branch rebuild its own array — the entry fee is one
    fill per leaf. But the sibling calls must be spelled with the
    parallel call notation (`a b = f(x) g(y)`, guide's Parallelism
    section): measured on bend 2.0.40 (guide/examples/forks.bend,
    four 3.5 s spins compiled), the notation runs 3.9x wide while a
    tuple of the same calls AND sibling calls as joiner arguments
    (d04's `range.join(range.tree(...), range.tree(...))`) both stay
    on one core — d04's own compiled numbers agree (98% cpu at fork
    depth 12; its "~300% cpu" was the interpreted sequential walker,
    interpreter overhead, not program forks). The fee is real
    regardless: deep forks pay their fills visibly while the scan
    they buy never grows. Forks pay where per-branch work dwarfs the
    rebuild; measure before forking (d04/README.md has the tables).

14. **Every `Array.get`/`Array.set` re-walks the whole tree.**
    `Array.get` sizes the array first, and `Array.size` walks and
    rebuilds every node — O(2^d) per call, set through the same door.
    d04's 128-cell scratch arrays never felt it; d05's first part-2
    sketch kept its flags in a depth-15 array (32768 cells) and the
    gate ran minutes without finishing. A keyed set over Data wants
    Base's `Set()` — a `Map<&2, Unit>` crit-bit tree over `String`
    keys, one path per look, `has` answering the set beside its
    verdict (`True` present — negate for fresh). (Found while writing
    d05's part 2; the flag-array probe is reverted, the fact stays.)

15. **An out-of-range `Array` index wraps silently — size the array,
    not the writes.** `Array.get.at` masks the index with the
    capacity minus one (`i and (n-1)`), so a set past the end lands
    on `i mod 2^d`, no error on either lane (probe: cell 5 read 7
    after a set at 69 on a 64-cell array). `[0 : U32^d]` holds exactly
    2^d cells (probe: `[0 : U32^6n]` sizes 64), and d04's
    `array.depth` answers the smallest such power of two (probe:
    `array.depth(70)` is 7). (Same probe session as rule 14.)

16. **`String.split` and `String.lines` recurse once per character —
    the parse ceiling is the text's length, not its line count.**
    Their recursive call is an argument of `String.split.fin`, so the
    result assembles on the way back and the machine stack holds one
    frame per char of the text. A grid manual of 15,867 bytes parses
    fine; one of 21,599 dies with `memory fault (machine stack
    overflow?)` (d06's first real-input run). The fix is a
    tail-recursive char walk: match `SNil`/`SCon`, cons the chars
    into a `List`, and at the separator turn the list around with
    `String.from_list` (its own depth is one line's length) — d06's
    `lines.of`. `String.trim`, `String.reverse` and `String.trim_start`
    are tail-recursive and safe. Keep `String.split` for words and
    lines well under ~10 KB. (Found while writing d06's parse; the
    probe text is gone, the fact stays.)

17. **The checker reduces no `F32` operation — a law over a float
    pipeline can never gate.** The proof normalizer stops at
    `F32.add`/`sub`/`mul`/`div`/`round` terms, so a `{==}` law whose
    observed side runs through a float cannot reduce to its literal
    and fails no matter how true it is at runtime (d07's first part-2
    gate: the cycle law's expected side stuck at
    `F32.div(2.0, F32.sub(0.0, 1.0))` while the observed side read
    `8`). Exact integer arithmetic is the only lane that gates:
    d07's elimination moved to 2^4 fixed point over `U32`, where
    every operation reduces and the arithmetic itself is law-pinned.
    (Found while gating d07's part 2; the float pipeline is gone,
    the fact stays.)

18. **The `U32` wrap is the sign — but a right shift must restore the
    wrap's weight by hand.** Mod 2^32 a high-bit value *is* its
    negative for `+`, `-` and `*` (part 1's `off.add` already leans
    on it), yet `U32.div` floors *unsigned*: halving a high-bit value
    silently drops 2^31, and a divide-by-16 drops 2^32 − 2^28. The
    arithmetic shift restores it — `(x div 2) + 2^31` once halved,
    the fold's scale-shift adding back `2^32 − 2^28` — and d07 pins
    both as laws (`p2_the_halving_respects_the_wrap`). The floor's
    error is silent and sign-shaped: a negative quotient shifts into
    a plausible-looking wrong value. (Found while writing d07's
    fixed-point elimination; the probe is gone, the fact stays.)

19. **A pattern binding that is never read is not an error — and that
    is where a sign can hide.** The checker accepts unused
    constructor fields, so `Off{k, nx, dx, ny, dy, r}` can bind the
    negation flags and drop them: d07's first part 2 built every
    offset row as `+dx, +dy` because `nx`/`ny` were never applied,
    and every synthetic law used positive offsets, so nothing caught
    it until the real input answered wrong. The fix is a law the bug
    cannot pass (`p2_a_negative_offset_solves_a`: a negative offset
    through the cycle — the solved negatives come back as the wrap,
    65534 is -2 in 2^16ths). Prefer a law that exercises the sign
    over a comment that promises it. (Found while debugging d07's
    part 2; the unsigned-offset build is gone, the fact stays.)
