import Base

import ../helpers.bend as H

# https://adventofcode.com/2026/day/10
#
# Icy Expanse
#
# part 1: the input is regions separated by blank lines, each region
# a grid of paths (.), crystals (#), robots (@) and shelters (S). One
# instruction moves one robot one step; the answer is the product over
# the regions of each region's fewest instructions to bring every
# robot onto its own shelter.
#
# The model: every robot is sealed inside its own connected component
# with exactly one shelter (verified on the statement's sample and the
# real input - walls cut every region into one corridor per robot). So
# the robot-shelter matching is forced, no two robots can ever meet,
# and a region's fewest instructions are just the sum of its robots'
# shortest walks - a breadth-first walk per robot, out to the component
# it stands in, answered at the depth its shelter appears.
#
#   bend d10/run.bend
#   bend d10/run.bend d10/input.txt
#   bend d10/run.bend d10/input.txt words    (the regions' solving words too)
#
#   bend d10/PROOF.bend

# ---- the parse: regions separated by blank lines ------------------------------
#
# The expanse is walked char by char, tail-recursively (Base's own
# String.split recurses once per char, and a real expanse's text is
# deeper than the machine stack allows - guide/lessons.md, rule 16).
# A newline ends the line, an empty one ends the region; the regions
# come out as a bag, for the product never cares for the order.

def line.push(chars: List<&2, Char>, lines: List<&2, String>) -> List<&2, String>:
  # the finished line: its chars turned around into a string, consed
  # onto the region's rows; an empty line pushes nothing
  match chars:
    case Nil{}:
      lines
    case _:
      Con{String.from_list(List.reverse(&2, Char, chars)), lines}

def region.flush(lines: List<&2, String>, regions: List<&2, List<&2, String>>) -> List<&2, List<&2, String>>:
  # the region done: its rows turned around (top first) and consed onto
  # the bag; an empty region never joins
  match lines:
    case Nil{}:
      regions
    case _:
      Con{List.reverse(&2, String, lines), regions}

def regions.go(s: String, chars: List<&2, Char>, lines: List<&2, String>, regions: List<&2, List<&2, String>>) -> List<&2, Char> & List<&2, String> & List<&2, List<&2, String>>:
  # the expanse walked char by char, one char per step, the current
  # line's chars, the current region's rows and the flushed regions
  # travelling as plain parameters; a newline ends the line, an empty
  # one ends the region
  match s:
    case SNil{}:
      (chars, (lines, regions))
    case SCon{'\n', t}:
      match chars:
        case Nil{}:
          regions.go(t, Nil{}, Nil{}, region.flush(lines, regions))
        case _:
          regions.go(t, Nil{}, line.push(chars, lines), regions)
    case SCon{h, t}:
      regions.go(t, Con{h, chars}, lines, regions)

def regions.fin(st: List<&2, Char> & List<&2, String> & List<&2, List<&2, String>>) -> List<&2, List<&2, String>>:
  # the text done: the last line pushed onto its region, the region
  # flushed; a trailing newline pushes nothing, an empty text flushes
  # nothing
  match st:
    case (chars, (lines, regions)):
      region.flush(line.push(chars, lines), regions)

def regions.of(s: String) -> List<&2, List<&2, String>>:
  # the expanse's regions, a bag of row lists (top first)
  regions.fin(regions.go(s, Nil{}, Nil{}, Nil{}))

def regions.count.go(rs: List<&2, List<&2, String>>, acc: U32) -> U32:
  # the region bag walked, one region per step
  match rs:
    case Nil{}:
      acc
    case Con{_, t}:
      regions.count.go(t, (acc + 1 : U32))

def regions.count(s: String) -> U32:
  # how many regions the text holds - the laws' face
  regions.count.go(regions.of(s), 0)

def regions.scan(s: String) -> List<&2, List<&2, String>>:
  # the regions in scan order, the top region first
  List.reverse(&2, List<&2, String>, regions.of(s))

# ---- the region: walls, shelters, robots ---------------------------------------
#
# A region's rows are walked top to bottom, each row's chars left to
# right, the cell at (y, x) keyed by the flat index y * width + x.
# The walls and shelters join crit-bit sets (a keyed set over Data is
# Base's Set() - one path per look, guide/lessons.md, rule 14), the
# robots join a bag that comes out in scan order. Every region is
# walled to its borders, so a step off the edge of a row lands on a
# wall cell - the walk below needs no bounds checks.

def key.of(idx: U32) -> String:
  # a cell's key in the sets: its flat index spelled as one Char's
  # code - Base's own U32.show spells decimal through a division per
  # digit, and the proof normalizer pays for every one (measured: 500
  # shows in 12 gate-seconds), so the walk builds its keys whole
  SCon{Chr{idx}, SNil{}}

def cell.step(st: Set() & Set() & List<&2, U32>, h: Char, idx: U32) -> Set() & Set() & List<&2, U32>:
  # one cell: a crystal joins the walls, a shelter the shelters, a
  # robot the robot bag; a path keeps nothing
  match st h:
    case (walls, (shelters, robots)), '#':
      (Set.add(walls, key.of(idx)), (shelters, robots))
    case (walls, (shelters, robots)), 'S':
      (walls, (Set.add(shelters, key.of(idx)), robots))
    case (walls, (shelters, robots)), '@':
      (walls, (shelters, Con{idx, robots}))
    case (walls, (shelters, robots)), _:
      (walls, (shelters, robots))

def cell.go(s: String, +y: U32, +w: U32, +x: U32, st: Set() & Set() & List<&2, U32>) -> Set() & Set() & List<&2, U32>:
  # one row: its chars walked, x growing, every cell offered to the
  # cell step; y, w and x each feed the index and the next step, so +
  match s:
    case SNil{}:
      st
    case SCon{h, t}:
      cell.go(t, y, w, (x + 1 : U32), cell.step(st, h, ((y * w) + x : U32)))

def row.go(lines: List<&2, String>, +w: U32, +y: U32, st: Set() & Set() & List<&2, U32>) -> Set() & Set() & List<&2, U32>:
  # the region's rows walked top to bottom, y growing; the row and the
  # count both read y, so +
  match lines:
    case Nil{}:
      st
    case Con{h, t}:
      row.go(t, w, (y + 1 : U32), cell.go(h, y, w, 0, st))

def region.pack(got: Set() & Set() & List<&2, U32>, +w: U32) -> Set() & Set() & List<&2, U32> & U32:
  # the built sets beside the robot bag turned around (scan order) and
  # the width
  match got:
    case (walls, (shelters, robots)):
      (walls, (shelters, (List.reverse(&2, U32, robots), w)))

def region.build(lines: List<&2, String>) -> Set() & Set() & List<&2, U32> & U32:
  # the region's walls, shelters, robots and width: the first row
  # spells the width, every row's cells join the sets
  match lines:
    case Nil{}:
      (Set.new(), (Set.new(), (Nil{}, 1)))    # dead: a flushed region holds a row
    case Con{+h, _}:
      +w : U32 = U32.from_nat(String.length(h))
      region.pack(row.go(lines, w, 0, (Set.new(), (Set.new(), Nil{}))), w)

# ---- the walk: one robot, breadth-first ------------------------------------------
#
# One level per round: every frontier cell's four neighbors offered to
# the walk's state - the walls first (a crystal never joins), then the
# visited set (a seen cell changes nothing), then the shelters (a
# fresh shelter is the walk's answer, one deeper than the frontier:
# its depth kept in best, its position in shelter - part 2's profiles
# need the component and the shelter, and the visited set the walk
# ends with IS the component). The state is (walls, (visited,
# (shelters, (next, (best, shelter)))): the walls and shelters are
# read-only, so they ride INSIDE the state as affine moves (a + on a
# crit-bit tree clones the whole tree at every read - d06's lesson)
# and come back beside the answer for the next robot. Fuel bounds the
# rounds; every level admits at least one cell, so the fuel need only
# outlast the component itself.

def nb.sheltered(walls: Set(), visited: Set(), rest: List<&2, U32> & U32 & U32, +v: U32, +key: String, +depth: U32, shel: Set() & Bool) -> Set() & Set() & Set() & List<&2, U32> & U32 & U32:
  # the shelters' verdict beside the shelters themselves: the fresh cell
  # is a shelter - the walk's answer, one deeper, and its position
  # kept - or a plain cell onto the next frontier; rest is scrutinized
  # before shel, in parameter order, the key feeds the set and the
  # join, and v rides the frontier and the shelter, so +
  match rest shel:
    case (next, (best, shelter)), (shelters, True{}):
      (walls, (Set.add(visited, key), (shelters, (Con{v, next}, ((depth + 1 : U32), v)))))
    case (next, (best, shelter)), (shelters, False{}):
      (walls, (Set.add(visited, key), (shelters, (Con{v, next}, (best, shelter)))))

def nb.seen(walls: Set(), rest: Set() & List<&2, U32> & U32 & U32, v: U32, +key: String, +depth: U32, seen: Set() & Bool) -> Set() & Set() & Set() & List<&2, U32> & U32 & U32:
  # the visited set's verdict beside the visited set: a seen cell
  # changes nothing, a fresh one asks the shelters; rest is scrutinized
  # before seen, in parameter order
  match rest seen:
    case (shelters, rest2), (visited, True{}):
      (walls, (visited, (shelters, rest2)))
    case (shelters, rest2), (visited, False{}):
      nb.sheltered(walls, visited, rest2, v, key, depth, Set.has(shelters, key))

def nb.walled(rest: Set() & Set() & List<&2, U32> & U32 & U32, v: U32, +key: String, +depth: U32, seen: Set() & Bool) -> Set() & Set() & Set() & List<&2, U32> & U32 & U32:
  # the walls' verdict beside the walls themselves: a crystal never
  # joins, a path or a shelter asks the visited set; rest is
  # scrutinized before seen, in parameter order
  match rest seen:
    case _, (walls, True{}):
      (walls, rest)
    case (visited, rest2), (walls, False{}):
      nb.seen(walls, rest2, v, key, depth, Set.has(visited, key))

def nb.offer(st: Set() & Set() & Set() & List<&2, U32> & U32 & U32, +v: U32, +depth: U32) -> Set() & Set() & Set() & List<&2, U32> & U32 & U32:
  # one neighbor offered to the walk's state: the walls, then the
  # visited set, then the shelters, each set travelling inside the
  # verdict its own look answers; the key is spelled inside the case,
  # for it feeds the walls' look, the visited set and the shelters -
  # read three times (guide/lessons.md, rule 10's + let) - and v rides
  # the key and the offer, so +
  match st:
    case (walls, rest):
      +key : String = key.of(v)
      nb.walled(rest, v, key, depth, Set.has(walls, key))

def cell.expand(st: Set() & Set() & Set() & List<&2, U32> & U32 & U32, +u: U32, +w: U32, +depth: U32) -> Set() & Set() & Set() & List<&2, U32> & U32 & U32:
  # one frontier cell's four neighbors offered: right, left, down, up;
  # u, w and depth each feed more than one offer, so +
  nb.offer(nb.offer(nb.offer(nb.offer(st, (u + 1 : U32), depth), (u - 1 : U32), depth), (u + w : U32), depth), (u - w : U32), depth)

def cells.walk(front: List<&2, U32>, +w: U32, +depth: U32, st: Set() & Set() & Set() & List<&2, U32> & U32 & U32) -> Set() & Set() & Set() & List<&2, U32> & U32 & U32:
  # the frontier walked, one cell's neighbors per step, the fresh cells
  # collecting in the state's fourth field
  match front:
    case Nil{}:
      st
    case Con{u, t}:
      cells.walk(t, w, depth, cell.expand(st, u, w, depth))

def bfs.round(fuel: Nat, +w: U32, +depth: U32, st: Set() & Set() & Set() & List<&2, U32> & U32 & U32) -> Set() & Set() & Set() & U32 & U32:
  # the closure, one level per fuel: each level expands its frontier,
  # the fresh cells one deeper; an empty frontier is the fixpoint, its
  # best the answer. The walls and shelters ride inside the state, so
  # they come back beside the answer - the region's next robot needs
  # them yet, and part 2 needs the visited set (the component) and
  # the shelter beside the distance. The state comes apart in stages
  # only to look at the frontier, then goes back together piece by
  # piece - one affine move per piece, no copy anywhere
  match fuel st:
    case 0n, (walls, (_, (shelters, (_, (best, _))))):
      (walls, (shelters, (Set.new(), (best, 0))))    # dead: the fuel always outlasts the walk
    case 1n+p, (walls, rest):
      match rest:
        case (visited, rest2):
          match rest2:
            case (shelters, rest3):
              match rest3:
                case (front, rest4):
                  match front:
                    case Nil{}:
                      match rest4:
                        case (best, shelter):
                          (walls, (shelters, (visited, (best, shelter))))    # the component is walked out
                    case _:
                      match rest4:
                        case (best, shelter):
                          bfs.round(p, w, (depth + 1 : U32), cells.walk(front, w, depth, (walls, (visited, (shelters, (Nil{}, (best, shelter)))))))

def robot.dist(walls: Set(), shelters: Set(), w: U32, +robot: U32) -> Set() & Set() & Set() & U32 & U32:
  # one robot's walk to its own shelter: the robot seeds the visited
  # set and the frontier at depth zero, and the component's walls and
  # shelters come back beside the distance, the component itself (the
  # visited set, once the walk is done) and the shelter; the robot
  # spells its own key and rides the frontier, so +
  bfs.round(8192n, w, 0, (walls, (Set.add(Set.new(), key.of(robot)), (shelters, (Con{robot, Nil{}}, (0, 0))))))

def dist.got(got: Set() & Set() & Set() & U32 & U32) -> U32:
  # the walk's answer beside the sets it rode: the distance alone
  match got:
    case (_, (_, (_, (d, _)))):
      d

def robot.at(robots: List<&2, U32>, walls: Set(), shelters: Set(), w: U32, i: Nat) -> Set() & Set() & Set() & U32 & U32:
  # the i-th robot of the bag (scan order) walked to its shelter, the
  # walls and shelters handed back for the next walk
  match robots i:
    case Con{r, _}, 0n:
      robot.dist(walls, shelters, w, r)
    case Con{_, t}, 1n+p:
      robot.at(t, walls, shelters, w, p)
    case Nil{}, _:
      (walls, (shelters, (Set.new(), (0, 0))))    # dead: the laws' robots exist

# ---- part 1: the sum, the product -------------------------------------------------
#
# A region's fewest instructions are the sum of its robots' walks; the
# answer is the product over the regions. A real expanse's product can
# pass U32's reach, and Base's own Nat is unary (a count past 2^32
# would be a Succ chain past any machine stack), so it rides in Big:
# four base-2^16 digits, every arithmetic step under 2^32.

type Big is Data:
  # a count past U32's reach as four base-2^16 digits, each under 2^16
  Big{d3: U32, d2: U32, d1: U32, d0: U32}

def big.mul(big: Big, +n: U32) -> Big:
  # the count times n (n under 2^16 - a region's fewest instructions
  # are a handful of walks, each shorter than the region itself),
  # digit by digit in base 2^16: a digit's product plus the carry
  # below stays under 2^32, so U32 holds every step; the carry past
  # the top digit wraps away, exactly as U32's own wrap - the answer
  # never reaches it. n feeds four products, so +
  match big:
    case Big{d3, d2, d1, d0}:
      +t0 : U32 = (d0 * n : U32)
      q0 : U32 = U32.mod(t0, 65536)
      c1 : U32 = U32.div(t0, 65536)
      +t1 : U32 = ((d1 * n : U32) + c1 : U32)
      q1 : U32 = U32.mod(t1, 65536)
      c2 : U32 = U32.div(t1, 65536)
      +t2 : U32 = ((d2 * n : U32) + c2 : U32)
      q2 : U32 = U32.mod(t2, 65536)
      c3 : U32 = U32.div(t2, 65536)
      +t3 : U32 = ((d3 * n : U32) + c3 : U32)
      q3 : U32 = U32.mod(t3, 65536)
      Big{q3, q2, q1, q0}

def big.ten(big: Big) -> Big & U32:
  # the count divided by ten, the remainder beside it: long division
  # over the base-2^16 digits, every step under 2^32; each digit feeds
  # a div and a mod, so the pattern binders are +
  match big:
    case Big{+d3, +d2, +d1, +d0}:
      q3 : U32 = U32.div(d3, 10)
      r3 : U32 = U32.mod(d3, 10)
      +c2 : U32 = ((r3 * 65536 : U32) + d2 : U32)
      q2 : U32 = U32.div(c2, 10)
      r2 : U32 = U32.mod(c2, 10)
      +c1 : U32 = ((r2 * 65536 : U32) + d1 : U32)
      q1 : U32 = U32.div(c1, 10)
      r1 : U32 = U32.mod(c1, 10)
      +c0 : U32 = ((r1 * 65536 : U32) + d0 : U32)
      q0 : U32 = U32.div(c0, 10)
      r0 : U32 = U32.mod(c0, 10)
      (Big{q3, q2, q1, q0}, r0)

def big.step(got: Big & U32, acc: List<&2, U32>) -> Big & List<&2, U32>:
  # one division's answer beside the digit bag: the remainder consed
  match got:
    case (big2, r):
      (big2, Con{r, acc})

def big.digits(fuel: Nat, st: Big & List<&2, U32>) -> List<&2, U32>:
  # the count divided by ten until zero, the remainders consed onto
  # the digit bag - the last division answers the leading digit, so
  # the bag comes out most significant first; a count of zero ends the
  # walk, and 64 bits hold fewer than twenty decimal digits, so the
  # fuel need only outlast the count's digits
  match fuel st:
    case 0n, (_, acc):
      acc                              # dead: twenty divisions empty 64 bits
    case 1n+p, (Big{0, 0, 0, 0}, acc):
      acc
    case 1n+p, (big, acc):
      big.digits(p, big.step(big.ten(big), acc))

def big.str.go(ds: List<&2, U32>, acc: String) -> String:
  # the decimal digits, most significant first, walked onto the answer
  # string
  match ds:
    case Nil{}:
      acc
    case Con{h, t}:
      big.str.go(t, (acc ++ U32.show(h)))

def big.show(big: Big) -> String:
  # the count's decimal spelling: the digit bag already comes out most
  # significant first (the last division answers the leading digit),
  # so it walks straight onto the string
  big.str.go(big.digits(24n, (big, Nil{})), "")

def robot.walk.pack(got: Set() & Set() & Set() & U32 & U32, acc: U32) -> Set() & Set() & U32:
  # one robot's answer beside the sets it rode: the distance joins the
  # sum, the sets go back together - the component and the shelter it
  # rode are this walk's own, of no use to the next robot
  match got:
    case (walls, (shelters, (_, (d, _)))):
      (walls, (shelters, (acc + d : U32)))

def robot.walk(walls: Set(), shelters: Set(), w: U32, r: U32, acc: U32) -> Set() & Set() & U32:
  # the next robot bag's state: the walked robot's distance summed in,
  # the walls and shelters handed back for the robot after it
  robot.walk.pack(robot.dist(walls, shelters, w, r), acc)

def robots.sum(robots: List<&2, U32>, +w: U32, st: Set() & Set() & U32) -> U32:
  # the robot bag walked, one robot per step, each walk's distance
  # summed - the region's fewest instructions; the walked state rides
  # third, for the bag itself must shrink, and w feeds this walk and
  # the next, so +
  match robots st:
    case Nil{}, (_, (_, acc)):
      acc
    case Con{r, t}, (walls, (shelters, acc)):
      robots.sum(t, w, robot.walk(walls, shelters, w, r, acc))

def region.sum.got(got: Set() & Set() & List<&2, U32> & U32) -> U32:
  # the built region: its robots walked
  match got:
    case (walls, (shelters, (robots, w))):
      robots.sum(robots, w, (walls, (shelters, 0)))

def region.sum(lines: List<&2, String>) -> U32:
  # the region's fewest instructions: each robot's walk to its own
  # shelter, summed
  region.sum.got(region.build(lines))

def answer.mul(acc: Big, sum: U32) -> Big:
  # a region's fewest instructions multiplied in; a sum of zero means
  # the region holds no robot at all (a robot's own cell is no
  # shelter, so a walked robot adds at least one - a broadcast start
  # scores at least one too), and a no-robot region never joins the
  # product
  match sum:
    case 0:
      acc
    case _:
      big.mul(acc, sum)

def part1.go(regions: List<&2, List<&2, String>>, acc: Big) -> Big:
  # the region bag walked, one region's fewest instructions per step
  match regions:
    case Nil{}:
      acc
    case Con{h, t}:
      part1.go(t, answer.mul(acc, region.sum(h)))

def part1(s: String) -> String:
  # the product of the regions' fewest instructions, in decimal
  big.show(part1.go(regions.of(s), Big{0, 0, 0, 1}))

# ---- the laws' faces ---------------------------------------------------------------

def region.at.got(got: Maybe<&2, List<&2, String>>) -> List<&2, String>:
  # List.get's answer: the region's rows
  match got:
    case Some{lines}:
      lines
    case None{}:
      Nil{}    # dead: the laws' texts hold their regions

def region.at(s: String, i: U32) -> List<&2, String>:
  # the i-th region's rows, scan order - the laws' face
  region.at.got(List.get(&2, List<&2, String>, regions.scan(s), U32.to_nat(i)))

def region.sum.at(s: String, i: U32) -> U32:
  # the i-th region's fewest instructions - the laws' face
  region.sum(region.at(s, i))

def robot.dist.face(got: Set() & Set() & List<&2, U32> & U32, i: U32) -> U32:
  # the built region beside the robot index: the i-th robot's walk
  match got:
    case (walls, (shelters, (robots, w))):
      dist.got(robot.at(robots, walls, shelters, w, U32.to_nat(i)))

def robot.dist.at(s: String, i: U32) -> U32:
  # the first region's i-th robot's walk (scan order) - the laws' face
  robot.dist.face(region.build(region.at(s, 0)), i)

# ---- part 2: the broadcast search ---------------------------------------------------
#
# Broadcast mode: one instruction reaches EVERY robot of the region at
# once - each robot moves one step unless a crystal blocks it (then it
# waits), and a robot on a shelter follows instructions too: it leaves
# when it can. The answer per region is the fewest instructions that
# land every robot on its own shelter simultaneously.
#
# The model: the joint state is the tuple of the robots' positions,
# one Char each, spelled in robot order. Every instruction moves it
# deterministically (the robots never meet: their components are
# sealed), so the answer is the goal state's own breadth-first depth.
# The first draft carried completion profiles (deleted: they saved no
# states - PARALLEL.md's retrospective); the second spelled plain
# forward BFS with parallel calls (it worked, but the dominant region
# walks tens of millions of states - over an hour compiled).
#
# The shipped search is A*. Each robot's own BFS distance to its
# shelter is precomputed into ONE shared array - robot i's distances
# at the offset i * cap (its component is a corridor maze, tiny) -
# and a state's bound is the FARTHEST robot's own distance -
# admissible, since one instruction moves each robot at most one step
# of its own distance. A* expands only what the bound leaves within
# the answer: measured in Python on the real input, the dominant
# region collapses from tens of millions of states to tens of
# thousands, the same answers region by region. The bound also orders
# the queue for free: a step raises g by one and moves h by at most
# one, so f = g + h never falls - the priority queue is a ring of
# THREE buckets (f, f+1, f+2) that turns when cur empties.
#
# The goal is caught at PUSH time: a successor that IS the goal state
# records its depth in the state's `best` field and its word - the
# letters that reached it - in `solved`, and pushes nothing; every
# other push with f at or past `best` is suppressed (nothing at
# f >= best can beat it, and the optimal path rides at f = best
# exactly, pushed before best was set). The ring empties once f
# catches up with best - the answer is best and the word, an empty
# ring with no best the dead unreachable case (sealed components
# always reach their shelters). Visited marks at pop, never at push:
# a state first pushed along a dearer f may be re-pushed along a
# cheaper one before it pops. All verdicts ride as arguments
# (Bool.pick folds them into values), so the loop is one recursive def
# over leaves - the regions themselves still spell each other as
# parallel calls.
#
# The word: every entry carries its path's letters, consed in reverse
# (Strings are Data: one shared node per push, the parent's tail
# shared) - the first goal push is an optimal one, and its word,
# turned around once at the ring's end, is the region's solving
# sequence (`bc.word`, the viz's face).

type Entry is Data:
  Ent{key: String, g: U32, h: U32, word: String}

def step.at.got(p: U32, p2: U32, got: Set() & Bool) -> Set() & U32:
  # the walls' verdict beside the walls themselves: a crystal keeps the
  # robot where it stands, an open cell takes it
  match got:
    case (walls, True{}):
      (walls, p)
    case (walls, False{}):
      (walls, p2)

def step.at(walls: Set(), +w: U32, +p: U32, d: U32) -> Set() & U32:
  # one robot, one letter (0 U, 1 D, 2 L, 3 R): the neighbor cell if
  # it is open, the same cell if it is a crystal - the broadcast's
  # wait; p and w each feed the candidate and the verdict, so +
  match d:
    case 0:
      step.at.got(p, (p - w : U32), Set.has(walls, key.of((p - w : U32))))
    case 1:
      step.at.got(p, (p + w : U32), Set.has(walls, key.of((p + w : U32))))
    case 2:
      step.at.got(p, (p - 1 : U32), Set.has(walls, key.of((p - 1 : U32))))
    case 3:
      step.at.got(p, (p + 1 : U32), Set.has(walls, key.of((p + 1 : U32))))
    case _:
      (walls, p)    # dead: the letters are 0-3

def bc.key.of(chars: List<&2, Char>, acc: String) -> String:
  # the char bag turned around into the state's key: robot order
  match chars:
    case Nil{}:
      acc
    case Con{h, t}:
      bc.key.of(t, SCon{h, acc})

def bc.rev(s: String, acc: String) -> String:
  # the string's chars consed onto the accumulator: it turns around
  match s:
    case SNil{}:
      acc
    case SCon{h, t}:
      bc.rev(t, SCon{h, acc})

def bc.move.step(acc: List<&2, Char>, got: Set() & U32) -> Set() & List<&2, Char>:
  # one robot's verdict: its new position consed onto the bag
  match got:
    case (walls2, p2):
      (walls2, Con{Chr{p2}, acc})

def bc.move.go(s: String, +w: U32, +d: U32, st: Set() & List<&2, Char>) -> Set() & List<&2, Char>:
  # the state's chars walked, every robot moved by the letter, the
  # new positions consed onto the bag (reversed: the key turns it
  # around)
  match s st:
    case SNil{}, done:
      done
    case SCon{Chr{p}, t}, (walls, acc):
      bc.move.go(t, w, d, bc.move.step(acc, step.at(walls, w, p, d)))

def bc.move.key(got: Set() & List<&2, Char>) -> Set() & String:
  # the moved chars beside the walls: the key turned around
  match got:
    case (walls2, chars):
      (walls2, bc.key.of(chars, SNil{}))

def bc.move(walls: Set(), w: U32, s: String, d: U32) -> Set() & String:
  # the state under one letter: the new key (robot order) beside the
  # walls
  bc.move.key(bc.move.go(s, w, d, (walls, Nil{})))

# ---- the bound: each robot's own distance to its shelter -----------------------

def bc.hmax(a: U32, +b: U32, got: Bool) -> U32:
  # the larger of two, by the verdict
  match got:
    case True{}:
      b
    case False{}:
      a

def bc.cap.one(k: String, +acc: U32) -> U32:
  # one wall's flat index into the running maximum
  match k:
    case SCon{Chr{+c}, r}:
      bc.hmax(acc, c, U32.is_lt(acc, c))
    case _:
      acc    # dead: the wall keys are one char

def bc.cap(keys: List<&2, String>, acc: U32) -> U32:
  # the largest flat index among the walls (the bottom-right border
  # wall): the distance array's capacity is one past it
  match keys:
    case Nil{}:
      acc
    case Con{k, t}:
      bc.cap(t, bc.cap.one(k, acc))

def depth.step(+p: Nat, small: Bool, +cap: U32, +max: U32, depth: Nat) -> Nat:
  # the depth of the power-of-two block that holds max entries whole
  match p small:
    case 0n, _:
      depth
    case 1n+q, True{}:
      +c2 : U32 = (cap + cap : U32)
      depth.step(q, U32.is_lt(c2, max), c2, max, (1n + depth : Nat))
    case 1n+q, False{}:
      depth

def array.depth(+max: U32) -> Nat:
  # the depth of the power-of-two array that holds the region whole
  # (guide/lessons.md, rule 7. 32 doublings bound every U32 length)
  depth.step(32n, U32.is_lt(1, max), 1, max, 0n)

def bc.zero(cap: U32) -> Array<U32>:
  # the fresh zeroed block at the capacity the walls demand
  depth : Nat = array.depth(cap)
  [0 : U32^depth]

def bc.count(chars: List<&2, Char>, acc: U32) -> U32:
  # the bag's length
  match chars:
    case Nil{}:
      acc
    case Con{h, t}:
      bc.count(t, (acc + 1 : U32))

def bc.dist.read(walls: Set(), next: List<&2, U32>, +v: U32, +off: U32, +q: U32, got: Array<U32> & U32) -> Set() & Array<U32> & List<&2, U32>:
  # the array's verdict beside the array it read: a zero cell is
  # fresh - stored at the robot's offset and consed onto the next
  # level; anything else was seen at a nearer level
  match got:
    case (arr2, 0):
      (walls, (Array.set(U32, arr2, (off + q : U32), v), Con{q, next}))
    case (arr2, _):
      (walls, (arr2, next))

def bc.dist.wall(arr: Array<U32>, next: List<&2, U32>, +v: U32, +off: U32, +q: U32, got: Set() & Bool) -> Set() & Array<U32> & List<&2, U32>:
  # the walls' verdict beside the walls themselves: a crystal leaves
  # the neighbor alone; an open cell is read
  match got:
    case (walls2, True{}):
      (walls2, (arr, next))
    case (walls2, False{}):
      bc.dist.read(walls2, next, v, off, q, Array.get(U32, arr, (off + q : U32)))

def bc.dist.cell(st: Set() & Array<U32> & List<&2, U32>, +v: U32, +off: U32, +q: U32) -> Set() & Array<U32> & List<&2, U32>:
  # one neighbor q: a crystal skipped, a seen cell skipped, a fresh
  # one stored at v and consed onto the next level
  match st:
    case (walls, (arr, next)):
      bc.dist.wall(arr, next, v, off, q, Set.has(walls, key.of(q)))

def bc.dist.n1(+v: U32, +off: U32, +p: U32, st: Set() & Array<U32> & List<&2, U32>) -> Set() & Array<U32> & List<&2, U32>:
  # the cell's last neighbor: right
  bc.dist.cell(st, v, off, (p + 1 : U32))

def bc.dist.n2(+v: U32, +off: U32, +p: U32, st: Set() & Array<U32> & List<&2, U32>) -> Set() & Array<U32> & List<&2, U32>:
  # then left
  bc.dist.n1(v, off, p, bc.dist.cell(st, v, off, (p - 1 : U32)))

def bc.dist.n3(+w: U32, +v: U32, +off: U32, +p: U32, st: Set() & Array<U32> & List<&2, U32>) -> Set() & Array<U32> & List<&2, U32>:
  # then down
  bc.dist.n2(v, off, p, bc.dist.cell(st, v, off, (p + w : U32)))

def bc.dist.n4(+w: U32, +v: U32, +off: U32, +p: U32, st: Set() & Array<U32> & List<&2, U32>) -> Set() & Array<U32> & List<&2, U32>:
  # one cell's four neighbors, one chained visit each: up first
  bc.dist.n3(w, v, off, p, bc.dist.cell(st, v, off, (p - w : U32)))

def bc.dist.walk(fuel: Nat, cells: List<&2, U32>, +w: U32, +v: U32, +off: U32, st: Set() & Array<U32> & List<&2, U32>) -> Set() & Array<U32>:
  # one level of the shelter's component walked, every cell's
  # neighbors judged; an empty level with an empty next level is the
  # whole component valued, otherwise the next level walks at v + 1.
  # The fuel bounds the walk (a component's cells and levels)
  match fuel cells:
    case 0n, _:
      match st:
        case (walls, (arr, next)):
          (walls, arr)                  # dead: the fuel bounds the walk
    case 1n+q, Con{p, t}:
      bc.dist.walk(q, t, w, v, off, bc.dist.n4(w, v, off, p, st))
    case 1n+q, Nil{}:
      match st:
        case (walls, (arr, next)):
          match next:
            case Nil{}:
              (walls, arr)              # done: the component valued
            case Con{x, t2}:
              bc.dist.walk(q, next, w, (v + 1 : U32), off, (walls, (arr, Nil{})))

def bc.dist.build(walls: Set(), arr: Array<U32>, +w: U32, +shelter: U32, +off: U32) -> Set() & Array<U32>:
  # one robot's own distances into its slice of the shared array: a
  # breadth-first walk from its shelter over its sealed component,
  # every cell stored with its distance + 1 (0 the sentinel for unseen
  # and unreachable cells), the walls handed back for the next robot
  bc.dist.walk(65536n, Con{shelter, Nil{}}, w, 2, off, (walls, (Array.set(U32, arr, (off + shelter : U32), 1), Nil{})))

def bc.dists(goals: List<&2, Char>, +w: U32, +cap: U32, +off: U32, got: Set() & Array<U32>) -> Set() & Array<U32>:
  # every robot's shelter walked, one slice of the shared array per
  # robot (the bag reversed: the last robot's slice first, the offset
  # stepping down by the capacity), the built slice riding as the
  # computed argument
  match goals got:
    case Nil{}, done:
      done
    case Con{Chr{s}, t}, (walls, arr):
      bc.dists(t, w, cap, (off - cap : U32), bc.dist.build(walls, arr, w, s, off))

def bc.hval.go(key: String, +cap: U32, +off: U32, +m: U32, got: Array<U32> & U32) -> Array<U32> & U32:
  # the state's chars against the robots' slices in lockstep, each
  # read riding as the computed argument: the maximum of the robots'
  # own distances (stored +1), the array handed back
  match key got:
    case SNil{}, (arr, +v):
      (arr, bc.hmax(m, v, U32.is_lt(m, v)))
    case SCon{Chr{c}, t}, (arr, +v):
      bc.hval.go(t, cap, (off + cap : U32), bc.hmax(m, v, U32.is_lt(m, v)), Array.get(U32, arr, (off + c : U32)))

def bc.hval(key: String, arr: Array<U32>, +cap: U32) -> Array<U32> & U32:
  # the state's lower bound: the farthest robot's own distance
  bc.hval.go(key, cap, 0, 0, (arr, 0))

# ---- the ring: three buckets, f, f+1 and f+2 ------------------------------------

def bc.lc(d: U32) -> Char:
  # the letter's spelling: the instruction word's char
  match d:
    case 0:
      'U'
    case 1:
      'D'
    case 2:
      'L'
    case _:
      'R'

def bc.bucket(delta: U32, +key2: String, +g2: U32, +h2: U32, +word2: String, cur: List<&2, Entry>, nxt: List<&2, Entry>, nxt2: List<&2, Entry>, best: U32, solved: String, visited: Set(), arr: Array<U32>, walls: Set()) -> List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set():
  # the successor's bucket by its offset from the current f: cur, next
  # or next2. A step raises g by one and moves the bound by at most
  # one, so the offset is 0, 1 or 2 - a bigger one is the dead
  # impossible case
  match delta:
    case 0:
      (Con{Ent{key2, g2, h2, word2}, cur}, (nxt, (nxt2, (best, (solved, (visited, (arr, walls)))))))
    case 1:
      (cur, (Con{Ent{key2, g2, h2, word2}, nxt}, (nxt2, (best, (solved, (visited, (arr, walls)))))))
    case 2:
      (cur, (nxt, (Con{Ent{key2, g2, h2, word2}, nxt2}, (best, (solved, (visited, (arr, walls)))))))
    case _:
      (cur, (nxt, (nxt2, (best, (solved, (visited, (arr, walls)))))))    # dead: unreachable

def bc.push.hit(+g: U32, +word: String, +lc: Char, cur: List<&2, Entry>, nxt: List<&2, Entry>, nxt2: List<&2, Entry>, +best: U32, +solved: String, visited: Set(), arr: Array<U32>, walls: Set(), record: Bool) -> List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set():
  # the goal's own push: when it improves best (or sets it), its depth
  # is recorded in best and its path's letters - the parent's word
  # with this letter consed on - in solved; the entry itself pushes
  # nothing
  match record:
    case True{}:
      (cur, (nxt, (nxt2, (Bool.pick(U32, U32.is_eq(best, 0), (g + 1 : U32), Bool.pick(U32, U32.is_lt((g + 1 : U32), best), (g + 1 : U32), best)), (SCon{lc, word}, (visited, (arr, walls)))))))
    case False{}:
      (cur, (nxt, (nxt2, (best, (solved, (visited, (arr, walls)))))))

def bc.letter.push(+key2: String, +g: U32, +h: U32, +h2: U32, +word: String, +lc: Char, cur: List<&2, Entry>, nxt: List<&2, Entry>, nxt2: List<&2, Entry>, +best: U32, +solved: String, visited: Set(), arr: Array<U32>, walls: Set(), hit: Bool, allow: Bool) -> List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set():
  # the push verdicts: the goal's own successor records its depth and
  # its word and pushes nothing; a suppressed successor - its f at or
  # past best - pushes nothing; otherwise it conses onto its bucket
  # by its offset, the letter consed onto the parent's word
  match hit allow:
    case True{}, _:
      bc.push.hit(g, word, lc, cur, nxt, nxt2, best, solved, visited, arr, walls, Bool.or(U32.is_eq(best, 0), U32.is_lt((g + 1 : U32), best)))
    case False{}, True{}:
      bc.bucket(((h2 + 1 : U32) - h : U32), key2, (g + 1 : U32), h2, SCon{lc, word}, cur, nxt, nxt2, best, solved, visited, arr, walls)
    case False{}, False{}:
      (cur, (nxt, (nxt2, (best, (solved, (visited, (arr, walls)))))))

def bc.letter.valued(+goal: String, +cap: U32, +g: U32, +h: U32, +word: String, +lc: Char, cur: List<&2, Entry>, nxt: List<&2, Entry>, nxt2: List<&2, Entry>, +best: U32, +solved: String, visited: Set(), walls: Set(), +key2: String, got: Array<U32> & U32) -> List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set():
  # the successor's bound beside the array it read: the goal and
  # suppression verdicts computed, the push decided by a leaf
  match got:
    case (arr2, +h2):
      bc.letter.push(key2, g, h, h2, word, lc, cur, nxt, nxt2, best, solved, visited, arr2, walls, String.eq(key2, goal), Bool.or(U32.is_eq(best, 0), U32.is_lt(((g + 1 : U32) + h2 : U32), best)))

def bc.letter.moved(+goal: String, +cap: U32, +g: U32, +h: U32, +word: String, +lc: Char, cur: List<&2, Entry>, nxt: List<&2, Entry>, nxt2: List<&2, Entry>, +best: U32, +solved: String, visited: Set(), arr: Array<U32>, got: Set() & String) -> List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set():
  # the moved successor beside the walls it rode: valued next
  match got:
    case (walls2, +key2):
      bc.letter.valued(goal, cap, g, h, word, lc, cur, nxt, nxt2, best, solved, visited, walls2, key2, bc.hval(key2, arr, cap))

def bc.letter.one(+w: U32, +goal: String, +cap: U32, +key: String, +g: U32, +h: U32, +word: String, +d: U32, st: List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set()) -> List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set():
  # one successor: the state moved under the letter, valued, pushed to
  # its bucket
  match st:
    case (cur, (nxt, (nxt2, (best, (solved, (visited, (arr, walls))))))):
      bc.letter.moved(goal, cap, g, h, word, bc.lc(d), cur, nxt, nxt2, best, solved, visited, arr, bc.move(walls, w, key, d))

def bc.letters.one(+w: U32, +goal: String, +cap: U32, +key: String, +g: U32, +h: U32, +word: String, st: List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set()) -> List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set():
  # the second successor (letter 1) pushed, then the last
  bc.letter.one(w, goal, cap, key, g, h, word, 0, bc.letter.one(w, goal, cap, key, g, h, word, 1, st))

def bc.letters.two(+w: U32, +goal: String, +cap: U32, +key: String, +g: U32, +h: U32, +word: String, st: List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set()) -> List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set():
  # the third successor (letter 2) pushed, then the remaining two
  bc.letters.one(w, goal, cap, key, g, h, word, bc.letter.one(w, goal, cap, key, g, h, word, 2, st))

def bc.letters.three(+w: U32, +goal: String, +cap: U32, +key: String, +g: U32, +h: U32, +word: String, st: List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set()) -> List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set():
  # the fourth successor (letter 3) pushed, then the remaining three
  bc.letters.two(w, goal, cap, key, g, h, word, bc.letter.one(w, goal, cap, key, g, h, word, 3, st))

def bc.letters(+w: U32, +goal: String, +cap: U32, +key: String, +g: U32, +h: U32, +word: String, st: List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set()) -> List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set():
  # a fresh state: its four successors moved, valued and pushed
  bc.letters.three(w, goal, cap, key, g, h, word, st)

def bc.turn.visited(+w: U32, +goal: String, +cap: U32, +key: String, +g: U32, +h: U32, +word: String, cur: List<&2, Entry>, nxt: List<&2, Entry>, nxt2: List<&2, Entry>, best: U32, solved: String, arr: Array<U32>, walls: Set(), got: Set() & Bool) -> List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set():
  # the visited set's verdict beside the set itself: seen - skipped;
  # fresh - joins the set and expands
  match got:
    case (visited2, True{}):
      (cur, (nxt, (nxt2, (best, (solved, (visited2, (arr, walls)))))))
    case (visited2, False{}):
      bc.letters(w, goal, cap, key, g, h, word, (cur, (nxt, (nxt2, (best, (solved, (Set.add(visited2, key), (arr, walls))))))))

def bc.turn.entry(+w: U32, +goal: String, +cap: U32, e: Entry, cur: List<&2, Entry>, rest: List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set()) -> List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set():
  # the popped entry beside the ring's tail: its key consulted against
  # the visited set
  match e rest:
    case Ent{+key, g, +h, +word}, (nxt, (nxt2, (best, (solved, (visited, (arr, walls)))))):
      bc.turn.visited(w, goal, cap, key, g, h, word, cur, nxt, nxt2, best, solved, arr, walls, Set.has(visited, key))

def bc.process(+w: U32, +goal: String, +cap: U32, st: List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set()) -> List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set():
  # one turn of the ring: the head entry judged and expanded, or the
  # ring turned (next becomes cur, next2 becomes next)
  match st:
    case (Con{e, t}, rest):
      bc.turn.entry(w, goal, cap, e, t, rest)
    case (Nil{}, (nxt, (nxt2, (best, (solved, (visited, (arr, walls))))))):
      (nxt, (nxt2, (Nil{}, (best, (solved, (visited, (arr, walls)))))))

def bc.astar(fuel: Nat, +w: U32, +goal: String, +cap: U32, st: List<&2, Entry> & List<&2, Entry> & List<&2, Entry> & U32 & String & Set() & Array<U32> & Set()) -> U32 & String:
  # the search's closure, one turn of the ring per fuel. An empty ring
  # answers with the best goal push beside its word, turned around -
  # 0 and the empty word the dead unreachable case (sealed components
  # always reach their shelters)
  match fuel st:
    case 0n, _:
      (0, SNil{})                       # dead: the fuel outlasts any search
    case 1n+p, st2:
      match st2:
        case (Nil{}, (Nil{}, (Nil{}, (best, (solved, _))))):
          (best, bc.rev(solved, SNil{}))    # the ring is empty: the answer and its word
        case _:
          bc.astar(p, w, goal, cap, bc.process(w, goal, cap, st2))

# ---- the launch -------------------------------------------------------------------

def bc.launch.h0(walls: Set(), +w: U32, +goal: String, +cap: U32, +start: String, got: Array<U32> & U32) -> U32 & String:
  # the start's bound beside the array it read: the search begins,
  # the start the one entry of the first bucket, best empty, no word
  # solved
  match got:
    case (arr, h0):
      bc.astar(4194304n, w, goal, cap, (Con{Ent{start, 0, h0, SNil{}}, Nil{}}, (Nil{}, (Nil{}, (0, (SNil{}, (Set.new(), (arr, walls))))))))

def bc.launch.arrays(walls: Set(), +w: U32, +goal: String, +cap: U32, +start: String, got: Set() & Array<U32>) -> U32 & String:
  # the region's distance array beside the walls it rode: the start
  # valued
  match got:
    case (walls2, arr):
      bc.launch.h0(walls2, w, goal, cap, start, bc.hval(start, arr, cap))

def bc.launch.seated(+walls: Set(), +w: U32, +goal: String, +goals: List<&2, Char>, +cap: U32, +count: U32, +start: String, seated: Bool) -> U32 & String:
  # an already-seated region answers zero (it holds no robot at all),
  # the empty word; otherwise the distances are built - the last
  # robot's slice first, the offset counting down by the capacity
  match seated:
    case True{}:
      (0, SNil{})
    case False{}:
      bc.launch.arrays(walls, w, goal, cap, start, bc.dists(goals, w, cap, ((count - 1 : U32) * cap : U32), (walls, bc.zero(((count * cap : U32) + cap : U32)))))

def bc.launch.keys(walls: Set(), +w: U32, +goals: List<&2, Char>, cap: U32, +start: String, +goal: String) -> U32 & String:
  # the start and goal keys beside the walls: the seating checked
  bc.launch.seated(walls, w, goal, goals, cap, bc.count(goals, 0), start, String.eq(start, goal))

def bc.launch.spelled(+walls: Set(), +w: U32, cap: U32, rest2: List<&2, Char> & List<&2, Char>) -> U32 & String:
  # the start and goal keys spelled (the bags turn around): the
  # seating checked, the search launched
  match rest2:
    case (+chars, +goals):
      bc.launch.keys(walls, w, goals, cap, bc.key.of(chars, SNil{}), bc.key.of(goals, SNil{}))

def bc.launch.cap(+walls: Set(), +w: U32, rest: Set() & List<&2, Char> & List<&2, Char>) -> U32 & String:
  # the shelters beside the walked bags: the walls' largest index the
  # capacity
  match rest:
    case (shelters, rest2):
      bc.launch.spelled(walls, w, (bc.cap(Set.to_list(walls), 0) + 1 : U32), rest2)

def bc.launched(got: Set() & Set() & List<&2, Char> & List<&2, Char>, +w: U32) -> U32 & String:
  # the walked region: the launch staged, one plain pair per def
  # (guide/dos_and_donts.md, rule 19)
  match got:
    case (walls, rest):
      bc.launch.cap(walls, w, rest)

def bc.one.robot(walls: Set(), shelters: Set(), chars: List<&2, Char>, goals: List<&2, Char>, r: U32, got: Set() & Set() & Set() & U32 & U32) -> Set() & Set() & List<&2, Char> & List<&2, Char>:
  # one robot's walk answer: the robot's position joins the start
  # chars, its shelter the goal chars (both bags: the launch turns
  # them around)
  match got:
    case (walls2, (shelters2, (visited, (dist, shelter)))):
      (walls2, (shelters2, (Con{Chr{r}, chars}, (Con{Chr{shelter}, goals}))))

def bc.setup(robots: List<&2, U32>, +w: U32, st: Set() & Set() & List<&2, Char> & List<&2, Char>) -> Set() & Set() & List<&2, Char> & List<&2, Char>:
  # the robots walked one by one, each walk answering the shelter
  match robots st:
    case Nil{}, done:
      done
    case Con{+r, t}, (+walls, (+shelters, (chars, goals))):
      bc.setup(t, w, bc.one.robot(walls, shelters, chars, goals, r, robot.dist(walls, shelters, w, r)))

def bc.search(got: Set() & Set() & List<&2, U32> & U32) -> U32 & String:
  # the built region searched: its fewest broadcast instructions
  # beside the word that solves it
  match got:
    case (walls, (shelters, (robots, w))):
      +w2 : U32 = w
      bc.launched(bc.setup(robots, w2, (walls, (shelters, (Nil{}, Nil{})))), w2)

def bc.answer.best(got: U32 & String) -> U32:
  # the search's answer pair: the count
  match got:
    case (best, word):
      best

def bc.word.of(got: U32 & String) -> String:
  # the search's answer pair: the word
  match got:
    case (best, +word):
      word

def bc.answer(lines: List<&2, String>) -> U32:
  # the region's fewest broadcast instructions
  bc.answer.best(bc.search(region.build(lines)))

def bc.word(lines: List<&2, String>) -> String:
  # the region's fewest-instruction word - the letters that solve it
  bc.word.of(bc.search(region.build(lines)))

# ---- part 2: the answer, part 2 ------------------------------------------------------

def answers(regions: List<&2, List<&2, String>>) -> List<&2, U32>:
  # every region's broadcast answer: each region's search runs beside
  # the rest - a parallel call, so the regions share the cores
  match regions:
    case Nil{}:
      Nil{}
    case Con{h, t}:
      a as = bc.answer(h) answers(t)
      Con{a, as}

def part2.fold(got: List<&2, U32>, acc: Big) -> Big:
  # the answers folded into the product
  match got:
    case Nil{}:
      acc
    case Con{h, t}:
      part2.fold(t, answer.mul(acc, h))

def part2(s: String) -> String:
  # the product of the regions' fewest broadcast instructions, in decimal
  big.show(part2.fold(answers(regions.of(s)), Big{0, 0, 0, 1}))

def region.broadcast.at(s: String, i: U32) -> U32:
  # the i-th region's fewest broadcast instructions - the laws' face
  bc.answer(region.at(s, i))

def region.word.at(s: String, i: U32) -> String:
  # the i-th region's fewest-instruction word - the viz's face
  bc.word(region.at(s, i))

def words.go(fuel: Nat, +s: String, +i: U32, more: Bool) -> IO(Unit):
  # the regions' words, the fuel bounding the lines (an IO loop's
  # termination needs a shrinking argument, read left to right until
  # it shrinks - guide/examples/files.bend, count_lines): the True
  # verdict prints a line and walks on
  match fuel more:
    case 0n, _:
      IO.pure(Unit, Unit{})                  # dead: the fuel bounds the lines
    case 1n+q, True{}:
      do IO<Unit>:
        IO.print("region " ++ U32.show((i + 1 : U32)) ++ ": " ++ region.word.at(s, i) ++ "\n")
        words.go(q, s, (i + 1 : U32), U32.is_lt((i + 1 : U32), regions.count(s)))
    case 1n+q, False{}:
      IO.pure(Unit, Unit{})

def words.print(+s: String) -> IO(Unit):
  # the regions' words, one line each, the region index spelled
  words.go(U32.to_nat(regions.count(s)), s, 0, True{})

def words.asked(+s: String, asked: Maybe<&1, String>) -> IO(Unit):
  # the optional-words verdict: spelled - the regions' words printed
  match asked:
    case Some{w}:
      words.print(s)
    case None{}:
      IO.pure(Unit, Unit{})

def args.pick.go(args: List<String>, i: U32, st: String & Maybe<&1, String>) -> String & Maybe<&1, String>:
  # the args walked once (a list is affine - one read pays for both
  # picks): the first arg the input path, the second the words flag
  match args i st:
    case Nil{}, _, done:
      done
    case Con{h, t}, 1, (path, flag):
      args.pick.go(t, (i + 1 : U32), (h, flag))
    case Con{h, t}, 2, (path, flag):
      args.pick.go(t, (i + 1 : U32), (path, Some{h}))
    case Con{h, t}, _, (path, flag):
      args.pick.go(t, (i + 1 : U32), (path, flag))

def args.pick(args: List<String>) -> String & Maybe<&1, String>:
  # the input path beside the optional words flag
  args.pick.go(args, 0, ("d10/sample.txt", None{}))

def main.go(got: String & Maybe<&1, String>) -> IO(Unit):
  # the picked args: the expanse read, the answers printed, the words
  # printed when asked
  match got:
    case (path, asked):
      do IO<Unit>:
        +text : String <- H.read_file(path, 100000)
        IO.print("part 1: " ++ part1(text) ++ "\npart 2: " ++ part2(text))
        words.asked(text, asked)

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    main.go(args.pick(args))
