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
# sealed), so the answer is the goal state's own breadth-first depth -
# a plain forward walk over the joint states, no scoring, no profiles
# (the first draft carried completion profiles; measured, they saved no
# states and cost a normalizer second per cell - see PARALLEL.md's
# retrospective).
#
# The walk is parallel, the way PARALLEL.md documents: crit-bit Sets
# are affine and cannot fork, so each level shares only Data. The
# level's frontier lives as chunk STRINGS - the dedup itself emits the
# fresh states into them, chars and separators, so nothing converts
# anything - and one chunk's four letters expand as four sibling calls
# sharing the chunk string and the walls text (each branch rebuilding
# its own walls from the text: d04's shared-document pattern). The
# candidates then dedup as four sibling calls again, the visited set
# split into four shards by the first position's low bits, each shard
# owned by one sibling. The regions fork the same way: one region's
# search is a redex beside the rest, and HVM runs the siblings
# concurrently.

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

def str.cons(s: String, acc: String) -> String:
  # the string's chars consed onto the accumulator (the order turns
  # around; the parse turns it back)
  match s:
    case SNil{}:
      acc
    case SCon{h, t}:
      str.cons(t, SCon{h, acc})

def walls.text.go(keys: List<&2, String>, acc: String) -> String:
  # the walls' one-char keys concatenated onto the accumulator (a bag:
  # the order never matters)
  match keys:
    case Nil{}:
      acc
    case Con{k, t}:
      walls.text.go(t, str.cons(k, acc))

def walls.text(walls: Set()) -> String:
  # the walls as one Data string - the fork's shared document
  walls.text.go(Set.to_list(walls), SNil{})

def walls.of(text: String, acc: Set()) -> Set():
  # the walls rebuilt from the text: one char, one key
  match text:
    case SNil{}:
      acc
    case SCon{h, t}:
      walls.of(t, Set.add(acc, SCon{h, SNil{}}))

def bc.key.of(chars: List<&2, Char>, acc: String) -> String:
  # the char bag turned around into the state's key: robot order
  match chars:
    case Nil{}:
      acc
    case Con{h, t}:
      bc.key.of(t, SCon{h, acc})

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

def bc.letter.moved(bag: List<&2, String>, got: Set() & String) -> Set() & List<&2, String>:
  # the moved key beside the walls it rode: the candidate consed onto
  # the bag, the state whole for the walk
  match got:
    case (walls2, k2):
      (walls2, Con{k2, bag})

def bc.letter.go(cstr: String, +w: U32, +d: U32, chars: List<&2, Char>, st: Set() & List<&2, String>) -> Set() & List<&2, String>:
  # the chunk string walked: chars collected until the separator,
  # each whole key moved under the letter, the candidate consed onto
  # the bag
  match cstr st:
    case SNil{}, done:
      done
    case SCon{Chr{1}, t}, (walls, bag):
      bc.letter.go(t, w, d, Nil{}, bc.letter.moved(bag, bc.move(walls, w, String.from_list(chars), d)))
    case SCon{h, t}, (walls, bag):
      bc.letter.go(t, w, d, Con{h, chars}, (walls, bag))

def bc.letter.bag(got: Set() & List<&2, String>) -> List<&2, String>:
  # the walked chunk beside the walls it rode: the bag alone
  match got:
    case (_, bag):
      bag

def bc.letter.exp(cstr: String, +text: String, +w: U32, d: U32) -> List<&2, String>:
  # one letter's branch of the fork: the walls rebuilt from the shared
  # text, the whole chunk expanded under the letter
  bc.letter.bag(bc.letter.go(cstr, w, d, Nil{}, (walls.of(text, Set.new()), Nil{})))

def bc.chunk.four(+cstr: String, +text: String, +w: U32) -> List<&2, String> & List<&2, String> & List<&2, String> & List<&2, String>:
  # one chunk's four letters expanded as a parallel call - the first
  # fork: the chunk string and the walls text shared as Data, each
  # branch with its own rebuilt walls. The parallel call notation is
  # what actually forks (a tuple of calls is form A in
  # guide/examples/forks.bend: the runtime demands its components one
  # at a time, one core) - measured there: the notation runs the same
  # four spins 3.9x wide, the tuple runs them sequentially
  b0 b1 b2 b3 = bc.letter.exp(cstr, text, w, 0) bc.letter.exp(cstr, text, w, 1) bc.letter.exp(cstr, text, w, 2) bc.letter.exp(cstr, text, w, 3)
  (b0, (b1, (b2, b3)))

def bc.append(a: List<&2, String>, b: List<&2, String>) -> List<&2, String>:
  # the first bag's candidates consed onto the second
  match a:
    case Nil{}:
      b
    case Con{h, t}:
      Con{h, bc.append(t, b)}

def bc.first(k: String) -> U32:
  # the key's first position - the shard the key belongs to
  match k:
    case SCon{Chr{c}, t}:
      c
    case _:
      0    # dead: the searched keys hold robots

def bc.part.one(k: String, mod: U32, st: List<&2, String> & List<&2, String> & List<&2, String> & List<&2, String>) -> List<&2, String> & List<&2, String> & List<&2, String> & List<&2, String>:
  # the shard's verdict: the candidate consed onto its sub-bag
  match mod st:
    case 0, (b0, (b1, (b2, b3))):
      (Con{k, b0}, (b1, (b2, b3)))
    case 1, (b0, (b1, (b2, b3))):
      (b0, (Con{k, b1}, (b2, b3)))
    case 2, (b0, (b1, (b2, b3))):
      (b0, (b1, (Con{k, b2}, b3)))
    case _, (b0, (b1, (b2, b3))):
      (b0, (b1, (b2, Con{k, b3})))

def bc.part(bag: List<&2, String>, st: List<&2, String> & List<&2, String> & List<&2, String> & List<&2, String>) -> List<&2, String> & List<&2, String> & List<&2, String> & List<&2, String>:
  # the candidates routed to the four shards by the first position's
  # low bits - the visited set's four parts, each owned by one dedup
  match bag st:
    case Nil{}, done:
      done
    case Con{+k, t}, st2:
      bc.part(t, bc.part.one(k, U32.mod(bc.first(k), 4), st2))

def bc.one.emit(shard: Set(), found: Bool, chunks: List<&2, String>, cur: String, fuel: Nat, +k: String) -> Set() & (List<&2, String> & String & Nat) & Bool:
  # the emission: the key's chars and a separator onto the current
  # chunk string, every 1024th fresh key closing it and starting
  # another
  match fuel:
    case 0n:
      (shard, ((Con{cur, chunks}, (str.cons(k, SCon{Chr{1}, SNil{}}), 1023n)), found))
    case 1n+p:
      (shard, ((chunks, (str.cons(k, SCon{Chr{1}, cur}), p)), found))
def bc.one.hit(shard: Set(), out: List<&2, String> & String & Nat, found: Bool, +goal: String, +k: String, hit: Bool) -> Set() & (List<&2, String> & String & Nat) & Bool:
  # a fresh candidate: its goal verdict OR-s into the walk
  match out:
    case (chunks, rest):
      match rest:
        case (cur, fuel):
          bc.one.emit(Set.add(shard, k), Bool.or(found, hit), chunks, cur, fuel, k)

def bc.one.seen(shard: Set(), out: List<&2, String> & String & Nat, found: Bool, +goal: String, +k: String, got: Set() & Bool) -> Set() & (List<&2, String> & String & Nat) & Bool:
  # the shard's verdict beside the shard itself: a seen candidate
  # changes nothing, a fresh one is emitted and goal-checked
  match got:
    case (shard2, True{}):
      (shard2, (out, found))
    case (shard2, False{}):
      bc.one.hit(shard2, out, found, goal, k, String.eq(k, goal))

def bc.one(+shard: Set(), out: List<&2, String> & String & Nat, found: Bool, +goal: String, +k: String) -> Set() & (List<&2, String> & String & Nat) & Bool:
  # one candidate: seen - nothing; fresh - emitted, goal-checked
  bc.one.seen(shard, out, found, goal, k, Set.has(shard, k))

def bc.dedup(bag: List<&2, String>, +goal: String, st: Set() & (List<&2, String> & String & Nat) & Bool) -> Set() & (List<&2, String> & String & Nat) & Bool:
  # the shard's candidates folded, one candidate per step
  match bag st:
    case Nil{}, done:
      done
    case Con{k, t}, (shard, (out, found)):
      bc.dedup(t, goal, bc.one(shard, out, found, goal, k))

def bc.chunk.join(got: (Set() & (List<&2, String> & String & Nat) & Bool) & (Set() & (List<&2, String> & String & Nat) & Bool) & (Set() & (List<&2, String> & String & Nat) & Bool) & (Set() & (List<&2, String> & String & Nat) & Bool), found: Bool) -> (Set() & Set() & Set() & Set()) & (((List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat)) & Bool):
  # the four dedups' answers beside the accumulated verdict: the
  # shards, out streams and founds reassembled (the founds OR-folded)
  match got:
    case ((v0, (o0, f0)), ((v1, (o1, f1)), ((v2, (o2, f2)), (v3, (o3, f3))))):
      ((v0, (v1, (v2, v3))), ((o0, (o1, (o2, o3))), Bool.or(Bool.or(Bool.or(f0, f1), Bool.or(f2, f3)), found)))

def bc.chunk.part(got: List<&2, String> & List<&2, String> & List<&2, String> & List<&2, String>, +goal: String, st: (Set() & Set() & Set() & Set()) & (((List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat)) & Bool)) -> (Set() & Set() & Set() & Set()) & (((List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat)) & Bool):
  # the four sub-bags beside the round state: the dedups forked
  match got st:
    case (s0, (s1, (s2, s3))), ((v0, (v1, (v2, v3))), (outs, found)):
      match outs:
        case (o0, (o1, (o2, o3))):
          d0 d1 d2 d3 = bc.dedup(s0, goal, (v0, (o0, False{}))) bc.dedup(s1, goal, (v1, (o1, False{}))) bc.dedup(s2, goal, (v2, (o2, False{}))) bc.dedup(s3, goal, (v3, (o3, False{})))
          bc.chunk.join((d0, (d1, (d2, d3))), found)

def bc.chunk.bags(got: List<&2, String> & List<&2, String> & List<&2, String> & List<&2, String>, +goal: String, st: (Set() & Set() & Set() & Set()) & (((List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat)) & Bool)) -> (Set() & Set() & Set() & Set()) & (((List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat)) & Bool):
  # the four letter bags beside each other: appended, then routed
  match got:
    case (b0, (b1, (b2, b3))):
      bc.chunk.part(bc.part(bc.append(b0, bc.append(b1, bc.append(b2, b3))), (Nil{}, (Nil{}, (Nil{}, Nil{})))), goal, st)

def bc.chunk(cstr: String, +text: String, +w: U32, +goal: String, st: (Set() & Set() & Set() & Set()) & (((List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat)) & Bool)) -> (Set() & Set() & Set() & Set()) & (((List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat)) & Bool):
  # one chunk: its four letters expanded as four sibling calls, the
  # bags appended and routed to the shards, the four dedups run as
  # four sibling calls in their turn
  bc.chunk.bags(bc.chunk.four(cstr, text, w), goal, st)

def bc.fuse(cstrs: List<&2, String>, +text: String, +w: U32, +goal: String, st: (Set() & Set() & Set() & Set()) & (((List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat)) & Bool)) -> (Set() & Set() & Set() & Set()) & (((List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat)) & Bool):
  # the level's chunk strings walked, one chunk's two forks per step
  match cstrs st:
    case Nil{}, done:
      done
    case Con{c, t}, st2:
      bc.fuse(t, text, w, goal, bc.chunk(c, text, w, goal, st2))

def bc.round(fuel: Nat, +w: U32, +depth: U32, +goal: String, +text: String, st: (Set() & Set() & Set() & Set()) & (((List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat) & (List<&2, String> & String & Nat)) & Bool)) -> U32:
  # the search's closure, one level per fuel: the previous level's
  # out streams open (each partial chunk string closed), the found
  # verdict taken - the goal was produced at this level's depth -
  # then the level fuses, the forks inside. An empty frontier with no
  # verdict is the dead unreachable case (sealed components always
  # reach their shelters)
  match fuel st:
    case 0n, _:
      0                                # dead: the fuel always outlasts the search
    case 1n+p, (shards, (outs, found)):
      match outs:
        case ((Nil{}, (SNil{}, _)), ((Nil{}, (SNil{}, _)), ((Nil{}, (SNil{}, _)), (Nil{}, (SNil{}, _))))):
          match found:
            case True{}:
              depth                    # the frontier is empty, but the goal was found
            case False{}:
              0                         # dead: the frontier empty, the goal unreachable
        case ((c0, (cur0, f0)), ((c1, (cur1, f1)), ((c2, (cur2, f2)), (c3, (cur3, f3))))):
          match found:
            case True{}:
              depth                     # the goal was produced one level down
            case False{}:
              bc.round(p, w, (depth + 1 : U32), goal, text, bc.fuse(bc.append(Con{cur0, c0}, bc.append(Con{cur1, c1}, bc.append(Con{cur2, c2}, Con{cur3, c3}))), text, w, goal, (shards, (((Nil{}, (SNil{}, 1024n)), ((Nil{}, (SNil{}, 1024n)), ((Nil{}, (SNil{}, 1024n)), (Nil{}, (SNil{}, 1024n))))), False{}))))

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

def bc.keyed.seated(walls: Set(), +w: U32, +start: String, +goal: String, seated: Bool) -> U32:
  # an already-seated region answers zero (it holds no robot at all);
  # otherwise the walls become the one shared text and the search
  # begins at depth zero, the start the first frontier
  match seated:
    case True{}:
      0
    case False{}:
      bc.round(8192n, w, 0, goal, walls.text(walls), ((Set.new(), (Set.new(), (Set.new(), Set.new()))), (((Con{str.cons(start, SCon{Chr{1}, SNil{}}), Nil{}}, (SNil{}, 1024n)), ((Nil{}, (SNil{}, 1024n)), ((Nil{}, (SNil{}, 1024n)), (Nil{}, (SNil{}, 1024n))))), False{})))
def bc.keyed(walls: Set(), +w: U32, +start: String, +goal: String) -> U32:
  # the start beside the goal: the seating checked, then the launch
  bc.keyed.seated(walls, w, start, goal, String.eq(start, goal))


def bc.launched(got: Set() & Set() & List<&2, Char> & List<&2, Char>, +w: U32) -> U32:
  # the walked region: the start and goal keys spelled from the char
  # bags (each turned around), the seating checked
  match got:
    case (walls, (shelters, (chars, goals))):
      bc.keyed(walls, w, bc.key.of(chars, SNil{}), bc.key.of(goals, SNil{}))


def bc.built(got: Set() & Set() & List<&2, U32> & U32) -> U32:
  # the built region: its robots' shelters walked, the search launched
  match got:
    case (walls, (shelters, (robots, w))):
      +w2 : U32 = w
      bc.launched(bc.setup(robots, w2, (walls, (shelters, (Nil{}, Nil{})))), w2)

def bc.answer(lines: List<&2, String>) -> U32:
  # the region's fewest broadcast instructions
  bc.built(region.build(lines))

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

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d10/sample.txt"), 100000)
    IO.print("part 1: " ++ part1(text) ++ "\npart 2: " ++ part2(text))
