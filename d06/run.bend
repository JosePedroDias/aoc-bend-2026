import Base

import ../helpers.bend as H
import ../lib/text.bend as lines
import ../lib/bfs.bend as search

# https://adventofcode.com/2026/day/6
#
# Obscured Airfield
#
# part 1: the manual is one line per light - its id, a dash, and the
# ids of the lights it is wired to - and the wires fold into one big
# square grid. A grid's four corner lights are the only ones wired to
# exactly two others, and the light exactly in the middle of the grid
# is the one farthest from its NEAREST corner: near every other light
# some corner sits closer than the half-side, and only the middle is
# a full half-side from all four at once. So the model is a
# multi-source breadth-first walk out of the four corners, and the
# deepest light the walk reaches is the middle.
#
#   bend d06/run.bend
#   bend d06/run.bend d06/input.txt
#
#   bend d06/PROOF.bend

# ---- the parse: one line per light ---------------------------------------
#
# "5-7,6,2" is the light 5 wired to 7, 6 and 2; a wire is an
# undirected pair, so the bag holds each line's targets joined to the
# line's key. A word that is no number - the empty word a trailing
# dash or doubled comma leaves - never joins the bag.

def got.or(got: Maybe<&2, U32>) -> U32:
  # U32.read's answer unwrapped (dos 2; d05's value.got)
  match got:
    case Some{v}:
      v
    case None{}:
      0                 # dead: every id the parse offers is digits

def targets.step(got: Maybe<&2, U32>, k: U32, acc: List<&2, +Sigma<U32, _ => U32>>) -> List<&2, +Sigma<U32, _ => U32>>:
  # one target word joined to its light's wire bag
  match got:
    case Some{v}:
      Con{(k, v), acc}
    case None{}:
      acc               # a word that is no number is no target

def targets.keep(+k: U32, ws: List<&2, String>, acc: List<&2, +Sigma<U32, _ => U32>>) -> List<&2, +Sigma<U32, _ => U32>>:
  # the target words in order, each one a wire from the light; the
  # light feeds every target's wire, so +
  match ws:
    case Nil{}:
      acc
    case Con{h, t}:
      targets.keep(k, t, targets.step(U32.read(h), k, acc))

def line.key(k: Maybe<&2, U32>, ts: String) -> List<&2, +Sigma<U32, _ => U32>>:
  # the light's id beside its targets: its wires, target to key
  match k:
    case Some{id}:
      targets.keep(id, String.split(ts, ','), Nil{})
    case None{}:
      Nil{}            # an unreadable first word: the line holds no wires

def line.parts(ws: List<&2, String>) -> List<&2, +Sigma<U32, _ => U32>>:
  # one line split on its dash: the first word the light's id, the
  # second its comma-separated targets
  match ws:
    case Con{k, Con{ts, _}}:
      line.key(U32.read(k), ts)
    case _:
      Nil{}            # a line without two words holds no wires

def edges.join(es: List<&2, +Sigma<U32, _ => U32>>, acc: List<&2, +Sigma<U32, _ => U32>>) -> List<&2, +Sigma<U32, _ => U32>>:
  # a line's wires consed onto the bag
  match es:
    case Nil{}:
      acc
    case Con{e, t}:
      edges.join(t, Con{e, acc})

def edges.keep(ls: List<&2, String>, acc: List<&2, +Sigma<U32, _ => U32>>) -> List<&2, +Sigma<U32, _ => U32>>:
  # every line's wires onto the bag - a bag, so order never matters
  match ls:
    case Nil{}:
      acc
    case Con{h, t}:
      edges.keep(t, edges.join(line.parts(String.split(h, '-')), acc))

def edges.of(s: String) -> List<&2, +Sigma<U32, _ => U32>>:
  # the manual's whole wire bag: one line per light
  edges.keep(lines.bag(s), Nil{})

def edges.count.go(es: List<&2, +Sigma<U32, _ => U32>>, acc: U32) -> U32:
  # the bag walked, one wire per step
  match es:
    case Nil{}:
      acc
    case Con{h, t}:
      edges.count.go(t, (acc + 1 : U32))

def edges.count(s: String) -> U32:
  # the parse's face for the laws
  edges.count.go(edges.of(s), 0)

# ---- the degrees ------------------------------------------------------------
#
# A wire counts at both of its ends, so the degree map (key: a light's
# decimal spelling, value: its wire count) is the corner detector: the
# corners of a grid are exactly the degree-two lights.

def deg.bump(got: Map<&2, U32> & U32, id: U32) -> Map<&2, U32>:
  # Map.get's answer: the count one higher at the light's key
  match got:
    case (deg, n):
      Map.set(&2, U32, deg, U32.show(id), (n + 1 : U32))

def deg.count(deg: Map<&2, U32>, +id: U32) -> Map<&2, U32>:
  # the wire count one higher at the light; the light spells its key
  # and bumps its own count, so +
  deg.bump(Map.get(U32, 0, deg, U32.show(id)), id)

def deg.edge(deg: Map<&2, U32>, e: +Sigma<U32, _ => U32>) -> Map<&2, U32>:
  # one wire counts at both of its ends
  match e:
    case (a, b):
      deg.count(deg.count(deg, a), b)

def deg.of.edges(es: List<&2, +Sigma<U32, _ => U32>>, deg: Map<&2, U32>) -> Map<&2, U32>:
  match es:
    case Nil{}:
      deg
    case Con{e, t}:
      deg.of.edges(t, deg.edge(deg, e))

def degs.of(s: String) -> Map<&2, U32>:
  deg.of.edges(edges.of(s), Map.new(&2, U32))

# ---- the adjacency ----------------------------------------------------------
#
# The walk needs each light's neighbor list: a Map keyed by the
# light's decimal spelling (a crit-bit tree, one path per look -
# bend guide pitfalls, runtime rule 4), one wire pushing its second end onto
# its first end's list and back.

def adj.push(got: Map<&2, List<&2, U32>> & List<&2, U32>, a: U32, b: U32) -> Map<&2, List<&2, U32>>:
  # Map.get's answer: b consed onto a's neighbor list
  match got:
    case (adj, ns):
      Map.set(&2, List<&2, U32>, adj, U32.show(a), Con{b, ns})

def adj.add(adj: Map<&2, List<&2, U32>>, +a: U32, b: U32) -> Map<&2, List<&2, U32>>:
  # b joins a's neighbor list; a spells its own key, so +
  adj.push(Map.get(List<&2, U32>, Nil{}, adj, U32.show(a)), a, b)

def adj.edge(adj: Map<&2, List<&2, U32>>, e: +Sigma<U32, _ => U32>) -> Map<&2, List<&2, U32>>:
  # one wire joins both of its ends' lists - connections are not
  # directional; each end is a key and a value, so the second end is
  # read twice (a `+` let)
  match e:
    case (+a, +b):
      adj.add(adj.add(adj, b, a), a, b)

def adj.of.edges(es: List<&2, +Sigma<U32, _ => U32>>, adj: Map<&2, List<&2, U32>>) -> Map<&2, List<&2, U32>>:
  match es:
    case Nil{}:
      adj
    case Con{e, t}:
      adj.of.edges(t, adj.edge(adj, e))

def adj.of(s: String) -> Map<&2, List<&2, U32>>:
  adj.of.edges(edges.of(s), Map.new(&2, List<&2, U32>))

def nbrs.count.go(ns: List<&2, U32>, acc: U32) -> U32:
  # a light's neighbor list walked, one neighbor per step
  match ns:
    case Nil{}:
      acc
    case Con{h, t}:
      nbrs.count.go(t, (acc + 1 : U32))

def nbrs.count.got(got: Map<&2, List<&2, U32>> & List<&2, U32>) -> U32:
  # Map.get's answer: the neighbor list's length
  match got:
    case (_, ns):
      nbrs.count.go(ns, 0)

def nbrs.count(s: String, id: U32) -> U32:
  # how many wires meet at the light - the adjacency's face for the
  # laws
  nbrs.count.got(Map.get(List<&2, U32>, Nil{}, adj.of(s), U32.show(id)))

# ---- the corners -------------------------------------------------------------

def corners.step(n: U32, k: String, acc: List<&2, U32>) -> List<&2, U32>:
  # a light of degree exactly two joins the corner bag
  match n:
    case 2:
      Con{got.or(U32.read(k)), acc}
    case _:
      acc

def corners.keep(kvs: List<&2, +Sigma<String, _ => U32>>, acc: List<&2, U32>) -> List<&2, U32>:
  # the degree map's list, the degree-two lights picked out
  match kvs:
    case Nil{}:
      acc
    case Con{(k, n), t}:
      corners.keep(t, corners.step(n, k, acc))

def corners.of(s: String) -> List<&2, U32>:
  corners.keep(Map.to_list(&2, U32, degs.of(s)), Nil{})

def corners.count.go(cs: List<&2, U32>, acc: U32) -> U32:
  # the corner bag walked, one corner per step
  match cs:
    case Nil{}:
      acc
    case Con{h, t}:
      corners.count.go(t, (acc + 1 : U32))

def corners.count(s: String) -> U32:
  # the corner detector's face for the laws
  corners.count.go(corners.of(s), 0)

# ---- the seeds -----------------------------------------------------------------
#
# The walk starts from all four corners at once: each joins the
# visited set, keeps its distance 0, and seeds the first frontier.
# The walk's state is (adj, (visited, (dists, frontier))) - the
# adjacency Map rides INSIDE the state: a crit-bit tree must never
# travel as a + parameter, which clones the whole tree at every read;
# an affine move hands it back beside each answer.

def seed.join(got: Maybe<&2, U32>, adj: Map<&2, List<&2, U32>>, visited: Set(), dists: Map<&2, U32>, next: List<&2, U32>, +key: String) -> Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>:
  # the corner joins at depth 0 - seen, its distance kept, the
  # frontier; the key feeds the set, the map and the read, so +
  match got:
    case Some{id}:
      (adj, (Set.add(visited, key), (Map.set(&2, U32, dists, key, 0), Con{id, next})))
    case None{}:
      (adj, (visited, (dists, next)))
      # dead: the keys are the corners' own spellings

def seed.add(st: Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>, +key: String) -> Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>:
  # one corner offered to the walk's state; the key is read and kept,
  # so +
  match st:
    case (adj, rest):
      match rest:
        case (visited, rest2):
          match rest2:
            case (dists, next):
              seed.join(U32.read(key), adj, visited, dists, next, key)

def seeds.of(cs: List<&2, U32>, st: Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>) -> Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>:
  # every corner offered to the walk's state
  match cs:
    case Nil{}:
      st
    case Con{c, t}:
      seeds.of(t, seed.add(st, U32.show(c)))

# ---- the walk -------------------------------------------------------------------
#
# One level per round: every frontier light's neighbors offered to
# the walk - a fresh one joins the visited set, keeps its distance
# (one deeper than the frontier) and goes on the next frontier; a
# seen one changes nothing. The adjacency Map is read-only here, so
# it travels as a + parameter: a crit-bit tree shares between the
# reads, and Map.get hands the tree back beside the neighbor list.

def bfs.offer.added(visited: Set(), v: U32, key: String, depth: U32, rest: Map<&2, U32> & List<&2, U32>) -> Set() & Map<&2, U32> & List<&2, U32>:
  # the fresh neighbor: kept at its distance, and on the next frontier
  match rest:
    case (dists, next):
      (visited, (Map.set(&2, U32, dists, key, depth), Con{v, next}))

def bfs.offer.verdict(visited: Set(), fresh: Bool, v: U32, +key: String, depth: U32, rest: Map<&2, U32> & List<&2, U32>) -> Set() & Map<&2, U32> & List<&2, U32>:
  # a fresh neighbor joins; a seen one changes nothing; the key feeds
  # the set and the walk below, so +
  match fresh:
    case True{}:
      bfs.offer.added(Set.add(visited, key), v, key, depth, rest)
    case False{}:
      (visited, rest)

def bfs.offer.seen(rest: Map<&2, U32> & List<&2, U32>, v: U32, key: String, depth: U32, seen: Set() & Bool) -> Set() & Map<&2, U32> & List<&2, U32>:
  # the visited set beside its verdict - the walk wants fresh
  match seen:
    case (visited, present):
      bfs.offer.verdict(visited, Bool.not(present), v, key, depth, rest)

def bfs.offer(st: Set() & Map<&2, U32> & List<&2, U32>, v: U32, +key: String, depth: U32) -> Set() & Map<&2, U32> & List<&2, U32>:
  # one neighbor offered: the visited set says whether it is fresh;
  # the key feeds the set and the walk below, so +
  match st:
    case (visited, rest):
      bfs.offer.seen(rest, v, key, depth, Set.has(visited, key))

def bfs.nbrs(ns: List<&2, U32>, +depth: U32, st: Set() & Map<&2, U32> & List<&2, U32>) -> Set() & Map<&2, U32> & List<&2, U32>:
  # one frontier light's neighbors, each offered to the walk; the +
  # on the neighbor lets it spell its key and ride the offer, and the
  # depth feeds every offer
  match ns:
    case Nil{}:
      st
    case Con{+v, t}:
      bfs.nbrs(t, depth, bfs.offer(st, v, U32.show(v), depth))

def bfs.node.got(got: Map<&2, List<&2, U32>> & List<&2, U32>, +depth: U32, rest: Set() & Map<&2, U32> & List<&2, U32>) -> Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>:
  # Map.get's answer: the adjacency handed back beside the neighbor
  # list, the list expanded into the state
  match got:
    case (adj, ns):
      (adj, bfs.nbrs(ns, depth, rest))

def bfs.node(st: Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>, u: U32, depth: U32) -> Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>:
  # one frontier light: its neighbors looked up in the adjacency
  match st:
    case (adj, rest):
      bfs.node.got(Map.get(List<&2, U32>, Nil{}, adj, U32.show(u)), depth, rest)

def bfs.walk(front: List<&2, U32>, +depth: U32, st: Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>) -> Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>:
  # the frontier walked, one light's neighbors per step, the
  # adjacency travelling inside the state the whole way
  match front:
    case Nil{}:
      st
    case Con{u, t}:
      bfs.walk(t, depth, bfs.node(st, u, depth))

def bfs.walk.end(st: Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>) -> Bool & (Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>):
  # the walk's end: the walked state beside its own frontier's verdict,
  # the verdict IS the pattern - each piece spent once
  match st:
    case (adj, (visited, (dists, next))):
      match next:
        case Nil{}:
          (True{}, (adj, (visited, (dists, Nil{}))))
        case Con{h, t}:
          (False{}, (adj, (visited, (dists, Con{h, t}))))

def bfs.state.dists(st: Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>) -> Map<&2, U32>:
  # the closure's answer: the dists
  match st:
    case (_, (_, (dists, _))):
      dists

def bfs.level(depth: U32, st: Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>) -> Bool & (Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>):
  # one level: the state's frontier cleared, then walked at the depth
  # fresh lights land; the next state beside its own verdict
  match st:
    case (adj, (visited, (dists, front))):
      bfs.walk.end(bfs.walk(front, depth, (adj, (visited, (dists, Nil{})))))

def bfs.seed(st: Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>) -> Bool & (Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>):
  # the seed state beside its own frontier's verdict
  match st:
    case (adj, (visited, (dists, front))):
      match front:
        case Nil{}:
          (True{}, (adj, (visited, (dists, Nil{}))))
        case Con{h, t}:
          (False{}, (adj, (visited, (dists, Con{h, t}))))

def bfs.round(fuel: Nat, st: Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>) -> Map<&2, U32>:
  # the closure, one level per fuel - lib/bfs.bend's own skeleton: each
  # level expands its frontier through bfs.level, the fresh neighbors
  # kept one deeper (the seeds answer 0, so the levels start at 1); an
  # empty frontier is the fixpoint, bfs.state.dists its answer, and
  # the fuel need only outlast the levels that admit - every level
  # keeps at least one light, so the fuel bounds the lights themselves
  search.round(~(Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>), ~Map<&2, U32>,
    ~bfs.level, ~bfs.state.dists, fuel, 1, bfs.seed(st))

def dists.walk(adj: Map<&2, List<&2, U32>>, cs: List<&2, U32>) -> Map<&2, U32>:
  # the multi-source walk out of a seed list, the adjacency riding
  # inside the state
  bfs.round(4096n, seeds.of(cs, (adj, (Set.new(), (Map.new(&2, U32), Nil{})))))

def dists.of(+s: String) -> Map<&2, U32>:
  # the multi-source walk out of the corners: every light's distance
  # to its nearest corner; the text feeds both the adjacency and the
  # corner walk, so +
  adj : Map<&2, List<&2, U32>> = adj.of(s)
  corners : List<&2, U32> = corners.of(s)
  bfs.round(4096n, seeds.of(corners, (adj, (Set.new(), (Map.new(&2, U32), Nil{})))))

def dist.got(got: Map<&2, U32> & U32) -> U32:
  # Map.get's answer: the distance beside the map it came from
  match got:
    case (_, d):
      d

def dist.of(s: String, id: U32) -> U32:
  # the light's distance to its nearest corner - the walk's face for
  # the laws
  dist.got(Map.get(U32, 0, dists.of(s), U32.show(id)))

# ---- part 1: the middle light ----------------------------------------------------
#
# The deepest light of the walk - the one whose nearest corner is
# farthest away - is the grid's middle. The distance map's list
# scanned, the farthest (spelling, distance) pair kept, its id read
# back.

def far.best(+a: +Sigma<String, _ => U32>, +b: +Sigma<String, _ => U32>) -> +Sigma<String, _ => U32>:
  # the farther of two (spelling, distance) pairs; is_lt is strict,
  # so a tie keeps a - the champion, the earlier pair (lists.bend's
  # priciest.best)
  match a b:
    case (ka, da), (kb, db):
      Bool.pick(+Sigma<String, _ => U32>, U32.is_lt(da, db), b, a)

def far.go(kvs: List<&2, +Sigma<String, _ => U32>>, best: +Sigma<String, _ => U32>) -> +Sigma<String, _ => U32>:
  # the distance map's list walked, the champion so far
  match kvs:
    case Nil{}:
      best
    case Con{h, t}:
      far.go(t, far.best(best, h))

def far.fin(best: +Sigma<String, _ => U32>) -> U32:
  # the champion's id, read back from its spelling
  match best:
    case (k, _):
      got.or(U32.read(k))

def part1.of(kvs: List<&2, +Sigma<String, _ => U32>>) -> U32:
  match kvs:
    case Nil{}:
      0                # dead: the grid always holds at least the corners
    case Con{h, t}:
      far.fin(far.go(t, h))

def part1(s: String) -> U32:
  # the id of the light exactly in the middle of the grid
  part1.of(Map.to_list(&2, U32, dists.of(s)))

# ---- part 2: the orientation -------------------------------------------------------
#
# The statement pins lights 1, 2 and 3 at given coordinates and asks
# for light 2026's. Distances in a grid are Manhattan distances, so a
# light's cell sits on a diamond around each anchor - but the three
# diamonds can meet in a whole segment (they do for this input's
# target), and the grid's own structure settles what the diamonds
# cannot: the four corner LIGHTS must sit at the grid square's
# corners, each at its anchor distances and its distance to the
# target. The search walks anchor 1's diamond row by row, and every
# candidate cell is checked against every placement of the grid
# square that the anchors allow - a cell survives when some placement
# takes it and all four corners are claimed.

type Rec is Data:
  # one corner light's distances: to the three anchors, and to the target
  Rec{d1: U32, d2: U32, d3: U32, dt: U32}

def u32.diff.le(a: U32, b: U32, le: Bool) -> U32:
  # the smaller subtracted from the bigger
  match le:
    case True{}:
      (b - a : U32)
    case False{}:
      (a - b : U32)

def u32.diff(+a: U32, +b: U32) -> U32:
  # |a - b|, computed once, read by both orders
  u32.diff.le(a, b, U32.is_le(a, b))

def manhattan(+r: U32, +c: U32, ar: U32, ac: U32) -> U32:
  # the grid's own distance between two cells
  (u32.diff(r, ar) + u32.diff(c, ac) : U32)

def u32.max.if(a: U32, b: U32, le: Bool) -> U32:
  match le:
    case True{}:
      b
    case False{}:
      a

def u32.max(+a: U32, +b: U32) -> U32:
  u32.max.if(a, b, U32.is_le(a, b))

def u32.min.if(a: U32, b: U32, le: Bool) -> U32:
  match le:
    case True{}:
      a
    case False{}:
      b

def u32.min(+a: U32, +b: U32) -> U32:
  u32.min.if(a, b, U32.is_le(a, b))

def p2.range.if(le: Bool, +lo: U32, hi: U32) -> U32:
  # how many placements the [lo, hi] range holds; an empty one none
  match le:
    case True{}:
      ((hi - lo) + 1 : U32)
    case False{}:
      0

def p2.range(+lo: U32, +hi: U32) -> U32:
  # how many placements the [lo, hi] range holds; an empty one none
  p2.range.if(U32.is_le(lo, hi), lo, hi)

def dists.of.light(s: String, seed: U32) -> Map<&2, U32>:
  # the walk out of one seed light
  dists.walk(adj.of(s), Con{seed, Nil{}})

def dist.of.light(s: String, seed: U32, target: U32) -> U32:
  # the graph distance between two lights
  dist.got(Map.get(U32, 0, dists.of.light(s, seed), U32.show(target)))

def span.max.go(kvs: List<&2, +Sigma<String, _ => U32>>, m: U32) -> U32:
  # the distance map's list walked, the deepest distance kept
  match kvs:
    case Nil{}:
      m
    case Con{(_, d), t}:
      span.max.go(t, u32.max(m, d))

def span.of.got(kvs: List<&2, +Sigma<String, _ => U32>>) -> U32:
  # the deepest distance from the center: the square's span, for the
  # center's farthest lights are the corners themselves
  span.max.go(kvs, 0)

def span.of(+s: String) -> U32:
  # the grid square's side minus one: the middle light's own walk,
  # its deepest distance doubled
  span.of.got(Map.to_list(&2, U32, dists.of.light(s, part1(s))))

def p2.rec.fin(d1: U32, d2: U32, d3: U32, dt: U32) -> Rec:
  Rec{d1, d2, d3, dt}

def p2.rec.g3(got: Map<&2, U32> & U32, d1: U32, d2: U32, t: U32) -> Rec:
  # the third anchor's get beside the map it came from: the target's
  # distance reads what is left
  match got:
    case (dists, d3):
      p2.rec.fin(d1, d2, d3, dist.got(Map.get(U32, 0, dists, U32.show(t))))

def p2.rec.g2(got: Map<&2, U32> & U32, d1: U32, t: U32) -> Rec:
  match got:
    case (dists, d2):
      p2.rec.g3(Map.get(U32, 0, dists, "3"), d1, d2, t)

def p2.rec.g1(got: Map<&2, U32> & U32, t: U32) -> Rec:
  match got:
    case (dists, d1):
      p2.rec.g2(Map.get(U32, 0, dists, "2"), d1, t)

def p2.rec.of(dists: Map<&2, U32>, t: U32) -> Rec:
  # one corner light's record: its distances to the three anchors and
  # to the target
  p2.rec.g1(Map.get(U32, 0, dists, "1"), t)

def p2.records.keep(cs: List<&2, U32>, +s: String, +t: U32, acc: List<&2, Rec>) -> List<&2, Rec>:
  # every corner light's record onto the bag
  match cs:
    case Nil{}:
      acc
    case Con{c, rest}:
      p2.records.keep(rest, s, t, Con{p2.rec.of(dists.of.light(s, c), t), acc})

def p2.records.of(+s: String, t: U32) -> List<&2, Rec>:
  p2.records.keep(corners.of(s), s, t, Nil{})

def p2.rec.check(rec: Rec, +qr: U32, +qc: U32, +pr: U32, +pc: U32, a1r: U32, a1c: U32, a2r: U32, a2c: U32, a3r: U32, a3c: U32) -> Bool:
  # a corner light claims the square corner (qr, qc): its anchor
  # distances and its distance to the target must all match the cell's
  match rec:
    case Rec{+d1, +d2, +d3, +dt}:
      Bool.and(U32.is_eq(manhattan(qr, qc, a1r, a1c), d1),
        Bool.and(U32.is_eq(manhattan(qr, qc, a2r, a2c), d2),
          Bool.and(U32.is_eq(manhattan(qr, qc, a3r, a3c), d3),
            U32.is_eq(manhattan(qr, qc, pr, pc), dt))))

def p2.corner.fold(recs: List<&2, Rec>, +qr: U32, +qc: U32, +pr: U32, +pc: U32, +a1r: U32, +a1c: U32, +a2r: U32, +a2c: U32, +a3r: U32, +a3c: U32) -> Bool:
  # some corner light claims this square corner: an OR-fold, every
  # record checked, the truth of any one enough
  match recs:
    case Nil{}:
      False{}
    case Con{h, t}:
      Bool.or(p2.rec.check(h, qr, qc, pr, pc, a1r, a1c, a2r, a2c, a3r, a3c),
        p2.corner.fold(t, qr, qc, pr, pc, a1r, a1c, a2r, a2c, a3r, a3c))

def p2.square.check(+r: U32, +c: U32, +x0: U32, +y0: U32, +span: U32, +recs: List<&2, Rec>, +a1r: U32, +a1c: U32, +a2r: U32, +a2c: U32, +a3r: U32, +a3c: U32) -> Bool:
  # the square placed at (x0, y0): the candidate inside it, and all
  # four corners claimed by corner lights
  Bool.and(Bool.and(U32.is_le(x0, r), U32.is_le(r, (x0 + span : U32))),
    Bool.and(Bool.and(U32.is_le(y0, c), U32.is_le(c, (y0 + span : U32))),
      Bool.and(p2.corner.fold(recs, x0, y0, r, c, a1r, a1c, a2r, a2c, a3r, a3c),
        Bool.and(p2.corner.fold(recs, (x0 + span : U32), y0, r, c, a1r, a1c, a2r, a2c, a3r, a3c),
          Bool.and(p2.corner.fold(recs, x0, (y0 + span : U32), r, c, a1r, a1c, a2r, a2c, a3r, a3c),
            p2.corner.fold(recs, (x0 + span : U32), (y0 + span : U32), r, c, a1r, a1c, a2r, a2c, a3r, a3c))))))

def p2.place.at(+i: U32, +r: U32, +c: U32, x0lo: U32, y0lo: U32, +ny: U32, span: U32, +recs: List<&2, Rec>, +a1r: U32, +a1c: U32, +a2r: U32, +a2c: U32, +a3r: U32, +a3c: U32) -> Bool:
  # the i-th placement's square checked
  p2.square.check(r, c, (x0lo + U32.div(i, ny) : U32), (y0lo + U32.mod(i, ny) : U32), span, recs, a1r, a1c, a2r, a2c, a3r, a3c)

def p2.place.fold(fuel: Nat, +i: U32, +r: U32, +c: U32, +x0lo: U32, +y0lo: U32, +ny: U32, +span: U32, +recs: List<&2, Rec>, +a1r: U32, +a1c: U32, +a2r: U32, +a2c: U32, +a3r: U32, +a3c: U32) -> Bool:
  # some placement takes this candidate: an OR-fold over placements
  match fuel:
    case 0n:
      False{}
    case 1n+p:
      Bool.or(p2.place.at(i, r, c, x0lo, y0lo, ny, span, recs, a1r, a1c, a2r, a2c, a3r, a3c),
        p2.place.fold(p, (i + 1 : U32), r, c, x0lo, y0lo, ny, span, recs, a1r, a1c, a2r, a2c, a3r, a3c))

def p2.diamonds(+r: U32, +c: U32, d2: U32, a2r: U32, a2c: U32, d3: U32, a3r: U32, a3c: U32) -> Bool:
  # the candidate sits on the other two anchors' diamonds
  Bool.and(U32.is_eq(manhattan(r, c, a2r, a2c), d2), U32.is_eq(manhattan(r, c, a3r, a3c), d3))

def p2.record(st: Bool & U32 & U32 & U32, r: U32, c: U32) -> Bool & U32 & U32 & U32:
  # a matching candidate: the first is kept, every later one a tie
  match st:
    case (True{}, rest):
      match rest:
        case (r0, rest2):
          match rest2:
            case (c0, ties):
              (True{}, (r0, (c0, (ties + 1 : U32))))
    case (False{}, _):
      (True{}, (r, (c, 1)))

def p2.record.hit(ok: Bool, st: Bool & U32 & U32 & U32, r: U32, c: U32) -> Bool & U32 & U32 & U32:
  match ok:
    case False{}:
      st
    case True{}:
      p2.record(st, r, c)

def p2.try(st: Bool & U32 & U32 & U32, +r: U32, +c: U32, d2: U32, d3: U32, x0lo: U32, y0lo: U32, nx: U32, +ny: U32, +span: U32, +recs: List<&2, Rec>, +a1r: U32, +a1c: U32, +a2r: U32, +a2c: U32, +a3r: U32, +a3c: U32) -> Bool & U32 & U32 & U32:
  # one candidate cell: the two diamonds beside the first, then the
  # placements that take it
  p2.record.hit(Bool.and(p2.diamonds(r, c, d2, a2r, a2c, d3, a3r, a3c),
    p2.place.fold(U32.to_nat(U32.mul(nx, ny)), 0, r, c, x0lo, y0lo, ny, span, recs, a1r, a1c, a2r, a2c, a3r, a3c)), st, r, c)

def p2.row(+dr: U32, +d1: U32, +d2: U32, +d3: U32, +x0lo: U32, +y0lo: U32, +nx: U32, +ny: U32, +span: U32, +recs: List<&2, Rec>, +a1r: U32, +a1c: U32, +a2r: U32, +a2c: U32, +a3r: U32, +a3c: U32, st: Bool & U32 & U32 & U32) -> Bool & U32 & U32 & U32:
  # the diamond row dr's four candidate cells: (a1r +- dr, a1c +- (d1 - dr))
  p2.try(p2.try(p2.try(p2.try(st, (a1r - dr : U32), (a1c - (d1 - dr : U32) : U32), d2, d3, x0lo, y0lo, nx, ny, span, recs, a1r, a1c, a2r, a2c, a3r, a3c), (a1r - dr : U32), (a1c + (d1 - dr : U32) : U32), d2, d3, x0lo, y0lo, nx, ny, span, recs, a1r, a1c, a2r, a2c, a3r, a3c), (a1r + dr : U32), (a1c - (d1 - dr : U32) : U32), d2, d3, x0lo, y0lo, nx, ny, span, recs, a1r, a1c, a2r, a2c, a3r, a3c), (a1r + dr : U32), (a1c + (d1 - dr : U32) : U32), d2, d3, x0lo, y0lo, nx, ny, span, recs, a1r, a1c, a2r, a2c, a3r, a3c)

def p2.rows(fuel: Nat, +dr: U32, +d1: U32, +d2: U32, +d3: U32, +x0lo: U32, +y0lo: U32, +nx: U32, +ny: U32, +span: U32, +recs: List<&2, Rec>, +a1r: U32, +a1c: U32, +a2r: U32, +a2c: U32, +a3r: U32, +a3c: U32, st: Bool & U32 & U32 & U32) -> Bool & U32 & U32 & U32:
  # the diamond's rows, dr from 0 to d1
  match fuel:
    case 0n:
      st
    case 1n+p:
      p2.rows(p, (dr + 1 : U32), d1, d2, d3, x0lo, y0lo, nx, ny, span, recs, a1r, a1c, a2r, a2c, a3r, a3c, p2.row(dr, d1, d2, d3, x0lo, y0lo, nx, ny, span, recs, a1r, a1c, a2r, a2c, a3r, a3c, st))

def p2.fin(st: Bool & U32 & U32 & U32) -> (U32 & U32) & U32:
  # the first match, and how many candidates matched in all
  match st:
    case (_, rest):
      match rest:
        case (r, rest2):
          match rest2:
            case (c, ties):
              ((r, c), ties)

def p2.of(+s: String, +a1r: U32, +a1c: U32, +a2r: U32, +a2c: U32, +a3r: U32, +a3c: U32, +target: U32) -> (U32 & U32) & U32:
  # the target light's coordinates, parametrized so the statement's
  # own example can be a law: anchors (11,20), (10,22), (12,20),
  # target 7 -> (12,22)
  +d1 : U32 = dist.of.light(s, 1, target)
  +d2 : U32 = dist.of.light(s, 2, target)
  +d3 : U32 = dist.of.light(s, 3, target)
  +span : U32 = span.of(s)
  +recs : List<&2, Rec> = p2.records.of(s, target)
  +x0lo : U32 = (u32.max(u32.max(a1r, a2r), a3r) - span : U32)
  x0hi : U32 = u32.min(u32.min(a1r, a2r), a3r)
  +y0lo : U32 = (u32.max(u32.max(a1c, a2c), a3c) - span : U32)
  y0hi : U32 = u32.min(u32.min(a1c, a2c), a3c)
  +nx : U32 = p2.range(x0lo, x0hi)
  +ny : U32 = p2.range(y0lo, y0hi)
  p2.fin(p2.rows(U32.to_nat((d1 + 1 : U32)), 0, d1, d2, d3, x0lo, y0lo, nx, ny, span, recs, a1r, a1c, a2r, a2c, a3r, a3c, (False{}, (0, (0, 0)))))

def p2.r.of(got: (U32 & U32) & U32) -> U32:
  # the answer's row
  match got:
    case ((r, _), _):
      r

def p2.c.of(got: (U32 & U32) & U32) -> U32:
  # the answer's column
  match got:
    case ((_, c), _):
      c

def p2.n.of(got: (U32 & U32) & U32) -> U32:
  # how many candidates matched - other than 1, the search disagreed
  # with itself
  match got:
    case (_, n):
      n

def part2(s: String) -> (U32 & U32) & U32:
  # the light with ID 2026, the grid oriented so lights 1, 2, 3 sit
  # where the statement puts them
  p2.of(s, 47, 30, 29, 59, 56, 35, 2026)

def p2.print(got: (U32 & U32) & U32) -> IO(Unit):
  # the answer printed: coordinates beside its match count
  match got:
    case ((r, c), n):
      IO.print("part 2: " ++ U32.show(r) ++ "," ++ U32.show(c)
        ++ " (" ++ U32.show(n) ++ " matches)")

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d06/sample.txt"), 100000)
    p1 : U32 = part1(text)
    IO.print("part 1: " ++ U32.show(p1))
    p2.print(part2(text))
