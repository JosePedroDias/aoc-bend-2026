import Base

def hok(-H: Type, -A: Type, got: H & Result<&1, &1, U32 & String, A>) -> IO(H & A):
  match got:
    case (h, Done{value}):
      IO.pure(H & A, (h, value))
    case (h, Fail{(code, message)}):
      IO.die(H & A, code, message)

def htry(-H: Type, -A: Type, act: IO(H & Result<&1, &1, U32 & String, A>)) -> IO(H & A):
  IO.bind(H & Result<&1, &1, U32 & String, A>, H & A, act, hok(H, A))

# take the handle out of an (H & A) pair, drop the payload
def hgive(-H: Type, -A: Type, got: H & A) -> H:
  match got:
    case (h, value):
      h

def hfinish(-A: Type, got: File & A) -> IO(A):
  match got:
    case (f, value):
      do IO<A>:
        File.close(f)
        return value

def read_file(path: String, max: U32) -> IO(String):
  do IO<String>:
    f : File <- IO.try(File, File.open(path, "r"))
    got : File & String <- htry(File, String, File.read(f, max))
    text : String <- hfinish(String, got)
    return text

def input_path.of(got: Maybe<&1, String>, default_path: String) -> String:
  match got:
    case Some{p}:
      p
    case None{}:
      default_path

def input_path(args: List<String>, default_path: String) -> String:
  input_path.of(List.get(&1, String, args, 1n), default_path)

def report(p1: U32, p2: U32) -> IO(Unit):
    IO.print("part 1: " ++ U32.show(p1) ++ "\npart 2: " ++ U32.show(p2))
