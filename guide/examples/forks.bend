import Base

# The three ways to spell "run these calls concurrently" - a probe.
#
# A fork in Bend is not a primitive you call; it is the parallel call
# NOTATION, and only that. This file measures the three candidate
# shapes on the same workload (four equal non-fusible spins, ~3.5 s
# each compiled) so the timing answers which shapes the runtime
# actually spreads over cores - run it with the form's letter as the
# arg:
#
#   bend guide/examples/forks.bend          # the JS lane: sequential
#   bend guide/examples/forks.bend -o forks  # then ./forks A / B / C
#
# Measured (bend 2.0.40, compiled, M-series, 4 spins x 3e9 steps):
#
#   form A - tuple of calls, matched        15.0 s wall, 14.4 s cpu - sequential
#   form B - parallel call notation          3.7 s wall, 14.6 s cpu - 3.9x, four cores
#   form C - sibling calls as joiner args   14.5 s wall, 14.4 s cpu - sequential
#
# Form C is d04's forked twin's shape, and d04's own compiled numbers
# (98% cpu at depth 12) agree: it never left one core. The worker has
# to resist fusion too: a plain `acc + 1` loop compiles to its own
# closed form (measured: 12 spins of 3e9 folded to 0.9 s), so the
# feedback xors the accumulator into itself every step.

def spin(n: Nat, +acc: U32) -> U32:
  # one spin: n steps of non-fusible feedback
  match n:
    case 0n:
      acc
    case 1n+p:
      spin(p, ((U32.xor(acc, (acc * 3 : U32)) + 1664525 : U32) + 1013904223 : U32))

def join4(a: U32, b: U32, c: U32, d: U32) -> U32:
  # the four answers, added - the join every form folds into
  (((a + b : U32) + c : U32) + d : U32)

# Form A: a tuple of calls, matched by a helper. The components are
# redexes, but the match demands them one at a time.
def formA.join(got: U32 & U32 & U32 & U32) -> U32:
  match got:
    case (a, (b, (c, d))):
      join4(a, b, c, d)

def formA(+n: Nat) -> U32:
  formA.join((spin(n, 0), (spin(n, 0), (spin(n, 0), spin(n, 0)))))

# Form B: the parallel call notation - the guide's own primitive.
def formB(+n: Nat) -> U32:
  a b c d = spin(n, 0) spin(n, 0) spin(n, 0) spin(n, 0)
  join4(a, b, c, d)

# Form C: sibling calls as arguments to a joiner - d04's shape.
def formC(+n: Nat) -> U32:
  join4(spin(n, 0), spin(n, 0), spin(n, 0), spin(n, 0))

def pick.spelled.b(+f: String, +n: Nat, got: Bool) -> U32:
  # B spelled: form B; otherwise C
  match got:
    case True{}:
      formB(n)
    case False{}:
      formC(n)

def pick.spelled(+f: String, +n: Nat, got: Bool) -> U32:
  # A spelled: form A; otherwise the B/C ladder
  match got:
    case True{}:
      formA(n)
    case False{}:
      pick.spelled.b(f, n, String.eq(f, "B"))

def pick.of(form: String, +n: Nat, got: Maybe<&1, String>) -> U32:
  # the arg's verdict: the spelled form, C when none
  match got:
    case Some{+f}:
      pick.spelled(f, n, String.eq(f, "A"))
    case None{}:
      formC(n)

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    IO.print(U32.show(pick.of("A", 3000000000n, List.get(&1, String, args, 1n))) ++ "\n")
