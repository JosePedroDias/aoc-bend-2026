# Bend Dos and Don'ts

What worked and what fought back while building `guide/io_cheatsheet.md`.
Every entry below came out of writing and running the example programs in
`guide/examples/` — checker errors and runtime surprises alike; the quoted
messages are real output, not paraphrases. The IO reference itself is
`guide/io_cheatsheet.md`.

## Dos — combinations that work well

### 1. Thread affine handles by re-binding the same name

Every effect on a handle consumes it and answers a fresh one beside its
result. Re-binding keeps a do-block flat instead of inventing `f2`, `f3`, …:

```python
    f : File <- IO.try(File, File.open("note.txt", "r"))
    got : File & U32 <- htry(File, U32, File.size(f))
    f : File = hgive(File, U32, got)
    got : File & String <- htry(File, String, File.read(f, 4096))
    text : String <- hfinish(String, got)
```

### 2. Put branching in small helper defs that take the value as a parameter

This is Base's own house style (`IO.pass`, `IO.join.go`, `U32.read.if`).
Since matches cannot live inside do-blocks (see don't 1), the shape of every
fallible effect is: bind the answer, hand it to a helper that matches on its
parameter:

```python
def recv_or(got: Maybe<&1, U32>) -> IO(U32):
  match got:
    case Some{value}:
      IO.pure(U32, value)
    case None{}:
      IO.die(U32, 1, "channel closed without a value")
```

Keep the generic kit (`hok`/`htry`/`hgive`/`hfinish`, cheat sheet section 2) in
one place and derive one-off helpers from it; `guide/examples/network.bend`
shows `tsnd`/`bsnd` built exactly this way for the send-shaped errors.

### 3. Reuse one `got` binder for pair after pair

The type changes from line to line; the name doesn't have to. A whole
do-block can pass its intermediate pairs through one `got`, rebound with a
new annotation each time — `guide/examples/network.bend` rebinds `got`
eight times in a single main.

### 4. Nest patterns as deep as you like, in a single match

Because every match must head its own def, one deep pattern beats a chain of
shallow ones. All of these are verified:

```python
    case (f, Done{SNil{}}):          # pair + Result + empty String
    case (s, Fail{((code, msg), rest)}):   # error pair inside Fail
    case Done{(status, (out, err))}: # triple inside Done
    case SCon{'[', t}:               # a Char literal inside a String's head
    case SCon{'o', SCon{'c', SCon{'t', SCon{']', SNil{}}}}}:
                                     # a whole word, literals all the way down
```

Char literals nest inside constructor patterns like any literal — a
word's whole shape can match in one pattern. d05's button words parse
that way: `[oct]` and `[bksp]` in `btn.first`, `[A->B]` in
`btn.digit.go`.

### 5. Match several scrutinees at once, comma-separated

`match a b:` needs one pattern per scrutinee, separated by commas — handy for
fuel loops that also inspect a pair:

```python
def count_lines(fuel: Nat, got: File & String, acc: Nat) -> IO(Nat):
  match fuel got:
    case 0n, (f, line):
      do IO<Nat>:
        File.close(f)
        return acc
    case 1n+p, (f, SNil{}):
      do IO<Nat>:
        File.close(f)
        return acc
    case 1n+p, (f, SCon{h, t}):
      do IO<Nat>:
        got2 : File & String <- htry(File, String, File.read_line(f, 65536))
        count_lines(p, got2, (acc + 1n : Nat))
```

### 6. Match a field bound by a case pattern

A nested `match` heads a case body just fine — case-pattern fields count as
scrutinees, unlike let-bound locals (don't 3):

```python
def describe(got: Maybe<&2, Maybe<&2, U32>>) -> String:
  match got:
    case Some{inner}:
      match inner:            # fine: inner is bound by the case pattern
        case Some{v}:
          "inner " ++ U32.show(v)
        case None{}:
          "inner none"
    case None{}:
      "outer none"
```

### 7. Put the shrinking argument first in recursive defs

The termination check reads a recursive call's arguments left to right: each
must be passed unchanged until one shrinks; **everything after the shrinking
argument is free**. So declare the list/fuel first, the handle later:

```python
def write_all(texts: List<&2, String>, f: File) -> IO(Unit):
  match texts:
    case Nil{}:
      File.close(f)
    case Con{h, t}:
      do IO<Unit>:
        got : File & Unit <- htry(File, Unit, File.write(f, h))
        write_all(t, hgive(File, Unit, got))   # t shrinks; the wrapped f is free
```

With the handle first, this same call is rejected (don't 8).

### 8. Bound world-driven loops with Nat fuel

Reading until EOF or serving forever has no structural argument that
shrinks, so count down a `Nat` and match `0n` / `1n+p`. Consume one `p` per
effect that waits on the world (see `count_lines` above, or
`guide/examples/files.bend`).

### 9. Bind Data values with `+` in do-blocks when you need them twice

Channels are `Data`, handles are `Type`. To touch one channel from several
effects, bind it once as reusable:

```python
    +c : Chan(U32) <- Chan.new(U32, 4)
    r : Result<&1, &1, U32, Unit> <- Chan.send(U32, c, 10)
    m : Maybe<&1, U32> <- Chan.recv(U32, c)
```

### 10. Pass inline do-blocks as arguments

A `do IO<T>:` block is a term, and composes where an `IO(T)` value goes:

```python
    c : Chan(String) <- IO.fork(String, do IO<String>:
      IO.sleep(20)
      return "worked in background")
```

### 11. Destructure with lets in plain def bodies

`(a, b) = pair` is fine in a def, lambda or case body — Base itself does
`((t1b, t2b), r) = rr` (`String.cmp.rec`) and `App{view, tick} = app`
(`App.fold`). It is only do-blocks that refuse it (don't 5).

### 12. Typecheck a shape without running it

A file with no `main` only checks, printing `ALL PROOFS CHECK` when clean.
Faster than a run, and nothing opens a window or a socket while you iterate
on annotations.

### 13. Pass a template's quantity with `~`

A def generic over its quantity receives it like any other template
argument, tilde included. Base's `List.show` is `(~a: Quant, ~A: Kind(a),
~f: A -> String, xs: List<a, A>)`, so the reusable-bag call is:

```python
    shown : String = List.show(~&2, ~Fruit, ~fruit.show, bag)
```

The `~&2` spelling had no call site anywhere in the installation — only
base.bend's own signature; `guide/examples/lists.bend` is its
verification.

## Don'ts — constructs that fight each other

### 1. Don't put a `match` inside a do-block

> a term (a match heads a def body, not a term)

A do-block's statements are only `x : T <- m`, `x : T = v`, a bare step and
`return v`. Route the value through a helper def (dos 2, 6).

### 2. Don't head a lambda with a `match`

Both `f = x => match x: …` and `(x => match x: …)(m)` are rejected:

> 'x' can't be matched in this position (it is matched after a local
> statement or after a match on a later binder, it was already matched, or it
> is a def)

If the continuation needs branching, make it a named helper def and pass it
to `IO.bind` — which is exactly how `IO.fork.go` and `IO.within` are written
in Base.

### 3. Don't match on a let-bound local

> a parameter or field scrutinee (a match cannot scrutinize a local binder:
> give it its own def)

The scrutinee must be a parameter or a field bound by a case pattern — not a
variable introduced by `x : T = v` in the same body. Give the matching its
own def with the value as a parameter.

### 4. Don't match on a computed value

> a parameter or field scrutinee (a match cannot scrutinize a computed
> value: give it its own def)

`match String.length("ab"):` is refused. Pass the value to a helper first —
which pairs naturally with do-blocks, where you cannot `match` at all.

### 5. Don't destructure in do-blocks

Neither the bind nor the let form accepts a pattern there:

> expected 'def', 'type' or 'law' — observed ':'          (bind pattern)
> a do-block let with its type (write "x : T = ...")      (let pattern)

Bind the pair under a plain name and split it once in a helper (`hok`,
`hgive`, …). Don't reach for `Pair.fst` **and** `Pair.snd` on the same pair:
an affine value used twice is

> expected : n — observed : n (consumed more than once)

### 6. Don't end a do-block with a bind

The block's last statement must be a term (a step, a call, or `return v`); a
trailing `x : T <- m` leaves the desugared continuation empty and the parser
demands a term where the next `def` begins. Close with `return v` or with
the last action itself:

```python
    got : Audio & U32 <- Audio.write(a, [0.0, 0.25])
    wrote(got)                 # the action as the final term, not a bind
```

### 7. Don't call a def written below, and don't write mutual recursion

> a def whose body is implemented before the def is used (defs are checked
> in file order, and an unfilled law has none)

`count_lines` calling a helper defined under it, and two helpers calling each
other in a cycle, both fail. Either order the defs so every call points up,
or fuse the cycle into one def with a mode argument — or, when the cycle only
exists to unwrap a value between steps, pass the value **into** the next call
as an argument (dos 5 and 7 show both). Base itself escapes the order rule by
declaring `law` headers up front (`law U32.read.go` before `def
U32.read.if`); reach for that only if you mean to write a law anyway.

### 8. Don't wrap the argument that must stay "unchanged"

> a call smaller than write_all(f, h <> t) (arguments are read left to right:
> each passed unchanged until one shrinks)

The checker reads recursive call arguments literally: `write_all(hgive(File,
Unit, got), t)` hides the shrinking `t` behind a computed first argument.
Reorder the parameters so the list comes first (do 7), or rebind in two
statements before the call.

### 9. Don't write operators without their `(: T)`

> a type for this operator (write (a - b : Nat))

And inside call arguments the annotation needs its own parentheses —
`Nat.show(t1 - t0 : Nat)` is a parse error; write `Nat.show((t1 - t0 : Nat))`.

### 10. Don't mix `1` with `Nat`, and don't write hex

> a numeric literal (NUMBER is U32, NUMBER n is Nat)

`acc + 1` on a `Nat` accumulator fails — it is `acc + 1n`. And `0x3366FF` is
not a literal at all: write `3368703`.

### 11. Don't name constructor fields, and don't forget the braces

Constructor literals and patterns are **positional**; field names belong to
`type` declarations only. `Key{code: 65, down: True{}}` is a parse error —
write `Key{65, True{}}`. A constructor pattern always needs braces, even when
you ignore the field:

> a braced constructor pattern (Fail is a constructor: write Fail{}, or
> rename the binder)

`case (w, Fail):` → `case (w, Fail{err}):`.

### 12. Don't juxtapose multi-scrutinee patterns

`case 0n (f, line):` is refused:

> expected 2 patterns (one per scrutinee)

One pattern per scrutinee, comma-separated: `case 0n, (f, line):` (do 5).

### 13. Don't drop the quantity argument

> expected : Quant — observed : Data

Quantities are not inferred at call sites: `List.length(String, xs)` fails;
write `List.length(&1, String, xs)`. The common ones: `IO.args()` answers an
affine list (`&1`), `String.split` and `String.lines` reusable ones (`&2`).

### 14. Don't apply `IO.try`/`htry` to a payload-carrying error

`IO.try` and the `hok`/`htry` kit are for errno-shaped errors
(`Result<&1,&1, U32 & String, A>`). The send family answers something else —
the error carries the **unsent payload** (`TCP.send*`), the **datagram**
(`UDP.send*_to`) or the **value** (`Chan.send`) — so unwrapping with `IO.try`
is a type error, not a runtime one. Write a hand-rolled matcher (`tsnd`,
`bsnd` in `guide/examples/network.bend`, `send_ok` in `concurrency.bend`).

### 15. Don't pass an action where its result is expected (or the reverse)

The do-block sugar hides the difference, so this one bites at the helper
boundary:

> expected : Result<&1, &1, U32, Unit>
> observed : @-R:Type -> @k:(@_:Result<…> -> IO.OP<R>) -> IO.OP<R>

That `@-R:Type -> @k:…` shape **is** an `IO(A)` printed in its raw form: you
handed `send_ok(Chan.send(U32, c, 10))` an action where the pure `Result`
was expected. Bind first (`r : Result<…> <- Chan.send(U32, c, 10)`), then
unwrap `r` — or make the helper take the action and `IO.bind` inside it
(`htry`, `tsnd`, `bsnd`).

### 16. Don't assume field order in an answer

`UDP.recv_from` answers `(host, port, data)` — the **sender's** address, data
last — which the signature `String & U32 & String` does not reveal. The
nested-tuple pattern in the C source settles it: `io_tup(host, io_tup(port,
data))`. Destructuring in the wrong order still typechecks, because `String`
meets `String` and `U32` meets `U32` at each position — it just swaps the
fields, so a print shows the host where you expected the datagram. When a
signature is ambiguous, read the docs or the effect source first.

### 17. Don't take `Ready` from a `try_*` as "data arrived"

`TCP.try_recv` is `Ready` also when the peer has closed and the answer inside
is `None{}` — EOF does not wait. After a `Ready`, look inside before
concluding anything about bytes.

### 18. Don't re-open `/dev/stdin` per line on a terminal

Each `File.open("/dev/stdin", "r")` can lose input still buffered at the
moment of the open — observed on a pty, on both lanes, while pipes and
`< file` redirects re-open safely. Open once, early, before printing any
prompt, and read every line from that one handle (cheat sheet, section 3).

### 19. Don't put `+` binders in a nested tuple pattern

A `+` binder in a plain **pair** pattern is fine — `case (w, +on):` works.
Through a nested tuple it is not: the checker cannot infer the dependent
hole the `&`-sugar creates, and reports an error that points, misleadingly,
into base.bend's own `Pair` definition:

> expected : an annotated term (cannot infer)
> observed : \_ => U32
> Location: … `def Pair(-A: Type, -B: Type) -> Type: Sigma<&1, &1, A, _ => B>`

`case (+a, +b, +c):` and `case (a, (b, +c)):` both fail this way; `case
(+a, +b):` passes. When a field would be read twice, restructure to read it
once — or destructure in stages, so every match sees a plain pair:

```python
def inner(a: U32, rest: U32 & U32) -> U32:
  match rest:
    case (+b, +c):        # a plain pair again: + works
      (a + b + c : U32)

def outer(t: U32 & U32 & U32) -> U32:
  match t:
    case (a, rest):        # affine binders nest at any depth
      inner(a, rest)
```

(Found while writing `d01/run.bend`; the staged shape above is verified.)

### 20. Don't pass a reusable list to `List.map`

`List.map(~A: Type, ~B: Type, ~f: A -> B, xs: List<A>)` is typed over
affine lists — `List<A>` is short for `List<&1, A>`, and `Type` is
`Kind(&1)` — and the checker does not weaken a reusable list to an
affine one:

> expected : List<&1, Fruit>
> observed : List<&2, Fruit>

For a `List<&2, T>` bag, roll a monomorphic map (`names.of` in
`guide/examples/lists.bend`) or use the quant-parametric family
(`List.show(~&2, ~T, ~f, xs)`).

(Found while writing `guide/examples/lists.bend`; the probe is reverted,
the fact stays.)

### 21. Don't destructure a computed value with a let

`(a, b) = pair` in a def body works only when the right side is a
**name** — a parameter or an already-bound variable. Point it at a call
and don't 4's own message comes back, because the let is a match under
the hood:

> a parameter or field scrutinee (a match cannot scrutinize a computed
> value: give it its own def)

```python
def corners.sum(a: Array<U32>, i: U32) -> ...:
  (a1, tl) = Array.get(U32, a, i)   # refused: the right side is a call
```

Route the pair through a helper def that takes it as a parameter (do 2,
d01's got-pair shape: `histogram.got`), or hand it on unchanged as an
argument. Base's `((t1b, t2b), r) = rr` destructures a *parameter*, which
is why it passes. (Found while writing d03's `corners.sum`; the probe is
reverted, the fact stays.)

### 22. Don't pass a def with `+` parameters as a `~` function argument

A `~f` annotation spells its argument types as arrows, and a reusable
arrow argument has no spelling. `U32 -> +U32 -> U32` reads the `+` as
the datatype-quantity marker:

> expected : a quantified datatype after + (+D<..> sets D's leading
> quantities to &2)

and a named binder `(+x: U32)` reaches for dependent types:

> expected : a bound variable

The def you are passing *has* a type with those quantities (the checker
prints it as `@+width:U32` in the mismatch), but the annotation cannot
write them. Base's own `~f` callbacks (`List.foldl`'s `~f: B -> A -> B`)
all take plain arguments. When the only def that fits carries `+`
parameters, drop the indirection: two small twin defs beat a type the
checker cannot spell. (Found while wiring d03's part 2 counter — one
`count.squares(~walk, ...)` became `count.axis` and `count.spans`; the
probe is reverted, the fact stays.)

### 23. Don't put `+` on a `Type`-typed binder

A `+` binder promises many reads, and only `Data` survives them.
Arrays, handles and every other `Type` stay affine-only, so a reusable
local holding one is refused:

> expected : Data
> observed : Type
> Note: +kept can be used many times, so its type must be Data.

```python
def pass.second(av: Array<U32> & U32, ...):
  match av:
    case (a, +cp):
      +kept : Array<U32> = Array.set(U32, ...)   # refused: Array is a Type
```

The fix is to let the structure say it: an array each scope reads once
wants a plain let (`kept : Array<U32> = ...`), and only a many-read
`Data` value wants the `+` — d01's `+v` beside the histogram is a U32,
and the `+cp` in the pattern above passes for the same reason.
(Found while writing d04's `pass.second`; the plain-let shape is
verified there.)

The same rule bites one level up: a `+` binder over an **affine list**
is refused the same way, because `List<&1, _>` is a Type — only a
reusable `List<&2, _>` is Data (verified both ways in d04: `+bs :
List<&2, String>` in its part 1 passes, `+args : List<String>` in its
bench main is refused with the message above). For the affine args list
the fix is not `+` at all: walk it once, by pattern, and take both
pieces from the single traversal (`inputs.of` in d04/bench.bend).
(Found while writing d04's bench.)
