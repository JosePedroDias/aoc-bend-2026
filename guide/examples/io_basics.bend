import Base

# IO.console / env / time / random / stdin basics.
# Run: bend io_basics.bend            (interactive: type a line, press Enter)
# Or:  echo "piped in" | bend io_basics.bend

# ---- helper kit (the same three from guide/examples/files.bend) ----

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

# close the file, hand back its payload
def hfinish(-A: Type, got: File & A) -> IO(A):
  match got:
    case (f, value):
      do IO<A>:
        File.close(f)
        return value

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print("== console ==")
    IO.write("no newline, ")
    IO.write("same line")
    IO.print("")                       # IO.print always ends with "\n"
    IO.print_err("this goes to stderr")
    args : List<String> <- IO.args()   # argv[0], then the program's arguments
    IO.print("got " ++ Nat.show(List.length(&1, String, args)) ++ " args")
    user : String <- IO.try(String, IO.get_env("USER"))
    IO.print("hello, " ++ user)
    
    # stdin: one line, until Enter. Base has no dedicated stdin effect: open
    # /dev/stdin as a File. Open it ONCE and EARLY, before the prompt: the
    # read parks until Enter, and on a real terminal, input buffered before
    # the open can be lost. Pipes work the same, line by line.
    stdin : File <- IO.try(File, File.open("/dev/stdin", "r"))
    IO.print("type a line and press Enter:")
    got : File & String <- htry(File, String, File.read_line(stdin, 1024))
    line : String <- hfinish(String, got)   # close stdin, take the line
    IO.print("you typed: " ++ String.trim_end(line))
    
    n : U32 <- IO.thread_count()       # 1 on the JS lane
    IO.print("threads: " ++ U32.show(n))
    t0 : Nat <- IO.now()               # ms on a monotonic clock
    IO.sleep(50)
    t1 : Nat <- IO.now()
    IO.print("slept about " ++ Nat.show((t1 - t0 : Nat)) ++ " ms")
    r : U32 <- IO.try(U32, IO.random_u32())
    IO.print("a random u32: " ++ U32.show(r))
    IO.exit(0)                         # exits with code 0
