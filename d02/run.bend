import Base

import ../helpers.bend as H

# https://adventofcode.com/2026/day/2
# 
# Fulminating Farmland
# red (r), orange (o), yellow (y), green (g), blue (b), and violet (v)
# starting in r
# distance travelled, assuming it reaches for the next waypoint color in the repeating sequence
# roygbv
#
# &0 erased
# &1 affine    ~=  Type
# &2 reusable  ~=  Data
#
#   bend d02/run.bend
#   bend d02/run.bend d02/input.txt
#
#   bend d02/run.bend -o d02/run
#   d02/run
#   d02/run d02/input.txt

def input_path.of(got: Maybe<&1, String>) -> String:
  match got:
    case Some{p}:
      p
    case None{}:
      "d02/sample.txt"

def input_path(args: List<String>) -> String:
  input_path.of(List.get(&1, String, args, 1n))

# waypoints

type WP is Data:
  Red{}
  Orange{}
  Yellow{}
  Green{}
  Blue{}
  Violet{}

def wps.add(wps: List<&2, WP>, ch: Char) -> List<&2, WP>:
  match ch:
    case 'r':
      Con{Red{}, wps}
    case 'o':
      Con{Orange{}, wps}
    case 'y':
      Con{Yellow{}, wps}
    case 'g':
      Con{Green{}, wps}
    case 'b':
      Con{Blue{}, wps}
    case 'v':
      Con{Violet{}, wps}
    case _:
      wps

def wp.next(wp: WP) -> WP:
  match wp:
    case Red{}:
      Orange{}
    case Orange{}:
      Yellow{}
    case Yellow{}:
      Green{}
    case Green{}:
      Blue{}
    case Blue{}:
      Violet{}
    case Violet{}:
      Red{}

def String.wps(s: String, wps: List<&2, WP>) -> List<&2, WP>:
  # each waypoint collected back to front, turned around at the end,
  # so the list keeps the string's order
  match s:
    case SNil{}:
      List.reverse(&2, WP, wps)
    case SCon{h_char, t_str}:
      String.wps(t_str, wps.add(wps, h_char))

def wp.index(wp: WP) -> U32:
  # the waypoint's place in the repeating sequence roygbv
  match wp:
    case Red{}:
      0
    case Orange{}:
      1
    case Yellow{}:
      2
    case Green{}:
      3
    case Blue{}:
      4
    case Violet{}:
      5

def wp.is_eq(a: WP, b: WP) -> Bool:
  # index equality is waypoint equality: wp.index gives each case its
  # own place in the cycle
  U32.is_eq(wp.index(a), wp.index(b))

def dist.walk(fuel: Nat, +from: WP, +to: WP) -> U32:
  # steps forward around the cycle until `from` is `to`, one per fuel:
  # the cycle never shrinks, so the fuel must (don't 8)
  match fuel:
    case 0n:
      0                     # dead: 6n bounds the longest reach (Red to Violet, 5)
    case 1n+p:
      Bool.pick(U32, wp.is_eq(from, to), 0,
        (1 + dist.walk(p, wp.next(from), to) : U32))

def distance_to_waypoint(from: WP, to: WP) -> U32:
  # steps forward around the cycle until `from` reaches `to`, one step
  # per fuel - one step in before any arrival check, so a goal already
  # reached travels the full round (6), never 0
  (1 + dist.walk(6n, wp.next(from), to) : U32)

def distance_to_goal(goals: List<&2, WP>, cur: WP, acc: U32) -> U32:
  # the distance travelled: each goal reached forward from where the
  # last one left, starting in red
  match goals:
    case Nil{}:
      acc
    case Con{+h, t}:
      distance_to_goal(t, h, ((acc + distance_to_waypoint(cur, h) : U32)))

# ---- part 2: rearrange for the furthest ---------------------------------
#
# The Elves' trick: the program is a bag of colors, and every step spends
# one instruction of whichever remaining color lies the FURTHEST forward
# around the cycle from where the robot stands. Same distance function as
# part 1 (a reached color is the furthest of all - a full round); only
# the order of spending is new.
#
# The bag is the goals list itself: pick from it, drop what was picked,
# repeat. No histogram needed.

def pick.best(+cur: WP, +a: WP, +b: WP) -> WP:
  # the further of the two candidates from `cur`; `cur`, `a` and `b`
  # each feed a distance and the pick, so each wants +
  Bool.pick(WP, U32.is_lt(distance_to_waypoint(cur, a), distance_to_waypoint(cur, b)), b, a)

def pick.go(+cur: WP, xs: List<&2, WP>, best: WP) -> WP:
  # scan the candidates, keeping the furthest: `best` so far, `xs`
  # unseen. The list shrinks, so no fuel; `cur` hands out one + per
  # step, so it wants + here. Ties keep the earlier (is_lt is strict).
  match xs:
    case Nil{}:
      best
    case Con{+h, t}:
      pick.go(cur, t, pick.best(cur, best, h))

def pick(cur: WP, xs: List<&2, WP>) -> WP:
  # the furthest color in the bag from `cur`: the head seeds the scan,
  # so no Maybe. The empty bag never happens while instructions remain
  # (the fuel counts them), but the case must still answer.
  match xs:
    case Nil{}:
      cur              # dead: greedy only picks while fuel remains
    case Con{h, t}:
      pick.go(cur, t, h)

def wps.remove(xs: List<&2, WP>, +wp: WP) -> List<&2, WP>:
  # the bag without its first `wp` copy. Bool.pick evaluates both arms,
  # so the head, the tail and the pick are each used twice - + for all.
  match xs:
    case Nil{}:
      Nil{}            # dead: only called while the bag holds the pick
    case Con{+h, +t}:
      Bool.pick(List<&2, WP>, wp.is_eq(h, wp), t, Con{h, wps.remove(t, wp)})

def greedy(fuel: Nat, +remaining: List<&2, WP>, +cur: WP, acc: U32) -> U32:
  # one instruction per fuel: pick the furthest from `cur`, travel that
  # distance, drop the pick, recur standing on it. Fuel first - it is
  # what shrinks, and everything after the shrinking argument is free.
  match fuel:
    case 0n:
      acc
    case 1n+p:
      +chosen : WP = pick(cur, remaining)
      greedy(p, wps.remove(remaining, chosen), chosen,
        ((acc + distance_to_waypoint(cur, chosen) : U32)))

def part1(s: String) -> U32:
  goals : List<&2, WP> = String.wps(s, Nil{})
  distance_to_goal(goals, Red{}, 0)

def part2(s: String) -> U32:
  # the bag from the string, the fuel that counts it, the walk from red
  +goals : List<&2, WP> = String.wps(s, Nil{})
  greedy(List.length(&2, WP, goals), goals, Red{}, 0)

def report(p1: U32, p2: U32) -> IO(Unit):
  IO.print("part 1: " ++ U32.show(p1) ++ "\npart 2: " ++ U32.show(p2))

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(input_path(args), 100000)
    p1 : U32 = part1(text)
    p2 : U32 = part2(text)
    report(p1, p2)
