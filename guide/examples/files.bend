import Base

# File effects: open/write/append/read/read_line/size/bytes + the helper kit
# that makes handle & Result effects usable inside do-blocks.
# Run: bend files.bend   (creates note.txt in the current directory)

# ---- helper kit ----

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

# ---- string <-> bytes ----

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

# ---- whole-file read ----

def read_file(path: String, max: U32) -> IO(String):
  do IO<String>:
    f : File <- IO.try(File, File.open(path, "r"))
    got : File & String <- htry(File, String, File.read(f, max))
    text : String <- hfinish(String, got)
    return text

# ---- write a list of strings, then close ----

def write_all(texts: List<&2, String>, f: File) -> IO(Unit):
  match texts:
    case Nil{}:
      File.close(f)
    case Con{h, t}:
      do IO<Unit>:
        got : File & Unit <- htry(File, Unit, File.write(f, h))
        write_all(t, hgive(File, Unit, got))

# ---- count lines with File.read_line, bounded by Nat fuel ----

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

def main() -> IO(Unit):
  do IO<Unit>:
    # File.open "w" + File.write + File.close
    f : File <- IO.try(File, File.open("note.txt", "w"))
    write_all(["alpha beta\n", "gamma\n", "42\n"], f)
    # append mode "a"
    f : File <- IO.try(File, File.open("note.txt", "a"))
    got : File & Unit <- htry(File, Unit, File.write(f, "delta\n"))
    File.close(hgive(File, Unit, got))
    # whole-file read
    text : String <- read_file("note.txt", 1000)
    IO.print("file: " ++ text)
    # File.size
    f : File <- IO.try(File, File.open("note.txt", "r"))
    got : File & U32 <- htry(File, U32, File.size(f))
    n : U32 <- hfinish(U32, got)
    IO.print("size: " ++ U32.show(n))
    # File.read_line loop (first read kicks it off)
    f : File <- IO.try(File, File.open("note.txt", "r"))
    got : File & String <- htry(File, String, File.read_line(f, 65536))
    lines : Nat <- count_lines(1000n, got, 0n)
    IO.print("lines: " ++ Nat.show(lines))
    # File.read_bytes + File.open_bytes
    f : File <- IO.try(File, File.open_bytes(to_bytes("note.txt"), "r"))
    got : File & List<&2, U32> <- htry(File, List<&2, U32>, File.read_bytes(f, 5))
    bs : List<&2, U32> <- hfinish(List<&2, U32>, got)
    IO.print("first 5 bytes: " ++ from_bytes(bs))
    # File.write_at + File.read_at on "r+"
    f : File <- IO.try(File, File.open("note.txt", "r+"))
    got : File & Unit <- htry(File, Unit, File.write_at(f, 0, to_bytes("XY")))
    f : File = hgive(File, Unit, got)
    got : File & List<&2, U32> <- htry(File, List<&2, U32>, File.read_at(f, 0, 2))
    bs : List<&2, U32> <- hfinish(List<&2, U32>, got)
    IO.print("read_at 0: " ++ from_bytes(bs))
    # File.write_bytes
    f : File <- IO.try(File, File.open("note.txt", "w"))
    got : File & Unit <- htry(File, Unit, File.write_bytes(f, to_bytes("written as bytes\n")))
    File.close(hgive(File, Unit, got))
    IO.print("done")
