# Bend IO Cheat Sheet

Every effect in Base's `IO`, `Chan`, `Process`, `File`, `TCP`, `UDP`, `Socket`,
`Listener`, `Window`, `Audio` and `App` namespaces, with a runnable example of
each. The examples here were executed or typechecked with this exact bend
version; the full programs behind them live in `guide/examples/`.

- `bend x.bend` runs `main` on the **JS lane** (bun): sequential, one thread,
  `Audio` is a silent device, `Window.open` always fails (build natively).
- `bend x.bend -o x && ./x` runs **natively**: real threads, real windows
  (verified on this Mac).
- A file with **no `main`** typechecks only — handy to check a shape without
  running it.
- `ALL PROOFS CHECK` is the success banner; `SOME PROOFS FAIL` precedes an
  error.
- `bend guide` prints the language tour (kept here as `guide/index.md`);
  `guide/effects.md` covers *writing your own* effects (C/JS internals).
- `guide/dos_and_donts.md` collects the construct combinations that work
  well and the ones that fight back, with the checker's real messages.

Snippets below assume they sit inside `def main() -> IO(Unit):` with its
`do IO<Unit>:` block, `import Base`, and the helper kit of section 2 in scope.

## 1. do-blocks in one minute

```python
import Base

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print("a Unit step needs no bind")
    user : String <- IO.try(String, IO.get_env("USER"))  # <- binds an effect's answer
    tag : String = "a pure let"                          # = binds a pure value
    IO.print("hi " ++ user ++ ", " ++ tag)
```

A do-block has exactly four statement forms — `x : T <- effect`, `x : T = value`,
a bare Unit step, and `return v`. Nothing else:

- **No `match` inside a do-block** ("a match heads a def body, not a term").
  Put branching in a small helper def and call it.
- **No destructuring lets**: `(f, r) = pair` is refused; a let must be
  `name : T = value`. Same for binds: bind the pair, then split it in a helper.
- **The last statement must be a term** (a step, a call, or `return`), never a
  bind.
- Re-binding the same name is fine and idiomatic: each effect hands its handle
  back, and you thread it under the same name.

## 2. The helper kit (copy this once)

Handles (`File`, `Socket`, `Listener`, `Window`, `Audio`) are affine and opaque:
every effect on one answers the handle back **beside** its result, so most
effects give you an `(H & Result)` pair. `IO.try` only unwraps a bare
`IO(Result<..>)`, so pairs need a few tiny helpers. This kit is in
`guide/examples/files.bend` and used everywhere below:

```python
# split (H & Result) and die on the error
def hok(-H: Type, -A: Type, got: H & Result<&1, &1, U32 & String, A>) -> IO(H & A):
  match got:
    case (h, Done{value}):
      IO.pure(H & A, (h, value))
    case (h, Fail{(code, message)}):
      IO.die(H & A, code, message)

# run a handle effect, unwrap its Result in one step
def htry(-H: Type, -A: Type, act: IO(H & Result<&1, &1, U32 & String, A>)) -> IO(H & A):
  IO.bind(H & Result<&1, &1, U32 & String, A>, H & A, act, hok(H, A))

# take the handle out of an (H & A) pair, drop the payload
def hgive(-H: Type, -A: Type, got: H & A) -> H:
  match got:
    case (h, value):
      h

# close the file, hand back its payload
def hfinish(-A: Type, got: File & A) -> IO(A):
  match got:
    case (f, value):
      do IO<A>:
        File.close(f)
        return value
```

Usage patterns:

```python
    f : File <- IO.try(File, File.open("note.txt", "r"))       # bare Result: IO.try
    got : File & String <- htry(File, String, File.read(f, 64))  # pair: htry
    f : File = hgive(File, String, got)                         # keep the handle
    text : String <- hfinish(String, got)                        # or close + take
```

Why not `Pair.fst` + `Pair.snd`? The pair is affine; two calls would use it
twice. A helper def splits it in one `match`.

### The result shapes (this is the real cheat)

| Family | Answers | Unwrap with |
| --- | --- | --- |
| `IO.get_env`, `IO.random_u32`, `File.*`, `TCP.listen/connect/recv*`, `UDP.bind/recv*`, `Window.open/fullscreen`, `Audio.open`, `Process.run` | `Result<&1,&1, U32 & String, A>` (errno & message) | `IO.try(A, act)` when bare, `htry(H, A, act)` when beside a handle |
| `TCP.send*`, `UDP.send*_to` | `Result` whose **error carries the unsent payload** | hand-rolled (see `tsnd`/`bsnd` in `network.bend`) |
| `Chan.send` | `Result<&1,&1, A, Unit>`: `Fail` hands the **value** back | hand-rolled |
| `Chan.recv`, `TCP.recv` | `Maybe`: `None{}` = closed / peer finished | hand-rolled |
| every `try_*` | `Poll`: `Ready{x}` or `Wait{rest}` after `ms` | hand-rolled |
| `Audio.write`, `Window.frame/set_title/grab`, `Chan.close`, `IO.print` | no `Result` at all | just use the answer |

## 3. Console, environment, time

```python
def IO.print(text: String) -> IO(Unit)    # stdout WITH a trailing "\n"
def IO.write(text: String) -> IO(Unit)    # stdout, nothing added
def IO.print_err(text: String) -> IO(Unit) # stderr WITH "\n"
def IO.get_env(name: String) -> IO(Result<&1,&1,U32 & String, String>)
def IO.args() -> IO(List<String>)         # argv[0] = the program, then its args
def IO.args_bytes() -> IO(List<List<&2,U32>>)  # raw bytes, no UTF-8 decoding
def IO.random_u32() -> IO(Result<&1,&1,U32 & String, U32>)
def IO.now() -> IO(Nat)                    # ms, monotonic; only differences mean anything
def IO.sleep(ms: U32) -> IO(Unit)
def IO.thread_count() -> IO(U32)           # 1 on the JS lane
```

```python
    IO.write("no newline, ")
    IO.write("same line")
    IO.print("")                        # ends the line above
    user : String <- IO.try(String, IO.get_env("USER"))
    args : List<String> <- IO.args()    # ["prog", "arg1", ..] (+RTS.. -RTS removed)
    t0 : Nat <- IO.now()
    IO.sleep(50)
    t1 : Nat <- IO.now()
    IO.print("slept about " ++ Nat.show((t1 - t0 : Nat)) ++ " ms")
    r : U32 <- IO.try(U32, IO.random_u32())
    IO.print("d20 says: " ++ U32.show((U32.mod(r, 20) + 1 : U32)))
```

`bend prog.bend one two` makes `IO.args()` answer `["prog.bend", "one", "two"]`.

### Reading a line from stdin

Base has no dedicated stdin effect: open `/dev/stdin` as a `File` and read a
line from it. The read parks until Enter; a pipe answers each line as it
comes. The line keeps its `"\n"` (strip it with `String.trim_end`); `""`
answers once stdin ends, and a last line without its `"\n"` still arrives
before the `""`.

Open the handle **once, early, before printing any prompt**, and read more
lines from the same handle: on a real terminal, input buffered before the
`open` can be lost (observed on both lanes on a pty), while a parked read
picks up everything typed after it.

```python
def main() -> IO(Unit):
  do IO<Unit>:
    stdin : File <- IO.try(File, File.open("/dev/stdin", "r"))
    IO.print("type a line and press Enter:")
    got : File & String <- htry(File, String, File.read_line(stdin, 1024))
    line : String <- hfinish(String, got)    # close stdin, take the line
    IO.print("you typed: " ++ String.trim_end(line))
```

For several lines, thread the handle with `hgive` between reads and close at
the end — the shape of `count_lines` in `guide/examples/files.bend`, minus the
fuel (a pipe's end answers `""`). Re-opening `/dev/stdin` per line instead
also works, but only for pipes and `< file` redirects, not on a terminal.
Demo: `guide/examples/io_basics.bend`; try `echo "piped" | bend io_basics.bend`.



## 4. Ending the run, and the IO primitives

```python
def IO.pure(-A: Type, x: A) -> IO(A)     # lift a pure value
def IO.bind(-A: Type, -B: Type, m: IO(A), f: A -> IO(B)) -> IO(B)  # do desugars to this
def IO.pass(-A: Type, r: Result<&1,&1,U32 & String, A>) -> IO(A)   # unwrap a pure Result
def IO.try(-A: Type, act: IO(Result<&1,&1,U32 & String, A>)) -> IO(A)  # unwrap or die
def IO.die(-A: Type, code: U32, msg: String) -> IO(A)   # prints msg, exits with code
def IO.exit(code: U32) -> IO(Unit)                       # exits silently with code
```

```python
    r : Result<&1, &1, U32 & String, String> <- IO.get_env("HOME")
    home : String <- IO.pass(String, r)   # same as IO.try on the action
    tag : String <- IO.pure(String, "no effect")
    IO.exit(0)
```

`IO.die` prints its message to the run's output and exits with `code` (verified:
`IO.die(Unit, 3, "something went wrong")` prints the message, exit status 3).
A `Fail` that reaches `IO.try`/`hok` does the same with the effect's errno
message, e.g. `No such file or directory`.

## 5. Concurrency: fork, join, channels

One event loop interleaves everything, Node-style: each computation runs its
pure code up to its next effect, then steps aside while it waits.

```python
def IO.spawn(-A: Type, act: IO(A)) -> IO(Unit)       # run in background, drop the result
def IO.fork(-A: Type, act: IO(A)) -> IO(Chan(A))     # run in background, result via channel
def IO.join(-A: Type, +chan: Chan(A)) -> IO(A)       # recv + close; dies if closed empty
def IO.within(-A: Type, ms: U32, act: IO(A)) -> IO(Maybe<&1, A>)  # race act vs deadline

def Chan.new(-A: Type, room: U32) -> IO(Chan(A))
def Chan.send(-A: Type, chan: Chan(A), value: A) -> IO(Result<&1,&1, A, Unit>)
def Chan.recv(-A: Type, chan: Chan(A)) -> IO(Maybe<&1, A>)
def Chan.try_send(-A: Type, chan: Chan(A), value: A, ms: U32) -> IO(Poll<&1,&1, Result<&1,&1,A,Unit>, A>)
def Chan.try_recv(-A: Type, chan: Chan(A), ms: U32) -> IO(Poll<&1,&1, Maybe<&1,A>, Unit>)
def Chan.close(-A: Type, chan: Chan(A)) -> IO(Unit)
```

```python
    # fork + join: the channel arrives already; join waits for the value
    c : Chan(String) <- IO.fork(String, do IO<String>:
      IO.sleep(20)
      return "worked in background")
    IO.print("fork started")
    msg : String <- IO.join(String, c)

    # channels are Data: bind with + to reuse one across several effects
    +c : Chan(U32) <- Chan.new(U32, 4)
    r : Result<&1, &1, U32, Unit> <- Chan.send(U32, c, 10)  # Fail{value} = closed, value back
    m : Maybe<&1, U32> <- Chan.recv(U32, c)                 # None{} = closed and drained
    got : Poll<&1, &1, Maybe<&1, U32>, Unit> <- Chan.try_recv(U32, c, 0)  # Wait: empty
    Chan.close(U32, c)

    # within: Some if act answers within ms; the loser is NOT cancelled
    got : Maybe<&1, String> <- IO.within(String, 5, do IO<String>:
      IO.sleep(200)
      return "late")

    # spawn: fire and forget
    _ : Unit <- IO.spawn(String, do IO<String>:
      IO.sleep(5)
      return "ignored")
```

`Chan` is `Data`, so a `+`-bound channel can be shared; handles are `Type` and
never copied. Underneath `IO.fork` are `IO.spawn` + `Chan.new(1)` (see
`IO.fork.go` in Base). Verified in `guide/examples/concurrency.bend`.

## 6. Processes

```python
def Process.run(program: String, args: List<String>, input: String,
  max_output: U32, timeout_ms: U32) ->
  IO(Result<&1, &1, U32 & String, U32 & (String & String)>)
```

No shell: `program` with literal `args`. Answers `Done{(status, (stdout, stderr))}`
even when the exit status is nonzero; start failure, timeout, or stdout+stderr
over `max_output` bytes answer `Fail`. Both limits must be positive.

```python
    r : Result<&1, &1, U32 & String, U32 & (String & String)> <-
      Process.run("/bin/echo", ["from the child"], "", 4096, 5000)
    # split in a helper: case Done{(status, (out, err))}: ...
```

## 7. Files

Modes: `"r"` read, `"r+"` read+write (no create/truncate), `"w"` create or
truncate, `"a"` append or create, `"x"` create exclusively.

```python
def File.open(path: String, mode: String) -> IO(Result<&1,&1,U32 & String, File>)
def File.open_bytes(path: List<&2, U32>, mode: String) -> IO(Result<&1,&1,U32 & String, File>)
def File.read(file: File, max: U32) -> IO(File & Result<&1,&1,U32 & String, String>)
def File.read_line(file: File, max: U32) -> IO(File & Result<&1,&1,U32 & String, String>)
def File.read_bytes(file: File, max: U32) -> IO(File & Result<&1,&1,U32 & String, List<&2,U32>>)
def File.read_at(file: File, offset: U32, max: U32) -> IO(File & Result<&1,&1,U32 & String, List<&2,U32>>)
def File.size(file: File) -> IO(File & Result<&1,&1,U32 & String, U32>)
def File.write(file: File, data: String) -> IO(File & Result<&1,&1,U32 & String, Unit>)
def File.write_bytes(file: File, data: List<&2, U32>) -> IO(File & Result<&1,&1,U32 & String, Unit>)
def File.write_at(file: File, offset: U32, data: List<&2, U32>) -> IO(File & Result<&1,&1,U32 & String, Unit>)
def File.close(file: File) -> IO(Unit)
```

```python
    # write
    f : File <- IO.try(File, File.open("note.txt", "w"))
    got : File & Unit <- htry(File, Unit, File.write(f, "line one\n"))
    f : File = hgive(File, Unit, got)                  # thread the handle on
    got : File & Unit <- htry(File, Unit, File.write(f, "line two"))
    File.close(hgive(File, Unit, got))

    # read the whole file (short read at EOF is fine)
    f : File <- IO.try(File, File.open("note.txt", "r"))
    got : File & String <- htry(File, String, File.read(f, 4096))
    text : String <- hfinish(String, got)

    # read_line: each line WITH its "\n"; "" once the file ends
    f : File <- IO.try(File, File.open("note.txt", "r"))
    got : File & String <- htry(File, String, File.read_line(f, 65536))
```

- `File.read_line` on a terminal or pipe answers each line as it comes; loop
  until `""` with **Nat fuel** bounding the loop (termination needs a shrinking
  argument — see `count_lines` in `guide/examples/files.bend`).
- `_bytes`/`_at` variants move raw bytes 0..255, one `List` cell each; a value
  past 255 fails with `EINVAL`. Base has no `String.to_bytes`; build one with
  `Char.to_u32` (see `to_bytes`/`from_bytes` in `files.bend`).
- `File.write_at` does not move the position; it fails `EINVAL` on an append
  handle or a byte past 255.

## 8. TCP

Hosts are IPv4 literals: `"127.0.0.1"` (this machine), `"0.0.0.0"` (all
interfaces). A port above 65535 fails `EINVAL`.

```python
def TCP.listen(host: String, port: U32) -> IO(Result<&1,&1,U32 & String, Listener>)
def TCP.accept(listener: Listener) -> IO(Listener & Result<&1,&1,U32 & String, Socket>)
def TCP.try_accept(listener: Listener, ms: U32) -> IO(Listener & Poll<&1,&1, Result<&1,&1,U32 & String, Socket>, Unit>)
def TCP.connect(host: String, port: U32) -> IO(Result<&1,&1,U32 & String, Socket>)
def TCP.send(sock: Socket, data: String) -> IO(Socket & Result<&1,&1,(U32 & String) & List<&2,U32>, Unit>)
def TCP.try_send(sock: Socket, data: String, ms: U32) -> IO(Socket & Poll<&1,&1, Result<&1,&1,(U32 & String) & List<&2,U32>, Unit>, List<&2,U32>>)
def TCP.send_bytes(sock: Socket, data: List<&2, U32>) -> IO(Socket & Result<&1,&1,(U32 & String) & List<&2,U32>, Unit>)
def TCP.try_send_bytes(sock: Socket, data: List<&2, U32>, ms: U32) -> IO(Socket & Poll<&1,&1, Result<&1,&1,(U32 & String) & List<&2,U32>, Unit>, List<&2,U32>>)
def TCP.recv(sock: Socket, max: U32) -> IO(Socket & Result<&1,&1,U32 & String, Maybe<&1, String>>)
def TCP.try_recv(sock: Socket, max: U32, ms: U32) -> IO(Socket & Poll<&1,&1, Result<&1,&1,U32 & String, Maybe<&1,String>>, Unit>)
def TCP.recv_bytes(sock: Socket, max: U32) -> IO(Socket & Result<&1,&1,U32 & String, Maybe<&1, List<&2,U32>>>)
def TCP.try_recv_bytes(sock: Socket, max: U32, ms: U32) -> IO(Socket & Poll<&1,&1, Result<&1,&1,U32 & String, Maybe<&1,List<&2,U32>>>, Unit>)
def Socket.close(socket: Socket) -> IO(Unit)
def Listener.close(listener: Listener) -> IO(Unit)
```

```python
    l : Listener <- IO.try(Listener, TCP.listen("127.0.0.1", 8121))
    c : Chan(String) <- IO.fork(String, serve(l))    # a forked echo server
    s : Socket <- IO.try(Socket, TCP.connect("127.0.0.1", 8121))
    # NOTE: send's error carries the unsent bytes — IO.try/htry do not apply.
    # Use the tsnd helper from guide/examples/network.bend:
    got : Socket & Unit <- tsnd(TCP.send(s, "ping\n"))
    got : Socket & Maybe<&1, String> <- htry(Socket, Maybe<&1, String>, TCP.recv(s, 1024))
```

- `TCP.recv` answers `Some{data}`, or `None{}` once the peer sent everything
  (it may still read). `max` of 0 fails `EINVAL`.
- A failed or timed-out send hands back the **exact unsent bytes**: the kernel
  may stop inside UTF-8; resume with `send_bytes`.
- `TCP.accept` parks until a connection arrives (backlog-friendly); the
  `try_*` twins answer `Poll` instead. After the peer closed, a `try_recv`
  is `Ready` at once (EOF does not wait).
- A complete echo server + client: `guide/examples/network.bend`.

## 9. UDP

```python
def UDP.bind(host: String, port: U32) -> IO(Result<&1,&1,U32 & String, Socket>)
def UDP.send_to(sock: Socket, host: String, port: U32, data: String) -> IO(Socket & Result<&1,&1,(U32 & String) & String, Unit>)
def UDP.try_send_to(sock: Socket, host: String, port: U32, data: String, ms: U32) -> IO(Socket & Poll<&1,&1, Result<&1,&1,(U32 & String) & String, Unit>, String>)
def UDP.send_bytes_to(sock: Socket, host: String, port: U32, data: List<&2, U32>) -> IO(Socket & Result<&1,&1,(U32 & String) & List<&2,U32>, Unit>)
def UDP.try_send_bytes_to(sock: Socket, host: String, port: U32, data: List<&2, U32>, ms: U32) -> IO(Socket & Poll<&1,&1, Result<&1,&1,(U32 & String) & List<&2,U32>, Unit>, List<&2,U32>>)
def UDP.recv_from(sock: Socket, max: U32) -> IO(Socket & Result<&1,&1,U32 & String, String & U32 & String>)
def UDP.try_recv_from(sock: Socket, max: U32, ms: U32) -> IO(Socket & Poll<&1,&1, Result<&1,&1,U32 & String, String & U32 & String>, Unit>)
def UDP.recv_bytes_from(sock: Socket, max: U32) -> IO(Socket & Result<&1,&1,U32 & String, String & U32 & List<&2,U32>>)
def UDP.try_recv_bytes_from(sock: Socket, max: U32, ms: U32) -> IO(Socket & Poll<&1,&1, Result<&1,&1,U32 & String, String & U32 & List<&2,U32>>, Unit>)
```

```python
    # one socket can ping itself
    u : Socket <- IO.try(Socket, UDP.bind("127.0.0.1", 8122))
    got : Socket & Unit <- bsnd(String, UDP.send_to(u, "127.0.0.1", 8122, "udp-ping"))
    u : Socket = hgive(Socket, Unit, got)
    # recv_from answers (host, port, data) OF THE SENDER:
    got : Socket & (String & U32 & String) <- htry(Socket, String & U32 & String, UDP.recv_from(u, 1024))
```

A datagram goes whole or not at all; a failed send hands it back. UDP has no
end, so there is no `None{}` — a datagram may even be empty. The triple's
order is **host, port, data** (learned the hard way; the C side builds
`io_tup(host, io_tup(port, data))`).

## 10. Windows (native lane only)

On the JS lane `Window.open` always fails:

```
Window.open: no display (build a native binary with bend <file> -o <out> and run it from a desktop session)
```

(exit code 45 on macOS, 95 elsewhere). Build with `bend x.bend -o x` and run
the binary from a desktop session instead.

```python
def Window.open(title: String, width: U32, height: U32) -> IO(Result<&1,&1,U32 & String, Window>)
def Window.frame(window: Window, image: Image) -> IO(Window & Image & List<Event>)
def Window.set_title(window: Window, title: String) -> IO(Window)
def Window.grab(window: Window, on: Bool) -> IO(Window)
def Window.fullscreen(window: Window, on: Bool) -> IO(Window & Result<&1,&1,U32 & String, Unit>)
def Window.close(window: Window) -> IO(Unit)
```

```python
    w : Window <- IO.try(Window, Window.open("demo", 256, 256))
    w : Window <- Window.set_title(w, "renamed")
    # draw a frame; parks until the next frame, then reports its events
    got : Window & Image & List<Event> <- Window.frame(w, Pix{3368703})  # no hex literals!
    w : Window <- after_frame(got)   # a helper that splits the triple
    Window.close(w)
```

- **There are no draw calls**: the window's contents are the `Image` handed
  to `Window.frame`. Frames are pure values — `Pix{color}` paints a whole
  square, `Qua{tl, tr, bl, br}` splits it in four — so changing what is on
  screen means building a fresh quadtree each frame (recursively, in parallel
  if you like) and swapping it in; `set_title`/`grab`/`fullscreen` only touch
  the window chrome.
- `Window.frame` hands back the window, the image you passed, and the events of
  the frame — split the triple in one helper `match case (w, img, events):`.
- `Window.grab` hides and holds the cursor; while grabbed the mouse comes as
  `Look{dx, dy}` deltas; focus loss releases it.
- `Window.fullscreen` is asynchronous and may fail `ENOTSUP`/`EAGAIN`; it
  still hands the window back.
- Verified natively (`guide/examples/window_demo.bend` opened and closed a
  window; `window_animate.bend` animates a checkerboard with pure images);
  `set_title`/`grab`/`fullscreen` typechecked in the same run.

## 11. Audio

```python
def Audio.open(rate: U32) -> IO(Result<&1,&1,U32 & String, Audio>)   # 8000..192000
def Audio.write(audio: Audio, samples: List<&2, F32>) -> IO(Audio & U32)
def Audio.close(audio: Audio) -> IO(Unit)
```

```python
    a : Audio <- IO.try(Audio, Audio.open(48000))
    got : Audio & U32 <- Audio.write(a, [0.0, 0.25, 0.5, 0.75])
    # split in a helper; on the JS lane the device is silent (drains by clock)
```

On the JS lane `Audio.open` always succeeds with a **silent device** (four F32s
came back as a count of 2 — stereo frames). Verified in
`guide/examples/audio_and_app.bend`.

## 12. Apps (window loop, or headless)

```python
type App<-S: Type> is Type:
  App{view: S -> Pair(S, Image), tick: List<Event> -> S -> IO(Maybe<S>)}

def App.run(~S: Type, ~app: App<S>, title: String, width: U32, height: U32, state: S) -> IO(Unit)
def App.play(~S: Type, ~app: App<S>, frames: List<List<Event>>, state: S) -> IO(Maybe<&1, S>)
```

`App.run` opens a window and calls `view` then `tick` per frame until `tick`
answers `None{}` (it loops on `4294967295n` fuel). `view` must hand the state
back beside the image. `App.play` drives the same app **headlessly** on a list
of event frames — great for testing logic without a display (JS lane included).

```python
# every event brightens the state; Close quits. Event literals are positional.
def tick(events: List<Event>, color: U32) -> IO(Maybe<U32>):
  match events:
    case Nil{}:
      IO.pure(Maybe<U32>, Some{color})
    case Con{Close{}, rest}:
      IO.pure(Maybe<U32>, None{})
    case Con{e, rest}:
      tick(rest, (color + 1 : U32))

def main() -> IO(Unit):
  do IO<Unit>:
    frames : List<List<Event>> = [[Key{65, True{}}], [Close{}]]
    got : Maybe<&1, U32> <- App.play(~U32, ~App{+s => (s, Pix{s}), tick}, frames, 0)
    show_maybe_u32(got)   # helper that matches Some/None
```

The windowed twin (native lane):

```python
def main() -> IO(Unit):
  App.run(~U32, ~App{+s => (s, Pix{s}), tick}, "windowed app", 256, 256, 0)
```

Events: `Key{code, down}`, `Text{text}`, `Press/Move` (pointer id, `Tool`,
x, y, time, button, down), `Leave/Lost{id}`, `Look{dx, dy}`, `Scroll`,
`Focus{on}`, `Close{}`. Every constructor handled, one branch each, in
`guide/examples/window_events.bend` — its tick also runs headlessly
through `App.play`, which is how the drain logic is tested without a
display.

## 13. The AoC recipe

The whole puzzle-day loop, in `guide/examples/aoc_template.bend`:

```python
def read_file(path: String, max: U32) -> IO(String):
  do IO<String>:
    f : File <- IO.try(File, File.open(path, "r"))
    got : File & String <- htry(File, String, File.read(f, max))
    text : String <- hfinish(String, got)
    return text

def input_path.of(got: Maybe<&1, String>) -> String:
  match got:
    case Some{p}:
      p
    case None{}:
      "sample.txt"      # a day's default is "dNN/sample.txt"

def input_path(args: List<String>) -> String:
  # the sample by default, or the file a run argument names
  input_path.of(List.get(&1, String, args, 1n))

def real.if(empty: Bool) -> Bool:
  match empty:
    case True{}:
      False{}
    case False{}:
      True{}

def line.is_real(s: String) -> Bool:
  real.if(String.is_empty(String.trim(s)))

def num_or_zero(got: Maybe<&2, U32>) -> U32:
  match got:
    case Some{v}:
      v
    case None{}:
      0

def sum_words(words: List<&2, String>, acc: U32) -> U32:
  match words:
    case Nil{}:
      acc
    case Con{w, rest}:
      sum_words(rest, (acc + num_or_zero(U32.read(w)) : U32))

def sum_lines(lines: List<&2, String>, acc: U32) -> U32:
  match lines:
    case Nil{}:
      acc
    case Con{line, rest}:
      sum_lines(rest, sum_words(String.split(line, ' '), acc))

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    text : String <- read_file(input_path(args), 1000000)
    # a trailing newline makes String.lines yield one empty line too:
    # not data (the phantom id 0) - keep the real lines only
    lines : List<&2, String> = List.filter(~String, ~line.is_real, String.lines(text))
    answer : U32 = sum_lines(lines, 0)
    IO.print("answer: " ++ U32.show(answer))
```

Parsing helpers in Base that matter for puzzles: `String.lines`, `String.split`
(on one `Char`), `String.trim`/`trim_start`/`trim_end`, `String.take`/`drop`,
`U32.read` (a `Maybe`; no sign support — negate yourself), `Char.is_digit`,
`Char.to_u32`. The rest of the string kit is rolled as runnable checks in
`guide/examples/strings.bend` — those, plus `String.contains`/
`starts_with`/`ends_with` (a whole `String` pattern, not one `Char`),
`String.get` (a `Maybe`), `String.to_upper`/`to_lower`,
`String.append`/`repeat`/`join`, `Char.show`/`Char.from_u32`, `U32.show`,
and `Set` — Base's string-keyed set, a `Map<&2, Unit>` crit-bit tree;
`Set.has` answers the set beside its verdict (`True` present), and it is
the set to reach for where an `Array` of flags would re-walk its whole
tree per read (guide/lessons.md, rule 14). For the puzzle's
compute-heavy part, remember the parallel call
`a b = f(x) g(y)` and `f!(x)` for the GPU — see `bend guide`.

## 14. Gotchas (each one hit and verified)

1. **Operators demand an annotation**: `t1 - t0` alone is an error; write
   `(t1 - t0 : Nat)`. Inside call arguments that needs its own parens:
   `Nat.show((t1 - t0 : Nat))`.
2. **`1` is `U32`, `1n` is `Nat`.** `acc + 1` against a `Nat` fails; `acc + 1n`.
3. **No hex literals** — write `3368703`, not `0x3366FF`.
4. **Constructor literals and patterns are positional**: `Key{65, True{}}`;
   field names only appear in `type` declarations. A constructor pattern needs
   braces even with no fields you use: `Fail{err}`, never bare `Fail`.
5. **Only the 4 do-block statements** exist; `match` heads a def body. Branch
   on a `Result`/`Maybe`/`Poll` in a helper def (`hok` above is the pattern).
6. **Pairs split once**: `(a, b) = pair` works in a plain def body, but not in
   a do-block; `Pair.fst` + `Pair.snd` would use an affine pair twice. Use one
   helper def with `case (a, b):`.
7. **A do-block cannot end with a bind**: close with a step or `return`.
8. **Defs are checked in file order**: call only defs written above; a cycle
   needs one def with an extra mode argument, or Nat fuel.
9. **Termination wants the shrinking argument first**; arguments after it are
   free. A loop bounded by the world (reading until EOF, a server) counts down
   a `Nat` fuel parameter instead — recursive `File.read_line` loops do this.
10. **Quantities must be given**: `List.length(&1, String, xs)` — the `&1` is
    not inferred. `IO.args()` answers an affine list; `String.split` a
    reusable one (`&2`).
11. **`IO.print` appends `\n`, `IO.write` does not.** `IO.print_err` is the
    stderr twin of `IO.print`. An inline `do IO<T>:` block is a term and can
    be passed straight as an argument: `IO.within(String, 5, do IO<String>: ...)`.
12. **Handle reuse is by re-binding**: every effect consumes its handle and
    answers a fresh one; thread it under the same name. `Chan` is `Data`: bind
    `+c` to reuse a channel across several effects.
13. **The lanes differ**: JS lane is sequential (`thread_count()` = 1), its
    `Audio` is silent, its `Window.open` fails with exit 45/95; windows and
    real threads need a native build.
14. **`IO.now()` counts from a lane-dependent zero** (CLOCK_MONOTONIC vs
    `performance.now`): only differences are comparable, and only within a lane.
15. **`App.tick`'s state is affine**: the `App` record passes it with no
    `+` — one use per event — so a `Bool.pick` over the state (both
    branches spending it) does not match `App<S>`. Branch on an event
    field through a tiny helper (`bump(down) -> U32`), never a pick over
    the state; verified in `guide/examples/window_events.bend`.

## 15. Index of every IO binding in Base

```
IO.print(text: String) -> IO(Unit)
IO.write(text: String) -> IO(Unit)
IO.print_err(text: String) -> IO(Unit)
IO.get_env(name: String) -> IO(Result<&1,&1,U32 & String, String>)
IO.args() -> IO(List<String>)
IO.args_bytes() -> IO(List<List<&2, U32>>)
IO.random_u32() -> IO(Result<&1,&1,U32 & String, U32>)
IO.now() -> IO(Nat)
IO.sleep(ms: U32) -> IO(Unit)
IO.thread_count() -> IO(U32)
IO.pure(-A: Type, x: A) -> IO(A)
IO.bind(-A: Type, -B: Type, m: IO(A), f: A -> IO(B)) -> IO(B)
IO.pass(-A: Type, r: Result<&1,&1,U32 & String, A>) -> IO(A)
IO.try(-A: Type, act: IO(Result<&1,&1,U32 & String, A>)) -> IO(A)
IO.die(-A: Type, code: U32, msg: String) -> IO(A)
IO.exit(code: U32) -> IO(Unit)
IO.spawn(-A: Type, act: IO(A)) -> IO(Unit)
IO.fork(-A: Type, act: IO(A)) -> IO(Chan(A))
IO.join(-A: Type, +chan: Chan(A)) -> IO(A)
IO.within(-A: Type, ms: U32, act: IO(A)) -> IO(Maybe<&1, A>)

Chan.new(-A: Type, room: U32) -> IO(Chan(A))
Chan.send(-A: Type, chan: Chan(A), value: A) -> IO(Result<&1,&1,A, Unit>)
Chan.recv(-A: Type, chan: Chan(A)) -> IO(Maybe<&1, A>)
Chan.try_send(-A: Type, chan: Chan(A), value: A, ms: U32) -> IO(Poll<&1,&1, Result<&1,&1,A,Unit>, A>)
Chan.try_recv(-A: Type, chan: Chan(A), ms: U32) -> IO(Poll<&1,&1, Maybe<&1,A>, Unit>)
Chan.close(-A: Type, chan: Chan(A)) -> IO(Unit)

Process.run(program: String, args: List<String>, input: String, max_output: U32,
  timeout_ms: U32) -> IO(Result<&1,&1,U32 & String, U32 & (String & String)>)

File.open(path: String, mode: String) -> IO(Result<&1,&1,U32 & String, File>)
File.open_bytes(path: List<&2, U32>, mode: String) -> IO(Result<&1,&1,U32 & String, File>)
File.read(file: File, max: U32) -> IO(File & Result<&1,&1,U32 & String, String>)
File.read_line(file: File, max: U32) -> IO(File & Result<&1,&1,U32 & String, String>)
File.read_bytes(file: File, max: U32) -> IO(File & Result<&1,&1,U32 & String, List<&2,U32>>)
File.read_at(file: File, offset: U32, max: U32) -> IO(File & Result<&1,&1,U32 & String, List<&2,U32>>)
File.size(file: File) -> IO(File & Result<&1,&1,U32 & String, U32>)
File.write(file: File, data: String) -> IO(File & Result<&1,&1,U32 & String, Unit>)
File.write_bytes(file: File, data: List<&2, U32>) -> IO(File & Result<&1,&1,U32 & String, Unit>)
File.write_at(file: File, offset: U32, data: List<&2, U32>) -> IO(File & Result<&1,&1,U32 & String, Unit>)
File.close(file: File) -> IO(Unit)

TCP.listen(host: String, port: U32) -> IO(Result<&1,&1,U32 & String, Listener>)
TCP.accept(listener: Listener) -> IO(Listener & Result<&1,&1,U32 & String, Socket>)
TCP.try_accept(listener: Listener, ms: U32) -> IO(Listener & Poll<&1,&1, Result<&1,&1,U32 & String, Socket>, Unit>)
TCP.connect(host: String, port: U32) -> IO(Result<&1,&1,U32 & String, Socket>)
TCP.send(sock: Socket, data: String) -> IO(Socket & Result<&1,&1,(U32 & String) & List<&2,U32>, Unit>)
TCP.try_send(sock: Socket, data: String, ms: U32) -> IO(Socket & Poll<&1,&1, Result<&1,&1,(U32 & String) & List<&2,U32>, Unit>, List<&2,U32>>)
TCP.send_bytes(sock: Socket, data: List<&2, U32>) -> IO(Socket & Result<&1,&1,(U32 & String) & List<&2,U32>, Unit>)
TCP.try_send_bytes(sock: Socket, data: List<&2, U32>, ms: U32) -> IO(Socket & Poll<&1,&1, Result<&1,&1,(U32 & String) & List<&2,U32>, Unit>, List<&2,U32>>)
TCP.recv(sock: Socket, max: U32) -> IO(Socket & Result<&1,&1,U32 & String, Maybe<&1,String>>)
TCP.try_recv(sock: Socket, max: U32, ms: U32) -> IO(Socket & Poll<&1,&1, Result<&1,&1,U32 & String, Maybe<&1,String>>, Unit>)
TCP.recv_bytes(sock: Socket, max: U32) -> IO(Socket & Result<&1,&1,U32 & String, Maybe<&1,List<&2,U32>>>)
TCP.try_recv_bytes(sock: Socket, max: U32, ms: U32) -> IO(Socket & Poll<&1,&1, Result<&1,&1,U32 & String, Maybe<&1,List<&2,U32>>>, Unit>)

UDP.bind(host: String, port: U32) -> IO(Result<&1,&1,U32 & String, Socket>)
UDP.send_to(sock: Socket, host: String, port: U32, data: String) -> IO(Socket & Result<&1,&1,(U32 & String) & String, Unit>)
UDP.try_send_to(sock: Socket, host: String, port: U32, data: String, ms: U32) -> IO(Socket & Poll<&1,&1, Result<&1,&1,(U32 & String) & String, Unit>, String>)
UDP.send_bytes_to(sock: Socket, host: String, port: U32, data: List<&2, U32>) -> IO(Socket & Result<&1,&1,(U32 & String) & List<&2,U32>, Unit>)
UDP.try_send_bytes_to(sock: Socket, host: String, port: U32, data: List<&2, U32>, ms: U32) -> IO(Socket & Poll<&1,&1, Result<&1,&1,(U32 & String) & List<&2,U32>, Unit>, List<&2,U32>>)
UDP.recv_from(sock: Socket, max: U32) -> IO(Socket & Result<&1,&1,U32 & String, String & U32 & String>)
UDP.try_recv_from(sock: Socket, max: U32, ms: U32) -> IO(Socket & Poll<&1,&1, Result<&1,&1,U32 & String, String & U32 & String>, Unit>)
UDP.recv_bytes_from(sock: Socket, max: U32) -> IO(Socket & Result<&1,&1,U32 & String, String & U32 & List<&2,U32>>)
UDP.try_recv_bytes_from(sock: Socket, max: U32, ms: U32) -> IO(Socket & Poll<&1,&1, Result<&1,&1,U32 & String, String & U32 & List<&2,U32>>, Unit>)

Socket.close(socket: Socket) -> IO(Unit)
Listener.close(listener: Listener) -> IO(Unit)

Window.open(title: String, width: U32, height: U32) -> IO(Result<&1,&1,U32 & String, Window>)
Window.frame(window: Window, image: Image) -> IO(Window & Image & List<Event>)
Window.set_title(window: Window, title: String) -> IO(Window)
Window.grab(window: Window, on: Bool) -> IO(Window)
Window.fullscreen(window: Window, on: Bool) -> IO(Window & Result<&1,&1,U32 & String, Unit>)
Window.close(window: Window) -> IO(Unit)

Audio.open(rate: U32) -> IO(Result<&1,&1,U32 & String, Audio>)
Audio.write(audio: Audio, samples: List<&2, F32>) -> IO(Audio & U32)
Audio.close(audio: Audio) -> IO(Unit)

App.run(~S: Type, ~app: App<S>, title: String, width: U32, height: U32, state: S) -> IO(Unit)
App.play(~S: Type, ~app: App<S>, frames: List<List<Event>>, state: S) -> IO(Maybe<&1, S>)
```

(`IO.fork.go` and `IO.join.go` are Base's internal building blocks for
`IO.fork`/`IO.join`; `type IO.OP<R>` (`Emit`/`Halt`/`Exit`) is the effect
protocol — see `guide/effects.md` before touching either.)
