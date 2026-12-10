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
# fresh shelter is the walk's answer, one deeper than the frontier).
# The state is (walls, (visited, (shelters, (next, best)))): the walls
# and shelters are read-only, so they ride INSIDE the state as affine
# moves (a + on a crit-bit tree clones the whole tree at every read -
# d06's lesson) and come back beside the answer for the next robot.
# Fuel bounds the rounds; every level admits at least one cell, so the
# fuel need only outlast the component itself.

def nb.sheltered(walls: Set(), visited: Set(), rest: List<&2, U32> & U32, v: U32, +key: String, +depth: U32, shel: Set() & Bool) -> Set() & Set() & Set() & List<&2, U32> & U32:
  # the shelters' verdict beside the shelters themselves: the fresh cell
  # is a shelter - the walk's answer, one deeper - or a plain cell onto
  # the next frontier; rest is scrutinized before shel, in parameter
  # order, and the key feeds the set and the join, so +
  match rest shel:
    case (next, best), (shelters, True{}):
      (walls, (Set.add(visited, key), (shelters, (Con{v, next}, (depth + 1 : U32)))))
    case (next, best), (shelters, False{}):
      (walls, (Set.add(visited, key), (shelters, (Con{v, next}, best))))

def nb.seen(walls: Set(), rest: Set() & List<&2, U32> & U32, v: U32, +key: String, +depth: U32, seen: Set() & Bool) -> Set() & Set() & Set() & List<&2, U32> & U32:
  # the visited set's verdict beside the visited set: a seen cell
  # changes nothing, a fresh one asks the shelters; rest is scrutinized
  # before seen, in parameter order
  match rest seen:
    case (shelters, rest2), (visited, True{}):
      (walls, (visited, (shelters, rest2)))
    case (shelters, rest2), (visited, False{}):
      nb.sheltered(walls, visited, rest2, v, key, depth, Set.has(shelters, key))

def nb.walled(rest: Set() & Set() & List<&2, U32> & U32, v: U32, +key: String, +depth: U32, seen: Set() & Bool) -> Set() & Set() & Set() & List<&2, U32> & U32:
  # the walls' verdict beside the walls themselves: a crystal never
  # joins, a path or a shelter asks the visited set; rest is
  # scrutinized before seen, in parameter order
  match rest seen:
    case _, (walls, True{}):
      (walls, rest)
    case (visited, rest2), (walls, False{}):
      nb.seen(walls, rest2, v, key, depth, Set.has(visited, key))

def nb.offer(st: Set() & Set() & Set() & List<&2, U32> & U32, +v: U32, +depth: U32) -> Set() & Set() & Set() & List<&2, U32> & U32:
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

def cell.expand(st: Set() & Set() & Set() & List<&2, U32> & U32, +u: U32, +w: U32, +depth: U32) -> Set() & Set() & Set() & List<&2, U32> & U32:
  # one frontier cell's four neighbors offered: right, left, down, up;
  # u, w and depth each feed more than one offer, so +
  nb.offer(nb.offer(nb.offer(nb.offer(st, (u + 1 : U32), depth), (u - 1 : U32), depth), (u + w : U32), depth), (u - w : U32), depth)

def cells.walk(front: List<&2, U32>, +w: U32, +depth: U32, st: Set() & Set() & Set() & List<&2, U32> & U32) -> Set() & Set() & Set() & List<&2, U32> & U32:
  # the frontier walked, one cell's neighbors per step, the fresh cells
  # collecting in the state's fourth field
  match front:
    case Nil{}:
      st
    case Con{u, t}:
      cells.walk(t, w, depth, cell.expand(st, u, w, depth))

def bfs.round(fuel: Nat, +w: U32, +depth: U32, st: Set() & Set() & Set() & List<&2, U32> & U32) -> Set() & Set() & U32:
  # the closure, one level per fuel: each level expands its frontier,
  # the fresh cells one deeper; an empty frontier is the fixpoint, its
  # best the answer. The walls and shelters ride inside the state, so
  # they come back beside the answer - the region's next robot needs
  # them yet. The state comes apart in stages only to look at the
  # frontier, then goes back together piece by piece - one affine move
  # per piece, no copy anywhere
  match fuel st:
    case 0n, (walls, (_, (shelters, (_, best)))):
      (walls, (shelters, best))    # dead: the fuel always outlasts the walk
    case 1n+p, (walls, rest):
      match rest:
        case (visited, rest2):
          match rest2:
            case (shelters, rest3):
              match rest3:
                case (front, best):
                  match front:
                    case Nil{}:
                      (walls, (shelters, best))    # the component is walked out
                    case _:
                      bfs.round(p, w, (depth + 1 : U32), cells.walk(front, w, depth, (walls, (visited, (shelters, (Nil{}, best))))))

def robot.dist(walls: Set(), shelters: Set(), w: U32, +robot: U32) -> Set() & Set() & U32:
  # one robot's walk to its own shelter: the robot seeds the visited
  # set and the frontier at depth zero, and the component's walls and
  # shelters come back beside the distance; the robot spells its own
  # key and rides the frontier, so +
  bfs.round(8192n, w, 0, (walls, (Set.add(Set.new(), key.of(robot)), (shelters, (Con{robot, Nil{}}, 0)))))

def dist.got(got: Set() & Set() & U32) -> U32:
  # the walk's answer beside the sets it rode: the distance alone
  match got:
    case (_, (_, d)):
      d

def robot.at(robots: List<&2, U32>, walls: Set(), shelters: Set(), w: U32, i: Nat) -> Set() & Set() & U32:
  # the i-th robot of the bag (scan order) walked to its shelter, the
  # walls and shelters handed back for the next walk
  match robots i:
    case Con{r, _}, 0n:
      robot.dist(walls, shelters, w, r)
    case Con{_, t}, 1n+p:
      robot.at(t, walls, shelters, w, p)
    case Nil{}, _:
      (walls, (shelters, 0))    # dead: the laws' robots exist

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

def robot.walk.pack(got: Set() & Set() & U32, acc: U32) -> Set() & Set() & U32:
  # one robot's answer beside the sets it rode: the distance joins the
  # sum, the sets go back together
  match got:
    case (walls, (shelters, d)):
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

def part1.mul(acc: Big, sum: U32) -> Big:
  # the region's fewest instructions multiplied in; a sum of zero means
  # the region holds no robot at all (a robot's own cell is no
  # shelter, so a walked robot adds at least one), and a no-robot
  # region never joins the product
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
      part1.go(t, part1.mul(acc, region.sum(h)))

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

# ---- part 2 -------------------------------------------------------------------------

def part2(s: String) -> U32:
  # part 2's statement is not published yet - this stub answers zero
  0

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d10/sample.txt"), 100000)
    IO.print("part 1: " ++ part1(text) ++ "\npart 2: " ++ U32.show(part2(text)))
