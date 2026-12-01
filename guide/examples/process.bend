import Base

# Process.run (no shell, literal argv), IO.args_bytes, IO.pass, IO.pure.
# Run: bend process.bend

def show_process(got: Result<&1, &1, U32 & String, U32 & (String & String)>) -> IO(String):
  match got:
    case Done{(status, (out, err))}:
      do IO<String>:
        IO.print("exit status: " ++ U32.show(status))
        return out
    case Fail{(code, message)}:
      IO.die(String, code, message)

def main() -> IO(Unit):
  do IO<Unit>:
    # Process.run: program, args, stdin, max_output bytes, timeout ms
    r : Result<&1, &1, U32 & String, U32 & (String & String)> <-
      Process.run("/bin/echo", ["from the child"], "", 4096, 5000)
    out : String <- show_process(r)
    IO.print("child stdout: " ++ out)
    # IO.args_bytes: argv without UTF-8 decoding
    argv : List<List<&2, U32>> <- IO.args_bytes()
    IO.print("argv entries: " ++ Nat.show(List.length(&1, List<&2, U32>, argv)))
    # IO.get_env + IO.pass (unwrap a pure Result inside a do-block)
    r : Result<&1, &1, U32 & String, String> <- IO.get_env("HOME")
    home : String <- IO.pass(String, r)
    IO.print("home: " ++ home)
    # IO.pure inside a do block
    tag : String <- IO.pure(String, "a pure value, no effect")
    IO.print(tag)
