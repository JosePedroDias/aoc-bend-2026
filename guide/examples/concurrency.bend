import Base

# Concurrency: IO.fork / IO.join / IO.spawn / IO.within and Chan.*.
# Run: bend concurrency.bend

def slow_fork(ms: U32) -> IO(String):
  do IO<String>:
    IO.sleep(ms)
    return "worked in background"

def show_poll_recv(got: Poll<&1, &1, Maybe<&1, U32>, Unit>) -> String:
  match got:
    case Ready{value}:
      "Ready"
    case Wait{rest}:
      "Wait"

# Chan.send's Fail carries the unsent VALUE back, not an errno
def send_ok(got: Result<&1, &1, U32, Unit>) -> IO(Unit):
  match got:
    case Done{u}:
      IO.pure(Unit, u)
    case Fail{value}:
      IO.die(Unit, 1, "channel closed, could not send")

def recv_or(got: Maybe<&1, U32>) -> IO(U32):
  match got:
    case Some{value}:
      IO.pure(U32, value)
    case None{}:
      IO.die(U32, 1, "channel closed without a value")

def show_maybe(got: Maybe<&1, U32>) -> String:
  match got:
    case Some{value}:
      "Some"
    case None{}:
      "None"

def show_maybe_str(got: Maybe<&1, String>) -> String:
  match got:
    case Some{value}:
      "Some{" ++ value ++ "}"
    case None{}:
      "None{}"

def show_poll_send(got: Poll<&1, &1, Result<&1, &1, U32, Unit>, U32>) -> String:
  match got:
    case Ready{value}:
      "Ready"
    case Wait{rest}:
      "Wait"

def main() -> IO(Unit):
  do IO<Unit>:
    # IO.fork + IO.join
    c : Chan(String) <- IO.fork(String, slow_fork(20))
    IO.print("fork started")
    msg : String <- IO.join(String, c)
    IO.print("joined: " ++ msg)
    # Chan.new + send + recv (+ so several ops reuse the channel)
    +c : Chan(U32) <- Chan.new(U32, 4)
    r : Result<&1, &1, U32, Unit> <- Chan.send(U32, c, 10)
    _ : Unit <- send_ok(r)
    r : Result<&1, &1, U32, Unit> <- Chan.send(U32, c, 20)
    _ : Unit <- send_ok(r)
    m : Maybe<&1, U32> <- Chan.recv(U32, c)
    x : U32 <- recv_or(m)
    IO.print("first: " ++ U32.show(x))
    m : Maybe<&1, U32> <- Chan.recv(U32, c)
    y : U32 <- recv_or(m)
    IO.print("second: " ++ U32.show(y))
    # Chan.try_recv with 0ms: Ready or Wait
    got : Poll<&1, &1, Maybe<&1, U32>, Unit> <- Chan.try_recv(U32, c, 0)
    IO.print("try_recv: " ++ show_poll_recv(got))
    # Chan.close, then recv gives None{}
    Chan.close(U32, c)
    got : Maybe<&1, U32> <- Chan.recv(U32, c)
    IO.print("after close: " ++ show_maybe(got))
    # Chan.try_send on a full channel
    +d : Chan(U32) <- Chan.new(U32, 1)
    r : Result<&1, &1, U32, Unit> <- Chan.send(U32, d, 7)
    _ : Unit <- send_ok(r)
    got : Poll<&1, &1, Result<&1, &1, U32, Unit>, U32> <- Chan.try_send(U32, d, 8, 0)
    IO.print("try_send: " ++ show_poll_send(got))
    # IO.within: Some if it fits the time, None{} if the deadline wins
    got : Maybe<&1, String> <- IO.within(String, 1000, slow_fork(10))
    IO.print("within: " ++ show_maybe_str(got))
    got : Maybe<&1, String> <- IO.within(String, 5, slow_fork(200))
    IO.print("within (slow): " ++ show_maybe_str(got))
    # IO.spawn: run in background, result ignored
    _ : Unit <- IO.spawn(String, slow_fork(5))
    IO.print("spawned")
    IO.sleep(50)
