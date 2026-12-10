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
# one Char each, spelled in robot order - the state's key. Every
# instruction moves it deterministically (the robots never meet: their
# components are sealed). A breadth-first walk over the joint states
# finds the answer, but the joint space of a twelve-robot region is
# far too large to walk whole. So every first-visited state is scored
# against the robots' completion profiles - per position, the bitmasks
# of the 0-, 1-, 2- and 3-letter suffixes that drive it to its
# shelter, 85 bits as six chars - and a state whose AND-ed profile is
# nonzero completes in that many letters: a candidate depth + min-k,
# always an achievable word. The answer is the least candidate, and
# the walk stops once its depth reaches it (deeper states can only
# answer deeper). The profiles carry exactly the common-suffix
# constraint a backward search would have checked - without the
# backward set (verified against the statement's own regions).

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

def prof.hit(acc: U32, d: U32, hit: Bool) -> U32:
  # bit d joined when the suffix hits the shelter
  match hit:
    case True{}:
      (acc + U32.shln(1, U32.to_nat(d)) : U32)
    case False{}:
      acc

def sim2.step(w: U32, d2: U32, got: Set() & U32) -> Set() & U32:
  match got:
    case (walls2, q):
      step.at(walls2, w, q, d2)

def sim2(walls: Set(), +w: U32, p: U32, d1: U32, d2: U32) -> Set() & U32:
  # two broadcast steps: letter d1 then letter d2
  sim2.step(w, d2, step.at(walls, w, p, d1))

def sim3.step(+w: U32, d2: U32, d3: U32, got: Set() & U32) -> Set() & U32:
  match got:
    case (walls2, q):
      sim2(walls2, w, q, d2, d3)

def sim3(walls: Set(), +w: U32, p: U32, d1: U32, d2: U32, d3: U32) -> Set() & U32:
  # three broadcast steps: d1 then d2 then d3
  sim3.step(w, d2, d3, step.at(walls, w, p, d1))

def prof.m5.step(shelter: U32, letter: U32, acc: U32, got: Set() & U32) -> Set() & U32:
  # one letter's step: its bit when the step lands on the shelter
  match got:
    case (walls2, q):
      (walls2, prof.hit(acc, letter, U32.is_eq(q, shelter)))

def prof.m5.fin(+p: U32, +shelter: U32, acc: U32, got: Set() & U32) -> Set() & U32:
  # letter zero's bit, then the empty suffix's bit 4: the walls ride
  # inside the step's own answer
  match got:
    case (walls2, q):
      (walls2, prof.hit(prof.hit(acc, 0, U32.is_eq(q, shelter)), 4, U32.is_eq(p, shelter)))

def prof.m5.go(fuel: Nat, +w: U32, +p: U32, +shelter: U32, +letter: U32, st: Set() & U32) -> Set() & U32:
  # the one-letter suffixes, one letter per fuel (letter 3 first)
  match fuel st:
    case 0n, (walls2, acc):
      prof.m5.fin(p, shelter, acc, step.at(walls2, w, p, 0))
    case 1n+q, (walls2, acc):
      prof.m5.go(q, w, p, shelter, (letter - 1 : U32), prof.m5.step(shelter, letter, acc, step.at(walls2, w, p, letter)))

def prof.m5(walls: Set(), w: U32, p: U32, shelter: U32) -> Set() & U32:
  # the profile's sixth char: bit d when letter d alone drives p to
  # the shelter (bits 0-3), bit 4 when p already is the shelter
  prof.m5.go(4n, w, p, shelter, 3, (walls, 0))

def prof.m4.one(d2: U32, d1: U32, acc: U32, shelter: U32, got: Set() & U32) -> Set() & U32:
  # one two-letter suffix's verdict: bit (d1 + 4*d2)
  match got:
    case (walls2, q):
      (walls2, prof.hit(acc, ((d1 + (4 * d2 : U32) : U32)), U32.is_eq(q, shelter)))

def prof.m4.d1(fuel: Nat, +w: U32, +p: U32, +shelter: U32, +d2: U32, +d1: U32, st: Set() & U32) -> Set() & U32:
  # one d2 row: the d1 letters, one per fuel (d1 = 3 first)
  match fuel st:
    case 0n, done:
      done
    case 1n+q, (walls2, acc):
      prof.m4.d1(q, w, p, shelter, d2, (d1 - 1 : U32), prof.m4.one(d2, d1, acc, shelter, sim2(walls2, w, p, d1, d2)))

def prof.m4.d2(fuel: Nat, +w: U32, +p: U32, +shelter: U32, +d2: U32, st: Set() & U32) -> Set() & U32:
  # the d2 rows, one per fuel (d2 = 3 first)
  match fuel st:
    case 0n, done:
      done
    case 1n+q, (walls2, acc):
      prof.m4.d2(q, w, p, shelter, d2, prof.m4.d1(4n, w, p, shelter, d2, 3, (walls2, acc)))

def prof.m4(walls: Set(), w: U32, p: U32, shelter: U32) -> Set() & U32:
  # the profile's fifth char: bit (d1 + 4*d2) when the two-letter
  # suffix (d1, d2) drives p to the shelter
  prof.m4.d2(4n, w, p, shelter, 3, (walls, 0))

def prof.m3.one(d2: U32, d1: U32, acc: U32, shelter: U32, got: Set() & U32) -> Set() & U32:
  # one three-letter suffix's verdict: bit (d1 + 4*d2) inside d3's char
  match got:
    case (walls2, q):
      (walls2, prof.hit(acc, ((d1 + (4 * d2 : U32) : U32)), U32.is_eq(q, shelter)))

def prof.m3.d1(fuel: Nat, +w: U32, +p: U32, +shelter: U32, +d3: U32, +d2: U32, +d1: U32, st: Set() & U32) -> Set() & U32:
  # one d2 row: the d1 letters, one per fuel (d1 = 3 first)
  match fuel st:
    case 0n, done:
      done
    case 1n+q, (walls2, acc):
      prof.m3.d1(q, w, p, shelter, d3, d2, (d1 - 1 : U32), prof.m3.one(d2, d1, acc, shelter, sim3(walls2, w, p, d1, d2, d3)))

def prof.m3.d2(fuel: Nat, +w: U32, +p: U32, +shelter: U32, +d3: U32, +d2: U32, st: Set() & U32) -> Set() & U32:
  # one third letter's mask: the d2 rows, one per fuel (d2 = 3 first)
  match fuel st:
    case 0n, done:
      done
    case 1n+q, (walls2, acc):
      prof.m3.d2(q, w, p, shelter, d3, d2, prof.m3.d1(4n, w, p, shelter, d3, d2, 3, (walls2, acc)))

def prof.m3.d3(fuel: Nat, +w: U32, +p: U32, +shelter: U32, +d3: U32, st: Set() & U32) -> Set() & U32:
  # the third letters, one per fuel (d3 = 3 first)
  match fuel st:
    case 0n, done:
      done
    case 1n+q, (walls2, acc):
      prof.m3.d3(q, w, p, shelter, d3, prof.m3.d2(4n, w, p, shelter, d3, 3, (walls2, acc)))

def prof.m3(walls: Set(), w: U32, p: U32, shelter: U32, d3: U32) -> Set() & U32:
  # the profile's first four chars: char d3 holds bit (d1 + 4*d2) when
  # the three-letter suffix (d1, d2, d3) drives p to the shelter
  prof.m3.d3(4n, w, p, shelter, d3, (walls, 0))

def prof.c3.step(+w: U32, +p: U32, +shelter: U32, acc: String, got: Set() & U32) -> Set() & String:
  # one mask consed: the walls handed on beside the grown string
  match got:
    case (walls2, m):
      (walls2, SCon{Chr{m}, acc})

def prof.c3(+fuel: Nat, +w: U32, +p: U32, +shelter: U32, st: Set() & String) -> Set() & String:
  # the four three-letter masks, one per fuel (char j = third letter
  # j): each mask consed onto the string in the pair; the fuel is
  # the scrutinee AND spells the third letter, so +
  match fuel st:
    case 0n, done:
      done                          # the profile complete: chars 0-5 in order
    case 1n+q, (walls2, acc):
      prof.c3(q, w, p, shelter, prof.c3.step(w, p, shelter, acc, prof.m3(walls2, w, p, shelter, (U32.from_nat(fuel) - 1 : U32))))

def prof.c4.step(+w: U32, +p: U32, +shelter: U32, acc: String, got: Set() & U32) -> Set() & String:
  # the fifth char consed: the two-letter mask
  match got:
    case (walls2, m4):
      prof.c3(4n, w, p, shelter, (walls2, SCon{Chr{m4}, acc}))

def prof.c4(walls: Set(), +w: U32, +p: U32, +shelter: U32, acc: String) -> Set() & String:
  prof.c4.step(w, p, shelter, acc, prof.m4(walls, w, p, shelter))

def prof.c5.step(+w: U32, +p: U32, +shelter: U32, got: Set() & U32) -> Set() & String:
  # the sixth char consed: the one-letter and empty-suffix bits
  match got:
    case (walls2, m5):
      prof.c4(walls2, w, p, shelter, SCon{Chr{m5}, SNil{}})

def prof.c5(walls: Set(), +w: U32, +p: U32, +shelter: U32) -> Set() & String:
  prof.c5.step(w, p, shelter, prof.m5(walls, w, p, shelter))

def profile.of(walls: Set(), w: U32, p: U32, shelter: U32) -> Set() & String:
  # the position's completion profile: six chars - the four 16-bit
  # three-letter masks (char j = third letter j), the 16-bit
  # two-letter mask, the one-letter nibble and the empty-suffix bit -
  # the masks consed in reverse so the string comes out in order
  prof.c5(walls, w, p, shelter)

def prof.idx(k: String) -> U32:
  # the key's position: the code of its one char
  match k:
    case SCon{Chr{idx}, SNil{}}:
      idx
    case _:
      0    # dead: every key is one char

def prof.fold.entry(profiles: Map<&2, String>, k: String, got: Set() & String) -> Map<&2, String> & Set():
  # the profile beside the walls it rode: the map entry made
  match got:
    case (walls2, prof):
      (Map.set(&2, String, profiles, k, prof), walls2)

def prof.fold(keys: List<&2, String>, +w: U32, +shelter: U32, st: Map<&2, String> & Set()) -> Map<&2, String> & Set():
  # the component's cells: each key's position gains its profile in
  # the map - the walk's own component, every open cell of it; the
  # key feeds the entry and its position, so +
  match keys st:
    case Nil{}, done:
      done
    case Con{+k, t}, (profiles, walls):
      prof.fold(t, w, shelter, prof.fold.entry(profiles, k, profile.of(walls, w, prof.idx(k), shelter)))

def bc.robot.fold(shelters: Set(), chars: List<&2, Char>, got: Map<&2, String> & Set()) -> Set() & Set() & Map<&2, String> & List<&2, Char>:
  # the component folded: the next robot's state, the walls back from
  # the fold beside the map, the shelters handed on
  match got:
    case (profiles2, walls2):
      (walls2, (shelters, (profiles2, chars)))

def bc.robot.step(r: U32, w: U32, profiles: Map<&2, String>, chars: List<&2, Char>, got: Set() & Set() & Set() & U32 & U32) -> Set() & Set() & Map<&2, String> & List<&2, Char>:
  # one robot's walk answer: the component's profiles filled into the
  # map, the robot's position consed onto the start chars, the state
  # rebuilt for the next robot
  match got:
    case (walls2, rest):
      match rest:
        case (shelters2, rest2):
          match rest2:
            case (visited, rest3):
              match rest3:
                case (dist, shelter):
                  bc.robot.fold(shelters2, Con{Chr{r}, chars}, prof.fold(Set.to_list(visited), w, shelter, (profiles, walls2)))

def bc.profile(robots: List<&2, U32>, +w: U32, st: Set() & Set() & Map<&2, String> & List<&2, Char>) -> Set() & Set() & Map<&2, String> & List<&2, Char>:
  # the robots walked one by one: each robot's component fills the
  # profile map, its position joins the start state's chars (a bag:
  # the launch turns it around); st = (walls, (shelters, (profiles, chars)))
  match robots st:
    case Nil{}, (walls, (shelters, (profiles, chars))):
      (walls, (shelters, (profiles, chars)))
    case Con{+r, t}, (walls, (shelters, (profiles, chars))):
      bc.profile(t, w, bc.robot.step(r, w, profiles, chars, robot.dist(walls, shelters, w, r)))

def bc.key.of(chars: List<&2, Char>, acc: String) -> String:
  # the char bag turned around into the state's key: robot order
  match chars:
    case Nil{}:
      acc
    case Con{h, t}:
      bc.key.of(t, SCon{h, acc})

def bc.mk3(hit: Bool) -> U32:
  # the three-letter masks: three letters complete every robot - or no
  # suffix of at most three letters does (the truncation: 4 answers,
  # its candidate never taken)
  match hit:
    case True{}:
      3
    case False{}:
      4

def bc.mk2(a0: U32, a1: U32, +a2: U32, +a3: U32, +a4: U32, +a5: U32, hit: Bool) -> U32:
  # the two-letter mask: two letters complete every robot
  match hit:
    case True{}:
      2
    case False{}:
      bc.mk3(U32.is_ne(U32.or(U32.or(a0, a1), U32.or(a2, a3)), 0))

def bc.mk1(a0: U32, a1: U32, a2: U32, a3: U32, +a4: U32, a5: U32, hit: Bool) -> U32:
  # the one-letter nibble: a single letter completes every robot
  match hit:
    case True{}:
      1
    case False{}:
      bc.mk2(a0, a1, a2, a3, a4, a5, U32.is_ne(a4, 0))

def bc.mk0(a0: U32, a1: U32, a2: U32, a3: U32, a4: U32, +a5: U32, hit: Bool) -> U32:
  # bit 4 of the sixth char: every robot stands on its shelter - the
  # state needs no suffix at all
  match hit:
    case True{}:
      0
    case False{}:
      bc.mk1(a0, a1, a2, a3, a4, a5, U32.is_ne(U32.and(a5, 15), 0))

def bc.better(depth: U32, best: U32, mk: U32, lt: Bool) -> U32:
  # the candidate: the depth plus the suffix's length
  match lt:
    case True{}:
      (depth + mk : U32)
    case False{}:
      best

def bc.best(real: Bool, +depth: U32, +best: U32, +mk: U32) -> U32:
  # a real completion (a suffix of at most three letters) lowers the
  # best candidate
  match real:
    case True{}:
      bc.better(depth, best, mk, U32.is_lt((depth + mk : U32), best))
    case False{}:
      best

def bc.scored(profiles: Map<&2, String>, +depth: U32, +best: U32, +mk: U32) -> Map<&2, String> & U32:
  # the suffix's length taken: the map handed back beside the best
  (profiles, bc.best(U32.is_le(mk, 3), depth, best, mk))

def bc.score.mk(profiles: Map<&2, String>, a0: U32, a1: U32, a2: U32, a3: U32, got: U32 & U32, depth: U32, best: U32) -> Map<&2, String> & U32:
  # the AND's last pair: the sixth char's bit 4 tested first - the
  # state already every robot's shelter - the char re-bound + to feed
  # both its tests (guide/lessons.md, rule 10's + let)
  match got:
    case (a4, a5):
      +a5b : U32 = a5
      bc.scored(profiles, depth, best, bc.mk0(a0, a1, a2, a3, a4, a5b, U32.is_eq(U32.and(a5b, 16), 16)))

def bc.score.fin(profiles: Map<&2, String>, acc: U32 & U32 & U32 & U32 & U32 & U32, depth: U32, best: U32) -> Map<&2, String> & U32:
  # the AND complete: the fewest common suffix's length beside the map,
  # the accumulator walked to its last pair
  match acc:
    case (a0, rest):
      match rest:
        case (a1, rest2):
          match rest2:
            case (a2, rest3):
              match rest3:
                case (a3, rest4):
                  bc.score.mk(profiles, a0, a1, a2, a3, rest4, depth, best)

def bc.score.and(acc: U32 & U32 & U32 & U32 & U32 & U32, prof: String) -> U32 & U32 & U32 & U32 & U32 & U32:
  # one robot's profile: its six chars AND-ed into the accumulator
  match acc prof:
    case (a0, (a1, (a2, (a3, (a4, a5))))), SCon{Chr{c0}, SCon{Chr{c1}, SCon{Chr{c2}, SCon{Chr{c3}, SCon{Chr{c4}, SCon{Chr{c5}, SNil{}}}}}}}:
      ((U32.and(a0, c0) : U32), ((U32.and(a1, c1) : U32), ((U32.and(a2, c2) : U32), ((U32.and(a3, c3) : U32), ((U32.and(a4, c4) : U32), (U32.and(a5, c5) : U32))))))
    case acc2, _:
      acc2    # dead: every profile is six chars

def bc.score.got(acc: U32 & U32 & U32 & U32 & U32 & U32, got: Map<&2, String> & String) -> Map<&2, String> & U32 & U32 & U32 & U32 & U32 & U32:
  # the map beside one robot's profile: the AND folded, the pair for
  # the next robot
  match got:
    case (profiles2, prof):
      (profiles2, bc.score.and(acc, prof))

def bc.score(s: String, depth: U32, best: U32, st: Map<&2, String> & U32 & U32 & U32 & U32 & U32 & U32) -> Map<&2, String> & U32:
  # the state's robots walked, their profiles AND-ed into the
  # accumulator - the map and the accumulator travel as one pair, the
  # state's chars one per step; the empty state scores
  match s st:
    case SNil{}, (profiles, acc):
      bc.score.fin(profiles, acc, depth, best)
    case SCon{Chr{p}, t}, (profiles, acc):
      bc.score(t, depth, best, bc.score.got(acc, Map.get(String, "", profiles, key.of(p))))

def bc.move.step(w: U32, d: U32, acc: List<&2, Char>, got: Set() & U32) -> Set() & List<&2, Char>:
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
      bc.move.go(t, w, d, bc.move.step(w, d, acc, step.at(walls, w, p, d)))

def bc.move.key(got: Set() & List<&2, Char>) -> Set() & String:
  # the moved chars beside the walls: the key turned around
  match got:
    case (walls2, chars):
      (walls2, bc.key.of(chars, SNil{}))

def bc.move(walls: Set(), w: U32, s: String, d: U32) -> Set() & String:
  # the state under one letter: the new key (robot order) beside the
  # walls
  bc.move.key(bc.move.go(s, w, d, (walls, Nil{})))

def bc.scored.join(walls: Set(), visited: Set(), next: List<&2, String>, +key: String, got: Map<&2, String> & U32) -> Set() & Map<&2, String> & Set() & List<&2, String> & U32 & Bool:
  # the score beside the map it rode: the key consed onto the next
  # frontier, the best candidate kept, the map back from the score
  match got:
    case (profiles2, best):
      (walls, (profiles2, (Set.add(visited, key), (Con{key, next}, (best, True{})))))

def bc.fresh(walls: Set(), profiles: Map<&2, String>, visited: Set(), next: List<&2, String>, depth: U32, +key: String, rest4: U32 & Bool) -> Set() & Map<&2, String> & Set() & List<&2, String> & U32 & Bool:
  # a fresh state: the profile AND walked, the best candidate kept
  match rest4:
    case (best, stop):
      bc.scored.join(walls, visited, next, key, bc.score(key, depth, best, (profiles, (65535, (65535, (65535, (65535, (65535, 65535))))))))

def bc.seen(walls: Set(), profiles: Map<&2, String>, rest3: List<&2, String> & U32 & Bool, depth: U32, key: String, got: Set() & Bool) -> Set() & Map<&2, String> & Set() & List<&2, String> & U32 & Bool:
  # the visited verdict beside the visited set: a seen state changes
  # nothing, a fresh one joins, scores and conses
  match rest3 got:
    case (next, rest4), (visited, True{}):
      (walls, (profiles, (visited, (next, rest4))))
    case (next, rest4), (visited, False{}):
      bc.fresh(walls, profiles, visited, next, depth, key, rest4)

def bc.split(walls: Set(), profiles: Map<&2, String>, rest2: Set() & List<&2, String> & U32 & Bool, depth: U32, +key: String) -> Set() & Map<&2, String> & Set() & List<&2, String> & U32 & Bool:
  # rest2 = the visited set and the rest of the state
  match rest2:
    case (visited, rest3):
      bc.seen(walls, profiles, rest3, depth, key, Set.has(visited, key))

def bc.visited(walls: Set(), rest: Map<&2, String> & Set() & List<&2, String> & U32 & Bool, depth: U32, +key: String) -> Set() & Map<&2, String> & Set() & List<&2, String> & U32 & Bool:
  match rest:
    case (profiles, rest2):
      bc.split(walls, profiles, rest2, depth, key)

def bc.moved(rest: Map<&2, String> & Set() & List<&2, String> & U32 & Bool, depth: U32, got: Set() & String) -> Set() & Map<&2, String> & Set() & List<&2, String> & U32 & Bool:
  # the new key beside the walls: the visited set consulted
  match got:
    case (walls, key):
      bc.visited(walls, rest, depth, key)

def bc.letter(st: Set() & Map<&2, String> & Set() & List<&2, String> & U32 & Bool, w: U32, depth: U32, s: String, d: U32) -> Set() & Map<&2, String> & Set() & List<&2, String> & U32 & Bool:
  # one letter broadcast to one state: the key moved, the visited set
  # consulted, a fresh state scored and consed onto the next frontier
  match st:
    case (walls, rest):
      bc.moved(rest, depth, bc.move(walls, w, s, d))

def bc.state(st: Set() & Map<&2, String> & Set() & List<&2, String> & U32 & Bool, +w: U32, +depth: U32, +s: String) -> Set() & Map<&2, String> & Set() & List<&2, String> & U32 & Bool:
  # one state, four letters - the broadcast's whole branching
  bc.letter(bc.letter(bc.letter(bc.letter(st, w, depth, s, 0), w, depth, s, 1), w, depth, s, 2), w, depth, s, 3)

def bc.states.fin(depth: U32, st: Set() & Map<&2, String> & Set() & List<&2, String> & U32 & Bool) -> Set() & Map<&2, String> & Set() & List<&2, String> & U32 & Bool:
  # the level done: the stop verdict set for the coming round - the
  # best candidate has reached its depth or not
  match st:
    case (walls, (profiles, (visited, (next, (best, stop))))):
      +best2 : U32 = best
      (walls, (profiles, (visited, (next, (best2, U32.is_le(best2, depth))))))

def bc.states(front: List<&2, String>, +w: U32, +depth: U32, st: Set() & Map<&2, String> & Set() & List<&2, String> & U32 & Bool) -> Set() & Map<&2, String> & Set() & List<&2, String> & U32 & Bool:
  # the frontier walked, one state per step, the fresh states
  # collecting in the state's fourth field
  match front:
    case Nil{}:
      bc.states.fin(depth, st)
    case Con{s, t}:
      bc.states(t, w, depth, bc.state(st, w, depth, s))

def bc.round(fuel: Nat, +w: U32, +depth: U32, st: Set() & Map<&2, String> & Set() & List<&2, String> & U32 & Bool) -> U32:
  # the broadcast search's closure, one level per fuel: the level's
  # states moved, scored and collected; the stop verdict (best within
  # the level's depth) ends the search, for deeper states can only
  # answer deeper; an empty frontier ends it too - the joint space is
  # walked out. Fuel bounds the rounds: the fuel need only outlast the
  # answer's letters
  match fuel st:
    case 0n, (_, (_, (_, (_, (best, _))))):
      best                          # dead: the fuel always outlasts the search
    case 1n+p, (walls, rest):
      match rest:
        case (profiles, rest2):
          match rest2:
            case (visited, rest3):
              match rest3:
                case (front, rest4):
                  match front:
                    case Nil{}:
                      match rest4:
                        case (best, stop):
                          best                    # the joint space is walked out
                    case _:
                      match rest4:
                        case (best, stop):
                          match stop:
                            case True{}:
                              best
                            case False{}:
                              bc.round(p, w, (depth + 1 : U32), bc.states(front, w, (depth + 1 : U32), (walls, (profiles, (visited, (Nil{}, (best, True{})))))))

def bc.scored.launch(walls: Set(), +w: U32, +key: String, got: Map<&2, String> & U32) -> U32:
  # the start's score beside the map: the search launched at depth
  # zero, the start visited, its key the first frontier, the map back
  # from the score
  match got:
    case (profiles2, best):
      +best2 : U32 = best
      bc.round(8192n, w, 0, (walls, (profiles2, (Set.add(Set.new(), key), (Con{key, Nil{}}, (best2, U32.is_le(best2, 0)))))))

def bc.keyed(walls: Set(), profiles: Map<&2, String>, +w: U32, +key: String) -> U32:
  # the start state's key: the state scored at depth zero
  bc.scored.launch(walls, w, key, bc.score(key, 0, 4294967295, (profiles, (65535, (65535, (65535, (65535, (65535, 65535))))))))

def bc.launch(got: Set() & Set() & Map<&2, String> & List<&2, Char>, +w: U32) -> U32:
  # the walked region beside the map: the start key spelled from the
  # collected chars (the bag turned around), the search begun
  match got:
    case (walls, (shelters, (profiles, chars))):
      bc.keyed(walls, profiles, w, bc.key.of(chars, SNil{}))

def bc.built(got: Set() & Set() & List<&2, U32> & U32) -> U32:
  # the built region: its robots' profiles filled, the search launched
  match got:
    case (walls, (shelters, (robots, w))):
      +w2 : U32 = w
      bc.launch(bc.profile(robots, w2, (walls, (shelters, (Map.new(&2, String), Nil{})))), w2)

def bc.answer(lines: List<&2, String>) -> U32:
  # the region's fewest broadcast instructions
  bc.built(region.build(lines))

# ---- part 2: the answer, part 2 ------------------------------------------------------

def part2.go(regions: List<&2, List<&2, String>>, acc: Big) -> Big:
  # the region bag walked, one region's broadcast answer per step
  match regions:
    case Nil{}:
      acc
    case Con{h, t}:
      part2.go(t, answer.mul(acc, bc.answer(h)))

def part2(s: String) -> String:
  # the product of the regions' fewest broadcast instructions, in decimal
  big.show(part2.go(regions.of(s), Big{0, 0, 0, 1}))

def region.broadcast.at(s: String, i: U32) -> U32:
  # the i-th region's fewest broadcast instructions - the laws' face
  bc.answer(region.at(s, i))

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d10/sample.txt"), 100000)
    IO.print("part 1: " ++ part1(text) ++ "\npart 2: " ++ part2(text))
