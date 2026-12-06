import Base

import ../helpers.bend as H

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

def lines.step(chars: List<&2, Char>, acc: List<&2, String>) -> List<&2, String>:
  # the line done: its chars turned around into a string, consed onto
  # the bag; an empty line never joins - the walk needs no trim
  match chars:
    case Nil{}:
      acc
    case _:
      Con{String.from_list(List.reverse(&2, Char, chars)), acc}

def lines.go(s: String, cur: List<&2, Char>, acc: List<&2, String>) -> List<&2, String>:
  # the text walked char by char, tail-recursively - Base's own
  # String.split recurses once per char, and a real manual's text is
  # deeper than the machine stack allows
  match s:
    case SNil{}:
      lines.step(cur, acc)      # the last line, if any
    case SCon{'\n', t}:
      lines.go(t, Nil{}, lines.step(cur, acc))
    case SCon{h, t}:
      lines.go(t, Con{h, cur}, acc)

def lines.of(s: String) -> List<&2, String>:
  # the manual's lines, back to front - a bag, so order never matters
  lines.go(s, Nil{}, Nil{})

def edges.keep(ls: List<&2, String>, acc: List<&2, +Sigma<U32, _ => U32>>) -> List<&2, +Sigma<U32, _ => U32>>:
  # every line's wires onto the bag - a bag, so order never matters
  match ls:
    case Nil{}:
      acc
    case Con{h, t}:
      edges.keep(t, edges.join(line.parts(String.split(h, '-')), acc))

def edges.of(s: String) -> List<&2, +Sigma<U32, _ => U32>>:
  # the manual's whole wire bag: one line per light
  edges.keep(lines.of(s), Nil{})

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
# guide/lessons.md, rule 14), one wire pushing its second end onto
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
  # read twice (guide/lessons.md, rule 10's + let)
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

def bfs.round(fuel: Nat, +depth: U32, st: Map<&2, List<&2, U32>> & Set() & Map<&2, U32> & List<&2, U32>) -> Map<&2, U32>:
  # the closure, one level per fuel: each level expands its frontier,
  # the fresh neighbors kept one deeper; an empty frontier is the
  # fixpoint, its dists the answer, and the fuel need only outlast
  # the levels that admit - every level keeps at least one light, so
  # the fuel bounds the lights themselves. The state comes apart in
  # stages only to look at the frontier, then goes back together
  # piece by piece - one affine move per piece, no copy anywhere.
  match fuel st:
    case 0n, (_, (_, (dists, _))):
      dists            # dead: the fuel always outlasts the walk
    case 1n+p, (adj, rest):
      match rest:
        case (visited, rest2):
          match rest2:
            case (dists, front):
              match front:
                case Nil{}:
                  dists  # the level before admitted nothing: the fixpoint
                case Con{+h, +t}:
                  bfs.round(p, (depth + 1 : U32),
                    bfs.walk(Con{h, t}, (depth + 1 : U32), (adj, (visited, (dists, Con{h, t})))))
def dists.of(+s: String) -> Map<&2, U32>:
  # the multi-source walk out of the corners: every light's distance
  # to its nearest corner; the text feeds both the adjacency and the
  # corner walk, so +
  adj : Map<&2, List<&2, U32>> = adj.of(s)
  corners : List<&2, U32> = corners.of(s)
  bfs.round(4096n, 0, seeds.of(corners, (adj, (Set.new(), (Map.new(&2, U32), Nil{})))))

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

def part2(s: String) -> U32:
  # TODO: the statement's part 2
  42

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d06/sample.txt"), 100000)
    p1 : U32 = part1(text)
    p2 : U32 = part2(text)
    H.report(p1, p2)
