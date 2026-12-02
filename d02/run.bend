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
#   bend d02/run.bend d01/input.txt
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

def wp.show(wp: WP) -> String:
  # the waypoint's color, spelled out
  match wp:
    case Red{}:
      "r"
    case Orange{}:
      "o"
    case Yellow{}:
      "y"
    case Green{}:
      "g"
    case Blue{}:
      "b"
    case Violet{}:
      "v"

def wps.show(wps: List<&2, WP>) -> String:
  # the waypoints, one name after another
  match wps:
    case Nil{}:
      ""
    case Con{h, t}:
      wp.show(h) ++ wps.show(t)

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

# stuff

def report(hops: U32) -> IO(Unit):
  IO.print("part 1: " ++ U32.show(hops))

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    text : String <- H.read_file(input_path(args), 100000)
    goals : List<&2, WP> = String.wps(text, Nil{})
    hops : U32 = distance_to_goal(goals, Red{}, 0)
    report(hops)
