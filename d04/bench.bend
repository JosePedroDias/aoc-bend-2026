import Base

import ./run.bend as D
import ../helpers.bend as H

# The two part 2 walkers beside each other: the sequential one the day
# ships, the forked one its parallel twin - the same answer, the wall
# clock the difference. The second argument picks what runs: "seq" the
# sequential walker alone, "par" the forked default, a number the
# forked walker at that depth (2^depth windows), anything else both.
# The input defaults to the part 2 sample.
#
#   bend d04/bench.bend d04/input.txt
#   bend d04/bench.bend d04/input.txt seq
#   bend d04/bench.bend d04/input.txt 6
#
#   bend d04/bench.bend -o d04/bench && d04/bench d04/input.txt par

def mode.depth(got: Maybe<&2, U32>) -> Nat:
  # the numeric mode as a fork depth, 0 when the mode is not a number
  match got:
    case Some{d}:
      U32.to_nat(d)
    case None{}:
      0n

def run.seq(text: String) -> IO(Unit):
  # the shipped walker, alone
  do IO<Unit>:
    IO.print("part 2 sequential: " ++ U32.show(D.part2(text)))

def run.par(text: String, +depth: Nat) -> IO(Unit):
  # the forked walker at the given depth
  do IO<Unit>:
    IO.print("part 2 forked (depth " ++ Nat.show(depth) ++ "): "
      ++ U32.show(D.part2.parallel.depth(text, depth)))

def run.both(+text: String) -> IO(Unit):
  # both, the answers beside each other - a cross-check that costs
  # one run of each
  do IO<Unit>:
    IO.print("part 2 sequential: " ++ U32.show(D.part2(text)))
    IO.print("part 2 forked (depth 4): " ++ U32.show(D.part2.parallel(text)))

def bench.num(text: String, depth: Nat) -> IO(Unit):
  # a numeric mode: the fork at that depth; 0 = the mode was not a
  # readable number, so run both
  match depth:
    case 0n:
      run.both(text)
    case 1n+p:
      run.par(text, (1n + p : Nat))

def bench.par(text: String, +mode: String, par: Bool) -> IO(Unit):
  match par:
    case True{}:
      run.par(text, 4n)
    case False{}:
      bench.num(text, mode.depth(U32.read(mode)))

def bench.seq(text: String, +mode: String, seq: Bool) -> IO(Unit):
  match seq:
    case True{}:
      run.seq(text)
    case False{}:
      bench.par(text, mode, String.eq(mode, "par"))

def bench.pick(text: String, +mode: String) -> IO(Unit):
  bench.seq(text, mode, String.eq(mode, "seq"))

def inputs.of(args: List<String>) -> String & String:
  # the input path and the mode - args(1) and args(2), args(0) being
  # the program itself - defaults when absent, read in one walk since
  # the args list is affine and cannot be traversed twice
  match args:
    case Nil{}:
      ("d04/sample_p2.txt", "both")
    case Con{prog, rest}:
      match rest:
        case Nil{}:
          ("d04/sample_p2.txt", "both")
        case Con{path, rest2}:
          match rest2:
            case Nil{}:
              (path, "both")
            case Con{mode, _}:
              (path, mode)

def inputs.pick(got: String & String) -> IO(Unit):
  match got:
    case (path, mode):
      do IO<Unit>:
        text : String <- H.read_file(path, 100000)
        bench.pick(text, mode)

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    inputs.pick(inputs.of(args))
