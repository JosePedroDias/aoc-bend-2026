import Base

import ../helpers.bend as H

# https://adventofcode.com/2026/day/12
# Unfathomable Workshop
#
# part 1: the schematic is a book of rooms, each with two diagrams: a
# recursive one (a G x G grid of room names) and a mundane one (a G x G
# grid of walls and floors). The workshop is one recursive deployment of
# room T, expanded 8 times (each name in the current map replaced by
# that room's recursive diagram), then every remaining name deployed
# mundanely - a G^10 x G^10 floor plan far too large to build. The
# answer is the fewest steps from any empty cell of the leftmost column
# to any empty cell of the rightmost column, moving orthogonally.
#
# part 2: there is no question - the statement's second half is the
# story's ending, so this day has one answer.
#
# The plan is never built because it never needs to be. Every mundane
# room has exactly one opening per outer wall and it always sits at the
# wall's middle, so adjacent rooms (and adjacent blocks, at every
# scale) share exactly one door at their middles - a path can only
# pass between them there. Each room is then a four-port gadget, and so
# is each block: D(k, x)[s][t] is the fewest steps from side s's middle
# door to side t's middle door of room x expanded k times.
#
#   D(0, x)    BFS inside the mundane diagram, between the four
#              openings.
#   D(k+1, x)  Dijkstra over the G x G arrangement of x's recursive
#              diagram, each cell contracted to the 4x4 D(k, cell).
#
# The whole workshop is D(9, T) (9 name lookups deep: the 8 expansions
# plus the mundane deployment), and its left and right columns are
# exactly its W and E middle doors, so the answer is D(9, T)[W][E].
# (The entry points are forced: every opening on the map's left edge is
# some room's middle cell, and the maze's optimum passes through the
# top block's own middle doors - the statement's own 40-step and
# 19472200-step examples, and explicit walks at zero and one expansion,
# all agree with this contraction.)
# Distances pass U32's reach, so they ride in Big - two's complement
# 64-bit as two base-2^32 digits (d11's count, trimmed to what this
# day needs: add, compare, spell).
#
# Bend notes: every verdict rides in a pattern - Map.get and Set.has
# answer their state beside the verdict, computed values flow as call
# arguments, and multi-read Data and &2 containers carry + (a + binder
# in a pattern for fields read twice).
#
#   bend d12/run.bend
#   bend d12/run.bend d12/input.txt
#
#   bend d12/PROOF.bend

# ---- the count: two's complement 64-bit, two base-2^32 digits ---------------------

type Big is Data:
  # a count past U32's reach: two's complement 64-bit
  Big{hi: U32, lo: U32}

def big.of(u: U32) -> Big:
  # a U32's own value as a count
  Big{0, u}

def big.add(a: Big, b: Big) -> Big:
  # the two counts added: the low digits summed in U32's own wrap, the
  # carry read off the wrapped sum, the high digits summed with it
  match a b:
    case Big{hi1, +lo1}, Big{+hi2, +lo2}:
      +lo : U32 = (lo1 + lo2 : U32)
      carry : U32 = Bool.to_u32(U32.is_lt(lo, lo1))
      Big{((hi1 + hi2 : U32) + carry : U32), lo}

def big.is.lt(a: Big, b: Big) -> Bool:
  # the counts compared, a < b: distances are non-negative, so the raw
  # digits compare (d11 folded a sign bit only because its counts ran
  # negative)
  match a b:
    case Big{+hi1, +lo1}, Big{+hi2, +lo2}:
      Bool.or(U32.is_lt(hi1, hi2),
        Bool.and(U32.is_eq(hi1, hi2), U32.is_lt(lo1, lo2)))

def big.is.eq(a: Big, b: Big) -> Bool:
  # the counts' equality: both digits equal
  match a b:
    case Big{+hi1, +lo1}, Big{+hi2, +lo2}:
      Bool.and(U32.is_eq(hi1, hi2), U32.is_eq(lo1, lo2))

def big.inf() -> Big:
  # the unreachable distance: 2^64 - 1, a value no real path answers
  Big{4294967295, 4294967295}

def big.is.inf(a: Big) -> Bool:
  # the infinity verdict
  big.is.eq(a, big.inf())

def big.ten(a: Big) -> Big & U32:
  # the count divided by ten, the remainder beside it (d11's long
  # division over 16-bit halves, every step under 2^32)
  match a:
    case Big{+hi, +lo}:
      +d3 : U32 = U32.shrn(hi, 16n)
      +d2 : U32 = U32.and(hi, 65535)
      +d1 : U32 = U32.shrn(lo, 16n)
      +d0 : U32 = U32.and(lo, 65535)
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
      (Big{((q3 * 65536 : U32) + q2 : U32), ((q1 * 65536 : U32) + q0 : U32)}, r0)

def big.step(got: Big & U32, acc: List<&2, U32>) -> Big & List<&2, U32>:
  # one division's answer beside the digit bag: the remainder consed
  match got:
    case (big2, r):
      (big2, Con{r, acc})

def big.digits(fuel: Nat, st: Big & List<&2, U32>) -> List<&2, U32>:
  # the count divided by ten until zero, the digits consed most
  # significant first
  match fuel st:
    case 0n, (_, acc):
      acc                              # dead: fuel outlasts 64 bits
    case 1n+p, (Big{0, 0}, acc):
      acc
    case 1n+p, (big, acc):
      big.digits(p, big.step(big.ten(big), acc))

def big.str.go(ds: List<&2, U32>, acc: String) -> String:
  # the digits, most significant first, walked onto the answer string
  match ds:
    case Nil{}:
      acc
    case Con{h, t}:
      big.str.go(t, (acc ++ U32.show(h)))

def big.show.plain(zero: Bool, a: Big) -> String:
  # the zero verdict: zero never divides, so its bag spells the empty
  # string - zero spells "0"
  match zero:
    case True{}:
      "0"
    case False{}:
      big.str.go(big.digits(24n, (a, Nil{})), "")

def big.is.zero(a: Big) -> Bool:
  # the zero verdict: both digits zero
  match a:
    case Big{+hi, +lo}:
      Bool.and(U32.is_zero(hi), U32.is_zero(lo))

def big.show(+a: Big) -> String:
  # a distance's decimal spelling
  big.show.plain(big.is.zero(a), a)

# ---- the shared kit ---------------------------------------------------------------

def set.has.got(got: Set() & Bool) -> Bool:
  # Set.has answers the set beside its verdict (dos 2)
  match got:
    case (s, has):
      has

def D.get.of(got: Map<&2, Big> & Big) -> Big:
  # the lookup's answer beside the table
  match got:
    case (m2, v):
      v

def D.get(m: Map<&2, Big>, key: String) -> Big:
  # the distance table's answer at a key, infinity when no path exists
  D.get.of(Map.get(Big, big.inf(), m, key))

def D.put(m: Map<&2, Big>, key: String, v: Big) -> Map<&2, Big>:
  # the distance table beside one entry more
  Map.set(&2, Big, m, key, v)

def D.key(name: U32, s: U32, t: U32) -> String:
  # the table's key: one name's one side-to-side slot, in decimal
  U32.show((((name * 16 : U32) + s * 4 : U32) + t : U32))

# ---- the parse -------------------------------------------------------------------
#
# The file is rigid: `Room "X":`, a blank, G recursive rows, a blank, G
# mundane rows, blanks - group after group. The parse walks the
# non-empty lines, hands each group's 2G rows to the room builder, and
# seats every name at an index.

type Room is Data:
  # one room's parsed essence: its recursive diagram as a row-major
  # list of sub-room indices, its mundane diagram as the set of open
  # cells
  Room{subs: List<&2, U32>, opens: Set()}

def lines.push(chars: List<&2, Char>, lines: List<&2, String>) -> List<&2, String>:
  # the finished line: its chars turned around into a string, consed
  # onto the bag; an empty line pushes nothing
  match chars:
    case Nil{}:
      lines
    case _:
      Con{String.from_list(List.reverse(&2, Char, chars)), lines}

def lines.go(s: String, chars: List<&2, Char>, lines: List<&2, String>) -> List<&2, String>:
  # the text walked char by char, a newline ending each line (d11's
  # parse walk - the text is far deeper than a line, so the walk is
  # the tail-recursive one; bend guide pitfalls, runtime rule 6)
  match s:
    case SNil{}:
      lines.push(chars, lines)
    case SCon{'\n', t}:
      lines.go(t, Nil{}, lines.push(chars, lines))
    case SCon{h, t}:
      lines.go(t, Con{h, chars}, lines)

def lines.of(s: String) -> List<&2, String>:
  # the text's non-empty lines, top to bottom
  List.reverse(&2, String, lines.go(s, Nil{}, Nil{}))

def name.of(got: Maybe<&2, Char>) -> Char:
  # String.get's answer unwrapped
  match got:
    case Some{c}:
      c
    case None{}:
      ' '    # dead: every header holds its name

def names.pick(+h: String, +acc: List<&2, Char>) -> List<&2, Char>:
  # one line's name consed when the line is a room header, the line
  # passed by otherwise (a diagram row is never a header: no room is
  # named for a quote)
  Bool.pick(List<&2, Char>, String.starts_with(h, "Room "),
    Con{name.of(String.get(h, 6n)), acc}, acc)

def names.go(lines: List<&2, String>, acc: List<&2, Char>) -> List<&2, Char>:
  # the lines walked: every header's name consed, in room order (the
  # bag turned around at the end)
  match lines:
    case Nil{}:
      List.reverse(&2, Char, acc)
    case Con{h, t}:
      names.go(t, names.pick(h, acc))

def name.idx.go(names: List<&2, Char>, +i: U32, m: Map<&2, U32>) -> Map<&2, U32>:
  # the name table walked: each name seated at its index
  match names:
    case Nil{}:
      m
    case Con{h, t}:
      name.idx.go(t, (i + 1 : U32), Map.set(&2, U32, m, Char.show(h), i))

def names.idx(names: List<&2, Char>) -> Map<&2, U32>:
  # every name's index: the recursive diagrams' lookup table
  name.idx.go(names, 0, Map.new(&2, U32))

def row.len(row: String, n: U32) -> U32:
  # the row's own length
  match row:
    case SNil{}:
      n
    case SCon{_, t}:
      row.len(t, (n + 1 : U32))

def idx.at.of(got: Map<&2, U32> & U32) -> U32:
  # the lookup's answer beside the table
  match got:
    case (idx2, i):
      i

def idx.at(idx: Map<&2, U32>, c: Char) -> U32:
  # the name table's answer for one char
  idx.at.of(Map.get(U32, 0, idx, Char.show(c)))

def subs.go(row: String, +idx: Map<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  # one recursive row walked: each name char seated as its index
  match row:
    case SNil{}:
      acc
    case SCon{h, t}:
      subs.go(t, idx, Con{idx.at(idx, h), acc})

def subs.go.rows(rows: List<&2, String>, +idx: Map<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  # the recursive rows walked, their cells flattened (the reversal is
  # undone by the room builder's turn at the end)
  match rows:
    case Nil{}:
      acc
    case Con{h, t}:
      subs.go.rows(t, idx, subs.go(h, idx, acc))

def cells.go(row: String, +row0: U32, +col: U32, opens: Set()) -> Set():
  # one mundane row walked: the '.' cells seated at p = r*G+c (row0 is
  # the row's first cell's index; col feeds two calls)
  match row:
    case SNil{}:
      opens
    case SCon{'.', t}:
      cells.go(t, row0, (col + 1 : U32), Set.add(opens, U32.show((row0 + col : U32))))
    case SCon{_, t}:
      cells.go(t, row0, (col + 1 : U32), opens)

def rows.go(rows: List<&2, String>, +row0: U32, opens: Set()) -> Set():
  # the mundane rows walked onto the open-cell set
  match rows:
    case Nil{}:
      opens
    case Con{+h, t}:
      rows.go(t, (row0 + row.len(h, 0) : U32), cells.go(h, row0, 0, opens))

def rows.take(n: Nat, rows: List<&2, String>, acc: List<&2, String>) -> List<&2, String> & List<&2, String>:
  # the first n lines of a group, turned around beside the rest
  match n:
    case 0n:
      (List.reverse(&2, String, acc), rows)
    case 1n+p:
      match rows:
        case Nil{}:
          (List.reverse(&2, String, acc), Nil{})    # dead: every group is full
        case Con{h, t}:
          rows.take(p, t, Con{h, acc})

def rooms.room(idx: Map<&2, U32>, recs: List<&2, String>, muns: List<&2, String>) -> Room:
  # the splits' answers built into a room: the recursive rows resolved
  # to indices, the mundane rows to the open-cell set
  Room{List.reverse(&2, U32, subs.go.rows(recs, idx, Nil{})), rows.go(muns, 0, Set.new())}

def rooms.split2(idx: Map<&2, U32>, got: List<&2, String> & List<&2, String>, recs: List<&2, String>, rooms: List<&2, Room>) -> List<&2, String> & List<&2, Room>:
  # the second split's answer beside the first's rows: the room built
  # and consed, the remaining lines paired with the bag
  match got:
    case (muns, rest2):
      (rest2, Con{rooms.room(idx, recs, muns), rooms})

def rooms.split1(g: Nat, idx: Map<&2, U32>, got: List<&2, String> & List<&2, String>, rooms: List<&2, Room>) -> List<&2, String> & List<&2, Room>:
  # the first split's answer: the second split begun on its rest
  match got:
    case (recs, rest1):
      rooms.split2(idx, rows.take(g, rest1, Nil{}), recs, rooms)

def rooms.build(fuel: Nat, +idx: Map<&2, U32>, +g: Nat, st: List<&2, String> & List<&2, Room>) -> List<&2, Room>:
  # the line groups walked as a fuelled loop: header, G recursive rows,
  # G mundane rows - one room per group; the state is the remaining
  # lines beside the rooms bag, and the fuel (the line count) outlasts
  # the groups, so the exhausted lines end the walk
  match fuel st:
    case 0n, (_, rooms):
      List.reverse(&2, Room, rooms)    # dead: the fuel outlasts the groups
    case _, (Nil{}, rooms):
      List.reverse(&2, Room, rooms)
    case 1n+p, (Con{h, t}, rooms):
      rooms.build(p, idx, g, rooms.split1(g, idx, rows.take(g, t, Nil{}), rooms))

def row.of.second(got: Maybe<&2, String>) -> String:
  # List.get's answer unwrapped
  match got:
    case Some{r}:
      r
    case None{}:
      ""    # dead: the schematic holds its rooms

def lines.count(lines: List<&2, String>, n: Nat) -> Nat:
  # the lines counted: the group walk's fuel
  match lines:
    case Nil{}:
      n
    case Con{h, t}:
      lines.count(t, (1n + n : Nat))

def rooms.of(s: String) -> List<&2, Room> & U32 & Map<&2, U32>:
  # the schematic parsed: the rooms in file order, the grid width, the
  # name-index table
  +lines : List<&2, String> = lines.of(s)
  names : List<&2, Char> = names.go(lines, Nil{})
  +idx : Map<&2, U32> = names.idx(names)
  +g : U32 = row.len(row.of.second(List.get(&2, String, lines, 1n)), 0)
  (rooms.build(lines.count(lines, 0n), idx, U32.to_nat(g), (lines, Nil{})), g, idx)

# ---- D0: the mundane rooms' own side-to-side distances ----------------------------
#
# The four portals are the openings at the middle cells: N (0,G/2),
# E (G/2,G-1), S (G-1,G/2), W (G/2,0). D(0, x)[s][t] is the BFS
# distance between the openings, infinity when a wall divides them.

def portal.mid(g: U32) -> U32:
  # the grid's middle index: an opening's offset along its wall
  U32.div(g, 2)

def portal.cell(+g: U32, s: U32) -> U32:
  # side s's opening cell, row-major (+: G feeds several arms)
  match s:
    case 0:
      portal.mid(g)
    case 1:
      ((portal.mid(g) * g : U32) + (g - 1 : U32) : U32)
    case 2:
      (((g - 1 : U32) * g : U32) + portal.mid(g) : U32)
    case _:
      (portal.mid(g) * g : U32)

def open.at(opens: Set(), p: U32) -> Bool:
  # the mundane grid's verdict: p is floor
  set.has.got(Set.has(opens, U32.show(p)))

def cands.s(+l: List<&2, U32>, p: U32, g: U32, ok: Bool) -> List<&2, U32>:
  # the below cell candidate: consed when in bounds (pick 8: the True
  # arm is the cons)
  Bool.pick(List<&2, U32>, ok, Con{(p + g : U32), l}, l)

def cands.n(+l: List<&2, U32>, p: U32, g: U32, ok: Bool) -> List<&2, U32>:
  # the above cell candidate: consed when in bounds
  Bool.pick(List<&2, U32>, ok, Con{(p - g : U32), l}, l)

def cands.e(+l: List<&2, U32>, p: U32, ok: Bool) -> List<&2, U32>:
  # the right cell candidate: consed when in bounds
  Bool.pick(List<&2, U32>, ok, Con{(p + 1 : U32), l}, l)

def cands.w(+l: List<&2, U32>, p: U32, ok: Bool) -> List<&2, U32>:
  # the left cell candidate: consed when in bounds
  Bool.pick(List<&2, U32>, ok, Con{(p - 1 : U32), l}, l)

def cands(+p: U32, +g: U32) -> List<&2, U32>:
  # cell p's orthogonal neighbors: up to four candidates, bounds kept
  +row : U32 = U32.div(p, g)
  +col : U32 = U32.mod(p, g)
  cands.w(
    cands.n(
      cands.e(
        cands.s(Nil{}, p, g, U32.is_lt(row, (g - 1 : U32))),
        p, U32.is_lt(col, (g - 1 : U32))),
      p, g, U32.is_gt(row, 0)),
    p, U32.is_gt(col, 0))

def fresh.cell.open(+c: U32, seen: Set(), acc: List<&2, U32>, got: Set() & Bool) -> Set() & List<&2, U32>:
  # the floor verdict beside the seen set: an open unseen cell joins
  # the set and the next frontier
  match got:
    case (_, True{}):
      (Set.add(seen, U32.show(c)), Con{c, acc})
    case (_, False{}):
      (seen, acc)

def fresh.cell.seen(+c: U32, opens: Set(), seen: Set(), acc: List<&2, U32>, got: Set() & Bool) -> Set() & List<&2, U32>:
  # the seen verdict beside the floor check: a fresh cell's floor
  # checked, an already-seen one passed by
  match got:
    case (_, True{}):
      (seen, acc)
    case (_, False{}):
      fresh.cell.open(c, seen, acc, Set.has(opens, U32.show(c)))

def fresh.cell(+c: U32, opens: Set(), got: Set() & List<&2, U32>) -> Set() & List<&2, U32>:
  # one candidate beside the seen set and the next frontier: an unseen
  # cell's floor checked, a fresh one seated
  match got:
    case (+seen, acc):
      fresh.cell.seen(c, opens, seen, acc, Set.has(seen, U32.show(c)))

def fresh(cs: List<&2, U32>, +opens: Set(), st: Set() & List<&2, U32>) -> Set() & List<&2, U32>:
  # the candidates folded: the open, unseen ones seated into seen and
  # consed onto the next frontier
  match cs:
    case Nil{}:
      st
    case Con{c, t}:
      fresh(t, opens, fresh.cell(c, opens, st))

def d0.expand(cells: List<&2, U32>, +g: U32, +opens: Set(), st: Set() & List<&2, U32>) -> Set() & List<&2, U32>:
  # the frontier's cells folded: each one's fresh candidates seated
  # into seen and consed onto the next frontier - the carried pair is
  # the walk's state, matched beside the shrinking cells
  match cells st:
    case Nil{}, got:
      got
    case Con{p, t}, (seen, acc):
      d0.expand(t, g, opens, fresh(cands(p, g), opens, (seen, acc)))

def hits.try.if(c: U32, dist: U32, t: U32, hits: Map<&2, U32>, hit: Bool, rest: Unit -> Map<&2, U32>) -> Map<&2, U32>:
  # the portal verdict: a portal cell recorded at this depth, the
  # remaining sides walked otherwise (lists.bend's find.if shape)
  match hit:
    case True{}:
      Map.set(&2, U32, hits, U32.show(t), dist)
    case False{}:
      rest(Unit{})

def hits.try(sides: List<&2, U32>, +c: U32, +g: U32, +dist: U32, +hits: Map<&2, U32>) -> Map<&2, U32>:
  # one cell against the four portals: the matching side recorded, the
  # remaining sides walked (the side list is the shrinking argument)
  match sides:
    case Nil{}:
      hits
    case Con{+s, t2}:
      hits.try.if(c, dist, s, hits, U32.is_eq(c, portal.cell(g, s)),
        u => hits.try(t2, c, g, dist, hits))

def sides4() -> List<&2, U32>:
  # the four side indices, for the portal hit walk
  Con{0, Con{1, Con{2, Con{3, Nil{}}}}}

def d0.record(all: List<&2, U32>, cells: List<&2, U32>, opens: Set(), +g: U32, +dist: U32, seen: Set(), hits: Map<&2, U32>) -> BSt:
  # the layer's portal cells recorded; the machine's next state
  # answered with the layer as the new frontier
  match cells:
    case Nil{}:
      BSt{opens, g, dist, all, seen, hits, BmExpand{}}
    case Con{c, t}:
      d0.record(all, t, opens, g, dist, seen, hits.try(sides4(), c, g, dist, hits))

def d0.record.step(g: U32, dist: U32, opens: Set(), seen: Set(), hits: Map<&2, U32>, +next: List<&2, U32>) -> BSt:
  # the layer folded: one record pass answered as the next state
  d0.record(next, next, opens, g, dist, seen, hits)

type BPhase is Data:
  # the D0 machine's steps: every verdict rides in the state so the
  # branches are patterns, not computed scrutinees
  BmExpand{}
  BmExpanded{seen2: Set(), next: List<&2, U32>}
  BmDone{}

type BSt is Data:
  # the D0 machine's whole state
  BSt{opens: Set(), g: U32, dist: U32, frontier: List<&2, U32>, seen: Set(), hits: Map<&2, U32>, phase: BPhase}

def d0.step.expanded(opens: Set(), g: U32, dist: U32, frontier: List<&2, U32>, seen: Set(), hits: Map<&2, U32>, got: Set() & List<&2, U32>) -> BSt:
  # the expansion's answer seated: the carried pair matched on its own
  # parameter, the fresh cells handed to the record pass as the new
  # frontier
  match got:
    case (seen2, next):
      BSt{opens, g, (dist + 1 : U32), frontier, seen, hits, BmExpanded{seen2, next}}

def d0.step(st: BSt) -> BSt:
  # one unit of the D0 walk: a layer expanded, its portal hits
  # recorded, its fresh cells the new frontier
  match st:
    case BSt{+opens, +g, dist, +frontier, +seen, hits, BmExpand{}}:
      d0.step.expanded(opens, g, dist, frontier, seen, hits,
        d0.expand(frontier, g, opens, (seen, Nil{})))
    case BSt{opens, g, dist, frontier, seen, hits, BmExpanded{seen2, next}}:
      match next:
        case Nil{}:
          BSt{opens, g, dist, next, seen2, hits, BmDone{}}
        case _:
          d0.record.step(g, dist, opens, seen2, hits, next)
    case BSt{opens, g, dist, frontier, seen, hits, BmDone{}}:
      BSt{opens, g, dist, frontier, seen, hits, BmDone{}}

def d0.hits.of(st: BSt) -> Map<&2, U32>:
  # the machine's hits table
  match st:
    case BSt{a, b, c, d, e, hits, f}:
      hits

def d0.bfs(fuel: Nat, st: BSt) -> Map<&2, U32>:
  # the machine run until its work is done or its fuel runs out - the
  # done phase stops the walk, so the fuel is a wide-open safety bound
  match fuel st:
    case 0n, _:
      d0.hits.of(st)
    case _, BSt{a, b, c, d, e, hits, BmDone{}}:
      hits
    case 1n+p, _:
      d0.bfs(p, d0.step(st))

def d0.entry(got: Map<&2, U32> & U32, i: U32, s: U32, t: U32, d0: Map<&2, Big>) -> Map<&2, Big>:
  # one hit beside the table: a finite hit seated at (i, s, t), the
  # sentinel passed by
  match got:
    case (_, 4294967295):
      d0
    case (_, v):
      D.put(d0, D.key(i, s, t), big.of(v))

def d0.entries(sides: List<&2, U32>, g: U32, +i: U32, +s: U32, +hits: Map<&2, U32>, +d0: Map<&2, Big>) -> Map<&2, Big>:
  # the hits walked: each side's entry seated (the side list is the
  # shrinking argument)
  match sides:
    case Nil{}:
      d0
    case Con{+t, ts}:
      d0.entries(ts, g, i, s, hits, d0.entry(Map.get(U32, 4294967295, hits, U32.show(t)), i, s, t, d0))

def d0.side(opens: Set(), +g: U32, i: U32, +s: U32, d0: Map<&2, Big>) -> Map<&2, Big>:
  # one room's one source side: the BFS from side s's opening, its
  # hits seated as the (s, .) row (the source cell is the first
  # frontier, already seen, its own hit pre-seated at zero)
  +cell : U32 = portal.cell(g, s)
  hits : Map<&2, U32> = d0.bfs(4000n, BSt{opens, g, 0, Con{cell, Nil{}},
    Set.add(Set.new(), U32.show(cell)),
    Map.set(&2, U32, Map.new(&2, U32), U32.show(s), 0), BmExpand{}})
  d0.entries(sides4(), g, i, s, hits, d0)

def d0.sides(fuel: Nat, +s: U32, +opens: Set(), +g: U32, +i: U32, +d0: Map<&2, Big>) -> Map<&2, Big>:
  # the four source sides walked
  match fuel:
    case 0n:
      d0
    case 1n+p:
      d0.sides(p, (s + 1 : U32), opens, g, i, d0.side(opens, g, i, s, d0))

def d0.room(room: Room, g: U32, i: U32, d0: Map<&2, Big>) -> Map<&2, Big>:
  # one room's four rows seated
  match room:
    case Room{subs, opens}:
      d0.sides(4n, 0, opens, g, i, d0)

def d0.rooms(rooms: List<&2, Room>, +g: U32, +i: U32, +d0: Map<&2, Big>) -> Map<&2, Big>:
  # the rooms walked, each one's sixteen entries seated
  match rooms:
    case Nil{}:
      d0
    case Con{h, t}:
      d0.rooms(t, g, (i + 1 : U32), d0.room(h, g, i, d0))

# ---- one level up: the arrangement graph, the heap, the Dijkstra ------------------

type Edge is Data:
  # one arrangement edge: the node it lands on, beside its weight
  Ed{to: U32, w: Big}

type Heap is Data:
  # a pairing heap of (distance, node) entries
  HEmpty{}
  HNode{k: Big, v: U32, kids: List<&2, Heap>}

def hp.winner(a_first: Bool, a: Heap, b: Heap) -> Heap:
  # the merge's verdict: the smaller key keeps the node, the loser
  # consed onto its kids (the empty arms are unreachable: a winner only
  # runs when both roots exist)
  match a_first:
    case True{}:
      match a:
        case HNode{k, v, ks}:
          HNode{k, v, Con{b, ks}}
        case HEmpty{}:
          b
    case False{}:
      match b:
        case HNode{k, v, ks}:
          HNode{k, v, Con{a, ks}}
        case HEmpty{}:
          a

def hp.merge(a: Heap, b: Heap) -> Heap:
  # two heaps merged: empties pass through, two roots compared
  match a b:
    case HEmpty{}, _:
      b
    case _, HEmpty{}:
      a
    case HNode{+k1, _, _}, HNode{+k2, _, _}:
      hp.winner(big.is.lt(k1, k2), a, b)

def hp.insert(h: Heap, k: Big, v: U32) -> Heap:
  # one entry pushed: the merge of the heap and the singleton
  hp.merge(h, HNode{k, v, Nil{}})

def hp.meld.go(kids: List<&2, Heap>, acc: Heap) -> Heap:
  # the children folded: each one merged into the carried heap
  match kids:
    case Nil{}:
      acc
    case Con{h, t}:
      hp.meld.go(t, hp.merge(acc, h))

def targets.set.one(m: Map<&2, U32>, g: U32, +t: U32) -> Map<&2, U32>:
  # one target node seated at its side's slot
  Map.set(&2, U32, m, U32.show(((portal.cell(g, t) * 4 : U32) + t : U32)), t)

def targets.of(+g: U32) -> Map<&2, U32>:
  # the four portal nodes keyed by node id, valued by side slot
  targets.set.one(targets.set.one(targets.set.one(
    targets.set.one(Map.new(&2, U32), g, 3), g, 2), g, 1), g, 0)

def dij.record(got: Map<&2, U32> & U32, d: Big, found: Map<&2, Big>) -> Map<&2, Big>:
  # the target lookup's answer: a real slot seated with the distance,
  # the sentinel passed by
  match got:
    case (targets2, 4294967295):
      found
    case (targets2, slot):
      Map.set(&2, Big, found, U32.show(slot), d)

def edges.of(got: Map<&2, List<&2, Edge>> & List<&2, Edge>) -> List<&2, Edge>:
  # the lookup's answer beside the adjacency
  match got:
    case (adj2, es):
      es

def edges.adj(adj: Map<&2, List<&2, Edge>>, node: U32) -> List<&2, Edge>:
  # the arrangement's edges out of one node
  edges.of(Map.get(List<&2, Edge>, Nil{}, adj, U32.show(node)))

type DPhase is Data:
  # the Dijkstra machine's steps: every verdict rides in the state so
  # the branches are patterns, not computed scrutinees
  DmPop{}
  DmStale{node: U32, d: Big, stale: Bool}
  DmEdges{edges: List<&2, Edge>, node: U32, d: Big}
  DmRelax{edges: List<&2, Edge>, node: U32, d: Big, to: U32, nd: Big, better: Bool}
  DmDone{}

type DSt is Data:
  # the machine's whole state: the tables beside the phase
  DSt{adj: Map<&2, List<&2, Edge>>, targets: Map<&2, U32>, dist: Map<&2, Big>,
    done: Set(), heap: Heap, found: Map<&2, Big>, phase: DPhase}

def dij.step(st: DSt) -> DSt:
  # one unit of Dijkstra work: a pop, a staleness check, a target hit,
  # or one edge relaxed - each verdict folded into the next phase; the
  # heap is matched before the phase (parameter order: dos 9)
  match st:
    case DSt{+adj, +targets, +dist, +done, heap, +found, phase}:
      match heap phase:
        case _, DmDone{}:
          DSt{adj, targets, dist, done, heap, found, DmDone{}}
        case HEmpty{}, DmPop{}:
          DSt{adj, targets, dist, done, heap, found, DmDone{}}
        case HNode{k, +v, kids}, DmPop{}:
          DSt{adj, targets, dist, done, hp.meld.go(kids, HEmpty{}), found,
            DmStale{v, k, set.has.got(Set.has(done, U32.show(v)))}}
        case _, DmStale{_, _, True{}}:
          DSt{adj, targets, dist, done, heap, found, DmPop{}}
        case _, DmStale{+node, +d, False{}}:
          DSt{adj, targets, dist, Set.add(done, U32.show(node)), heap,
            dij.record(Map.get(U32, 4294967295, targets, U32.show(node)), d, found),
            DmEdges{edges.adj(adj, node), node, d}}
        case _, DmEdges{edges, node, +d}:
          match edges:
            case Nil{}:
              DSt{adj, targets, dist, done, heap, found, DmPop{}}
            case Con{Ed{+to, w}, t}:
              +nd : Big = big.add(d, w)
              DSt{adj, targets, dist, done, heap, found,
                DmRelax{t, node, d, to, nd, big.is.lt(nd, D.get(dist, U32.show(to)))}}
        case _, DmRelax{edges, node, d, +to, +nd, True{}}:
          DSt{adj, targets, D.put(dist, U32.show(to), nd), done, hp.insert(heap, nd, to), found,
            DmEdges{edges, node, d}}
        case _, DmRelax{edges, node, d, to, nd, False{}}:
          DSt{adj, targets, dist, done, heap, found, DmEdges{edges, node, d}}

def dij.found(st: DSt) -> Map<&2, Big>:
  # the machine's answer: the found table
  match st:
    case DSt{a, t, di, dn, h, found, ph}:
      found

def dij.go(fuel: Nat, st: DSt) -> Map<&2, Big>:
  # the machine run until its work is done or its fuel runs out - the
  # done phase stops the walk, so the fuel is a wide-open safety bound
  match fuel st:
    case 0n, _:
      dij.found(st)
    case _, DSt{a, b, c, d, e, found, DmDone{}}:
      found
    case 1n+p, _:
      dij.go(p, dij.step(st))

def dij.of(adj: Map<&2, List<&2, Edge>>, g: U32, targets: Map<&2, U32>, +s: U32) -> Map<&2, Big>:
  # one arrangement's Dijkstra from side s's portal: the found table
  # answers the four slots' distances
  +node : U32 = ((portal.cell(g, s) * 4 : U32) + s : U32)
  dist : Map<&2, Big> = D.put(Map.new(&2, Big), U32.show(node), Big{0, 0})
  dij.go(60000n, DSt{adj, targets, dist, Set.new(), hp.insert(HEmpty{}, Big{0, 0}, node),
    Map.new(&2, Big), DmPop{}})

# ---- one level's table: the arrangement built, four Dijkstras run ------------------

def edges.one.if(w: Big, cell: U32, t: U32, acc: List<&2, Edge>, blocked: Bool) -> List<&2, Edge>:
  # the infinity verdict: a finite weight consed, infinity passed by
  match blocked:
    case True{}:
      acc
    case False{}:
      Con{Ed{((cell * 4 : U32) + t : U32), w}, acc}

def edges.one(dprev: Map<&2, Big>, sub: U32, cell: U32, s: U32, +t: U32, acc: List<&2, Edge>) -> List<&2, Edge>:
  # one in-block edge: the sub-room's own (s, t) distance
  +w : Big = D.get(dprev, D.key(sub, s, t))
  edges.one.if(w, cell, t, acc, big.is.inf(w))

def edges.skip.if(dprev: Map<&2, Big>, sub: U32, cell: U32, s: U32, t: U32, acc: List<&2, Edge>, same: Bool) -> List<&2, Edge>:
  # the same-side verdict: a self edge skipped, the other sides kept
  match same:
    case True{}:
      acc
    case False{}:
      edges.one(dprev, sub, cell, s, t, acc)

def edges.skip(dprev: Map<&2, Big>, sub: U32, cell: U32, +s: U32, +t: U32, acc: List<&2, Edge>) -> List<&2, Edge>:
  # one in-block edge, its same-side skip decided
  edges.skip.if(dprev, sub, cell, s, t, acc, U32.is_eq(s, t))

def cross.pick(+acc: List<&2, Edge>, ok: Bool, edge: Edge) -> List<&2, Edge>:
  # the bounds verdict: the crossing consed when inside
  Bool.pick(List<&2, Edge>, ok, Con{edge, acc}, acc)

def cross.any(acc: List<&2, Edge>, +cell: U32, +g: U32, s: U32) -> List<&2, Edge>:
  # the node's one crossing, its bounds decided by its side
  match s:
    case 0:
      cross.pick(acc, U32.is_gt(U32.div(cell, g), 0),
        Ed{(((cell - g : U32) * 4 : U32) + 2 : U32), big.of(1)})
    case 1:
      cross.pick(acc, U32.is_lt(U32.mod(cell, g), (g - 1 : U32)),
        Ed{(((cell + 1 : U32) * 4 : U32) + 3 : U32), big.of(1)})
    case 2:
      cross.pick(acc, U32.is_lt(U32.div(cell, g), (g - 1 : U32)),
        Ed{(((cell + g : U32) * 4 : U32) + 0 : U32), big.of(1)})
    case _:
      cross.pick(acc, U32.is_gt(U32.mod(cell, g), 0),
        Ed{(((cell - 1 : U32) * 4 : U32) + 1 : U32), big.of(1)})

def node.edges(+dprev: Map<&2, Big>, +sub: U32, +cell: U32, +g: U32, +s: U32) -> List<&2, Edge>:
  # one node's out-edges: up to three in-block ones plus its crossing
  e0 : List<&2, Edge> = edges.skip(dprev, sub, cell, s, 0, Nil{})
  e1 : List<&2, Edge> = edges.skip(dprev, sub, cell, s, 1, e0)
  e2 : List<&2, Edge> = edges.skip(dprev, sub, cell, s, 2, e1)
  e3 : List<&2, Edge> = edges.skip(dprev, sub, cell, s, 3, e2)
  cross.any(e3, cell, g, s)

def adj.cell(+dprev: Map<&2, Big>, +sub: U32, +cell: U32, +g: U32, adj: Map<&2, List<&2, Edge>>) -> Map<&2, List<&2, Edge>>:
  # one cell's four nodes' edge lists seated
  a1 : Map<&2, List<&2, Edge>> = Map.set(&2, List<&2, Edge>, adj, U32.show(((cell * 4 : U32) + 0 : U32)), node.edges(dprev, sub, cell, g, 0))
  a2 : Map<&2, List<&2, Edge>> = Map.set(&2, List<&2, Edge>, a1, U32.show(((cell * 4 : U32) + 1 : U32)), node.edges(dprev, sub, cell, g, 1))
  a3 : Map<&2, List<&2, Edge>> = Map.set(&2, List<&2, Edge>, a2, U32.show(((cell * 4 : U32) + 2 : U32)), node.edges(dprev, sub, cell, g, 2))
  Map.set(&2, List<&2, Edge>, a3, U32.show(((cell * 4 : U32) + 3 : U32)), node.edges(dprev, sub, cell, g, 3))

def adj.build(subs: List<&2, U32>, +dprev: Map<&2, Big>, +g: U32, +cell: U32, adj: Map<&2, List<&2, Edge>>) -> Map<&2, List<&2, Edge>>:
  # the arrangement's adjacency: each cell's four nodes' lists
  match subs:
    case Nil{}:
      adj
    case Con{sub, t}:
      adj.build(t, dprev, g, (cell + 1 : U32), adj.cell(dprev, sub, cell, g, adj))

def lvl.entry.if(v: Big, xi: U32, s: U32, t: U32, dcur: Map<&2, Big>, blocked: Bool) -> Map<&2, Big>:
  # the infinity verdict: a finite found distance seated, infinity
  # passed by
  match blocked:
    case True{}:
      dcur
    case False{}:
      D.put(dcur, D.key(xi, s, t), v)

def lvl.entry(+v: Big, xi: U32, s: U32, t: U32, dcur: Map<&2, Big>) -> Map<&2, Big>:
  # one found distance beside its slot: finite ones seated
  lvl.entry.if(v, xi, s, t, dcur, big.is.inf(v))

def lvl.entries(sides: List<&2, U32>, +found: Map<&2, Big>, +xi: U32, +s: U32, +dcur: Map<&2, Big>) -> Map<&2, Big>:
  # the found table's four slots walked, each one's distance seated (the
  # side list is the shrinking argument)
  match sides:
    case Nil{}:
      dcur
    case Con{+t, ts}:
      lvl.entries(ts, found, xi, s, lvl.entry(D.get(found, U32.show(t)), xi, s, t, dcur))

def lvl.row(adj: Map<&2, List<&2, Edge>>, g: U32, targets: Map<&2, U32>, xi: U32, +s: U32, dcur: Map<&2, Big>) -> Map<&2, Big>:
  # one source side's Dijkstra run and its four entries seated
  lvl.entries(sides4(), dij.of(adj, g, targets, s), xi, s, dcur)

def lvl.rows(fuel: Nat, +s: U32, +adj: Map<&2, List<&2, Edge>>, +g: U32, +targets: Map<&2, U32>, +xi: U32, +dcur: Map<&2, Big>) -> Map<&2, Big>:
  # the four source sides walked
  match fuel:
    case 0n:
      dcur
    case 1n+p:
      lvl.rows(p, (s + 1 : U32), adj, g, targets, xi, lvl.row(adj, g, targets, xi, s, dcur))

def lvl.name(room: Room, xi: U32, dprev: Map<&2, Big>, +g: U32, +targets: Map<&2, U32>, dcur: Map<&2, Big>) -> Map<&2, Big>:
  # one room's arrangement: its adjacency built, four Dijkstras run,
  # sixteen entries seated
  match room:
    case Room{subs, opens}:
      lvl.rows(4n, 0, adj.build(subs, dprev, g, 0, Map.new(&2, List<&2, Edge>)), g, targets, xi, dcur)

def lvl.go(rooms: List<&2, Room>, +dprev: Map<&2, Big>, +g: U32, +targets: Map<&2, U32>, +i: U32, dcur: Map<&2, Big>) -> Map<&2, Big>:
  # the rooms walked, each one's sixteen entries seated
  match rooms:
    case Nil{}:
      dcur
    case Con{h, t}:
      lvl.go(t, dprev, g, targets, (i + 1 : U32), lvl.name(h, i, dprev, g, targets, dcur))

def levels.go(k: Nat, dprev: Map<&2, Big>, +rooms: List<&2, Room>, +g: U32, +targets: Map<&2, U32>) -> Map<&2, Big>:
  # the level's tables computed: k of them, bottom up
  match k:
    case 0n:
      dprev
    case 1n+p:
      levels.go(p, lvl.go(rooms, dprev, g, targets, 0, Map.new(&2, Big)), rooms, g, targets)

# ---- the answers -----------------------------------------------------------------

def t.of.of(got: Map<&2, U32> & U32) -> U32:
  # the lookup's answer beside the table
  match got:
    case (idx2, i):
      i

def t.of(idx: Map<&2, U32>) -> U32:
  # the name table's answer for T
  t.of.of(Map.get(U32, 0, idx, "T"))

def part.n.go(k: Nat, +rooms: List<&2, Room>, +g: U32, +idx: Map<&2, U32>) -> Big:
  # the workshop expanded k times: D(k+1, T)[W][E] - the zeroth is the
  # statement's own warmup, the eighth the day's answer
  D.get(levels.go((k + 1n : Nat), d0.rooms(rooms, g, 0, Map.new(&2, Big)), rooms, g,
    targets.of(g)), D.key(t.of(idx), 3, 1))

def part.n.of(k: Nat, got: List<&2, Room> & U32 & Map<&2, U32>) -> Big:
  # the parse's answers beside the expansion count
  match got:
    case (+rooms, (+g, idx)):
      part.n.go(k, rooms, g, idx)

def part.n(k: Nat, s: String) -> Big:
  # the workshop expanded k times
  part.n.of(k, rooms.of(s))

def part0(s: String) -> Big:
  # the zero-expansions workshop: the arrangement as it stands
  part.n(0n, s)

def part1(s: String) -> Big:
  # the fully expanded workshop's W-to-E distance
  part.n(8n, s)

def part2(s: String) -> Big:
  # the day's second half is the story's ending: there is nothing to
  # compute, and part 1's answer is the day's answer
  part1(s)


def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d12/sample.txt"), 200000)
    p1 : Big = part1(text)
    IO.print("part 1: " ++ big.show(p1)
      ++ "\npart 2: none - the second half is the story's end")
