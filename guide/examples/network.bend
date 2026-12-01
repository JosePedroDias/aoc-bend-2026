import Base

# TCP echo + UDP ping over localhost: every TCP.* and UDP.* binding.
# Run: bend network.bend

# ---- shared helper kit ----

def hok(-H: Type, -A: Type, got: H & Result<&1, &1, U32 & String, A>) -> IO(H & A):
  match got:
    case (h, Done{value}):
      IO.pure(H & A, (h, value))
    case (h, Fail{(code, message)}):
      IO.die(H & A, code, message)

def htry(-H: Type, -A: Type, act: IO(H & Result<&1, &1, U32 & String, A>)) -> IO(H & A):
  IO.bind(H & Result<&1, &1, U32 & String, A>, H & A, act, hok(H, A))

def hgive(-H: Type, -A: Type, got: H & A) -> H:
  match got:
    case (h, value):
      h

def to_bytes(s: String) -> List<&2, U32>:
  match s:
    case SNil{}:
      Nil{}
    case SCon{h, t}:
      Char.to_u32(h) <> to_bytes(t)

def from_bytes(bs: List<&2, U32>) -> String:
  match bs:
    case Nil{}:
      SNil{}
    case Con{h, t}:
      SCon{Char.from_u32(h), from_bytes(t)}

# ---- TCP helpers ----

# TCP.send / TCP.send_bytes answer a different error shape:
# the error carries the unsent bytes, so IO.try / htry do not apply
def tsnd_ok(got: Socket & Result<&1, &1, (U32 & String) & List<&2, U32>, Unit>)
    -> IO(Socket & Unit):
  match got:
    case (s, Done{u}):
      IO.pure(Socket & Unit, (s, u))
    case (s, Fail{((code, msg), rest)}):
      IO.die(Socket & Unit, code, "tcp send failed: " ++ msg)

def tsnd(act: IO(Socket & Result<&1, &1, (U32 & String) & List<&2, U32>, Unit>))
    -> IO(Socket & Unit):
  IO.bind(Socket & Result<&1, &1, (U32 & String) & List<&2, U32>, Unit>,
    Socket & Unit, act, tsnd_ok)

def recv_line(got: Socket & Maybe<&1, String>) -> IO(Socket):
  match got:
    case (s, Some{text}):
      do IO<Socket>:
        IO.print("tcp recv: " ++ text)
        return s
    case (s, None{}):
      do IO<Socket>:
        IO.print("tcp peer finished")
        return s

def show_try_recv(
    got: Socket & Poll<&1, &1, Result<&1, &1, U32 & String, Maybe<&1, String>>, Unit>)
    -> IO(Socket):
  match got:
    case (s, Ready{r}):
      do IO<Socket>:
        IO.print("tcp try_recv: Ready")
        return s
    case (s, Wait{u}):
      do IO<Socket>:
        IO.print("tcp try_recv: Wait")
        return s

def show_try_send(got: Socket & Poll<&1, &1, Result<&1, &1, (U32 & String)
  & List<&2, U32>, Unit>, List<&2, U32>>) -> Socket:
  match got:
    case (s, Ready{r}):
      s
    case (s, Wait{rest}):
      s

# ---- the forked TCP echo server (helpers first, then the entry) ----

def serve_recv(got: Socket & Maybe<&1, String>) -> IO(String):
  match got:
    case (s, Some{text}):
      do IO<String>:
        got : Socket & Unit <- tsnd(TCP.send(s, "echo: " ++ text))
        Socket.close(hgive(Socket, Unit, got))
        return "served"
    case (s, None{}):
      do IO<String>:
        Socket.close(s)
        return "peer closed"

def serve_got(got: Listener & Socket) -> IO(String):
  match got:
    case (l, s):
      do IO<String>:
        Listener.close(l)
        got : Socket & Maybe<&1, String> <- htry(Socket, Maybe<&1, String>, TCP.recv(s, 1024))
        serve_recv(got)

def serve(l: Listener) -> IO(String):
  do IO<String>:
    got : Listener & Socket <- htry(Listener, Socket, TCP.accept(l))
    serve_got(got)

# ---- UDP helpers ----

# UDP.send_to / UDP.send_bytes_to: the error carries the unsent datagram
def bsnd_ok(-D: Type, got: Socket & Result<&1, &1, (U32 & String) & D, Unit>)
    -> IO(Socket & Unit):
  match got:
    case (u, Done{ok}):
      IO.pure(Socket & Unit, (u, ok))
    case (u, Fail{((code, msg), data)}):
      IO.die(Socket & Unit, code, "udp send failed: " ++ msg)

def bsnd(-D: Type, act: IO(Socket & Result<&1, &1, (U32 & String) & D, Unit>))
    -> IO(Socket & Unit):
  IO.bind(Socket & Result<&1, &1, (U32 & String) & D, Unit>, Socket & Unit,
    act, bsnd_ok(D))

def udp_got(got: Socket & (String & U32 & String)) -> IO(Socket):
  match got:
    case (u, (host, port, data)):
      do IO<Socket>:
        IO.print("udp from " ++ host ++ ":" ++ U32.show(port) ++ " -> " ++ data)
        return u

def udp_got_bytes(got: Socket & (String & U32 & List<&2, U32>)) -> IO(Socket):
  match got:
    case (u, (host, port, bs)):
      do IO<Socket>:
        IO.print("udp bytes from " ++ host ++ ":" ++ U32.show(port) ++ " -> "
          ++ from_bytes(bs))
        return u

def main() -> IO(Unit):
  do IO<Unit>:
    # TCP.listen + fork a server + TCP.connect
    l : Listener <- IO.try(Listener, TCP.listen("127.0.0.1", 8121))
    c : Chan(String) <- IO.fork(String, serve(l))
    s : Socket <- IO.try(Socket, TCP.connect("127.0.0.1", 8121))
    # TCP.send_bytes (server echoes as a String)
    got : Socket & Unit <- tsnd(TCP.send_bytes(s, to_bytes("ping\n")))
    s : Socket = hgive(Socket, Unit, got)
    # TCP.recv
    got : Socket & Maybe<&1, String> <- htry(Socket, Maybe<&1, String>, TCP.recv(s, 1024))
    s : Socket <- recv_line(got)
    # TCP.try_recv: Ready can mean EOF (the peer closed), not just data
    got : Socket & Poll<&1, &1, Result<&1, &1, U32 & String, Maybe<&1, String>>, Unit> <-
      TCP.try_recv(s, 64, 0)
    s : Socket <- show_try_recv(got)
    # TCP.try_send
    got : Socket & Poll<&1, &1, Result<&1, &1, (U32 & String) & List<&2, U32>, Unit>,
      List<&2, U32>> <- TCP.try_send(s, "bye", 0)
    s : Socket = show_try_send(got)
    Socket.close(s)
    done : String <- IO.join(String, c)
    IO.print("server: " ++ done)
    # UDP: bind one socket, ping itself
    u : Socket <- IO.try(Socket, UDP.bind("127.0.0.1", 8122))
    got : Socket & Unit <- bsnd(List<&2, U32>, UDP.send_bytes_to(u, "127.0.0.1", 8122, to_bytes("udp-ping")))
    u : Socket = hgive(Socket, Unit, got)
    # UDP.recv_from answers (host, port, data) of the sender
    got : Socket & (String & U32 & String) <-
      htry(Socket, String & U32 & String, UDP.recv_from(u, 1024))
    u : Socket <- udp_got(got)
    got : Socket & Unit <- bsnd(String, UDP.send_to(u, "127.0.0.1", 8122, "udp-pong"))
    u : Socket = hgive(Socket, Unit, got)
    got : Socket & (String & U32 & List<&2, U32>) <-
      htry(Socket, String & U32 & List<&2, U32>, UDP.recv_bytes_from(u, 1024))
    u : Socket <- udp_got_bytes(got)
    Socket.close(u)
    IO.print("network test done")
