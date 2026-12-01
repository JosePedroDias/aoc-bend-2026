import Base

# The AoC template: the puzzle-day loop, the way the days run it. The
# sample is the default, the real input a run argument; only real lines
# count - a trailing newline makes String.lines hand back one empty
# line, which is not data (d01's phantom id 0). Copy this into dNN/,
# swap the helper kit below for `import ../helpers.bend as H` (days
# import the kit instead of carrying it), and change the parsing and
# the compute to fit the puzzle.
#
#   bend aoc_template.bend                    # the sample (the default)
#   bend aoc_template.bend some_real_input    # the real input

# ---- helper kit (in a day folder this is import ../helpers.bend as H) ----

def hok(-H: Type, -A: Type, got: H & Result<&1, &1, U32 & String, A>) -> IO(H & A):
  match got:
    case (h, Done{value}):
      IO.pure(H & A, (h, value))
    case (h, Fail{(code, message)}):
      IO.die(H & A, code, message)

def htry(-H: Type, -A: Type, act: IO(H & Result<&1, &1, U32 & String, A>)) -> IO(H & A):
  IO.bind(H & Result<&1, &1, U32 & String, A>, H & A, act, hok(H, A))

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

# ---- the lines ------------------------------------------------------------

def real.if(empty: Bool) -> Bool:
  # the not of empty, written out: match is the only branch
  match empty:
    case True{}:
      False{}
    case False{}:
      True{}

def line.is_real(s: String) -> Bool:
  # a real line has something besides whitespace
  real.if(String.is_empty(String.trim(s)))

# ---- parsing ---------------------------------------------------------------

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

def sum_real_lines(text: String) -> U32:
  # the real lines only: the trailing newline's empty one would parse
  # as a phantom 0 - harmless in a sum, the phantom id 0 in d01
  sum_lines(List.filter(~String, ~line.is_real, String.lines(text)), 0)

# ---- the run ----------------------------------------------------------------

def input_path.of(got: Maybe<&1, String>) -> String:
  match got:
    case Some{p}:
      p
    case None{}:
      "sample.txt"

def input_path(args: List<String>) -> String:
  # the sample by default, or the file a run argument names
  input_path.of(List.get(&1, String, args, 1n))

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    text : String <- read_file(input_path(args), 1000000)
    answer : U32 = sum_real_lines(text)
    IO.print("answer: " ++ U32.show(answer))
