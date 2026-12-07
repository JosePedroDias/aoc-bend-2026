import Base

import ../helpers.bend as H

# https://adventofcode.com/2026/day/7
#
# Lava Flows
#
# part 1: the hat document describes 2D locations three ways - at
# coordinates, an offset from another location, exactly between two
# others - and asks for the SHOVEL's coordinates. The instructions are
# not one-way definitions: the same name can be described several
# times, and a "Y is d from X" line pins X just as well when Y is the
# known one, a "Z is between X and Y" line pins any one of its three
# names. So the document is a constraint system in which every
# instruction is TRUE (the extra ones locate non-shovel things), and
# the solver is constraint propagation: sweep the instructions, let
# any instruction with exactly one unknown name pin it, repeat until
# a sweep pins nothing, then verify every fully-known instruction
# against the points it claims.
#
# The arithmetic: "exactly halfway" is exact in fixed point - every
# coordinate scaled by 2^16, a midpoint the halving of a scaled sum
# (exact while the halving chains stay 16 deep and the coordinates
# below 2^15), a deeper chain refused and counted rather than silently
# floored. The verify conflicts and the deep refusals both read zero
# on a healthy document, which is what makes them tripwires worth
# printing.
#
#   bend d07/run.bend
#   bend d07/run.bend d07/input.txt
#
#   bend d07/PROOF.bend

# ---- the shapes -------------------------------------------------------------------

type Pt is Data:
  # a location: both coordinates scaled by 2^16
  Pt{x: U32, y: U32}

type Con is Data:
  # one instruction, as the statement writes it
  At{name: String, x: U32, y: U32}
  Off{name: String, xneg: Bool, dx: U32, yneg: Bool, dy: U32, ref: String}
  Mid{name: String, a: String, b: String}

def scale(v: U32) -> U32:
  # the coordinate's fixed-point form: v halves 2^16 times before it
  # stops being exact
  U32.mul(v, 65536)

def off.add(a: U32, b: U32, neg: Bool) -> U32:
  # a +- b, the offset's sign applied
  match neg:
    case True{}:
      U32.sub(a, b)
    case False{}:
      U32.add(a, b)

def mid.rev(+z: U32, near: U32) -> U32:
  # the far end of a midpoint: twice the midpoint less the near end -
  # z read twice, so +
  U32.sub(U32.add(z, z), near)

def pt.off(p: Pt, nx: Bool, dx: U32, ny: Bool, dy: U32) -> Pt:
  # the point plus its signed offset
  match p:
    case Pt{px, py}:
      Pt{off.add(px, scale(dx), nx), off.add(py, scale(dy), ny)}

def pt.sum(p: Pt, q: Pt) -> Pt:
  # the two points' scaled sum
  match p q:
    case Pt{px, py}, Pt{qx, qy}:
      Pt{U32.add(px, qx), U32.add(py, qy)}

def pt.far(pz: Pt, pn: Pt) -> Pt:
  # the far end of a midpoint, coordinate by coordinate
  match pz pn:
    case Pt{zx, zy}, Pt{nx, ny}:
      Pt{mid.rev(zx, nx), mid.rev(zy, ny)}

def pt.eq(p: Pt, q: Pt) -> Bool:
  # the same point
  match p q:
    case Pt{x1, y1}, Pt{x2, y2}:
      Bool.and(U32.is_eq(x1, x2), U32.is_eq(y1, y2))

def pt.mid.eq(pz: Pt, pa: Pt, pb: Pt) -> Bool:
  # the midpoint claim: 2z = a + b, coordinate by coordinate; each
  # coordinate read twice, so +
  match pz pa pb:
    case Pt{+zx, +zy}, Pt{+ax, +ay}, Pt{+bx, +by}:
      Bool.and(U32.is_eq(U32.add(zx, zx), U32.add(ax, bx)),
        U32.is_eq(U32.add(zy, zy), U32.add(ay, by)))

# ---- the parse ----------------------------------------------------------------------
#
# "A is at 10606,13707" is an absolute instruction, "B is +17,-161
# from A" a relative one, "D is between E and B" a midpoint one: each
# line split on its spaces, then read by its shape. Base's
# String.split recurses once per character of its text, and a real
# hat-document is deeper than the machine stack allows, so the lines
# come out of a tail-recursive char walk instead (d06's lines.of,
# guide/lessons.md rule 16).

def num.got(got: Maybe<&2, U32>) -> U32:
  # U32.read's answer unwrapped (dos 2; d05's value.got)
  match got:
    case Some{v}:
      v
    case None{}:
      0                 # dead: every number word is well-formed digits

def num.of(w: String) -> U32:
  num.got(U32.read(w))

def signed.of(s: String) -> Bool & U32:
  # "+17" or "-161": the sign beside the digits
  match s:
    case SCon{'+', t}:
      (False{}, num.of(t))
    case SCon{'-', t}:
      (True{}, num.of(t))
    case _:
      (False{}, 0)      # dead: the statement's offsets are always signed

def at.pair(ws: List<&2, String>) -> U32 & U32:
  # the coordinate pair word split on its comma
  match ws:
    case Con{wx, Con{wy, Nil{}}}:
      (num.of(wx), num.of(wy))
    case _:
      (0, 0)            # dead: the word is always a pair

def pair.joined(got: Bool & U32, wy: String) -> (Bool & U32) & (Bool & U32):
  match got:
    case (nx, dx):
      ((nx, dx), signed.of(wy))

def pair.of(ws: List<&2, String>) -> (Bool & U32) & (Bool & U32):
  # the offset pair word: each sign beside its digits
  match ws:
    case Con{wx, Con{wy, Nil{}}}:
      pair.joined(signed.of(wx), wy)
    case _:
      ((False{}, 0), (False{}, 0))   # dead: the word is always a pair

def at.done(name: String, got: U32 & U32) -> Con:
  match got:
    case (x, y):
      At{name, x, y}

def at.of(name: String, word: String) -> Con:
  # "NAME is at X,Y"
  at.done(name, at.pair(String.split(word, ',')))

def off.fin(name: String, got: (Bool & U32) & (Bool & U32), ref: String) -> Con:
  match got:
    case ((nx, dx), (ny, dy)):
      Off{name, nx, dx, ny, dy, ref}

def off.done(name: String, ws: List<&2, String>, ref: String) -> Con:
  off.fin(name, pair.of(ws), ref)

def off.of(name: String, word: String, ref: String) -> Con:
  # "NAME is +-A,+-B from REF"
  off.done(name, String.split(word, ','), ref)

def mid.of(name: String, a: String, b: String) -> Con:
  # "NAME is between A and B"
  Mid{name, a, b}

def line.ws(ws: List<&2, String>) -> Con:
  # the line's words, read by the shape the statement pins: four words
  # an absolute instruction, five a relative one, six a midpoint one
  match ws:
    case Con{w0, Con{_, Con{_, Con{w3, Nil{}}}}}:
      at.of(w0, w3)
    case Con{w0, Con{_, Con{w2, Con{_, Con{w4, Nil{}}}}}}:
      off.of(w0, w2, w4)
    case Con{w0, Con{_, Con{_, Con{w3, Con{_, Con{w5, Nil{}}}}}}}:
      mid.of(w0, w3, w5)
    case _:
      Mid{"", "", ""}   # dead: every instruction line has one of the three shapes

def line.of(line: String) -> Con:
  # one line split on its spaces
  line.ws(String.split(line, ' '))

def lines.step(chars: List<&2, Char>, acc: List<&2, String>) -> List<&2, String>:
  # the line done: its chars turned around into a string, consed onto
  # the bag; an empty line never joins
  match chars:
    case Nil{}:
      acc
    case _:
      Con{String.from_list(List.reverse(&2, Char, chars)), acc}

def lines.go(s: String, cur: List<&2, Char>, acc: List<&2, String>) -> List<&2, String>:
  # the text walked char by char, tail-recursively
  match s:
    case SNil{}:
      lines.step(cur, acc)      # the last line, if any
    case SCon{'\n', t}:
      lines.go(t, Nil{}, lines.step(cur, acc))
    case SCon{h, t}:
      lines.go(t, Con{h, cur}, acc)

def lines.of(s: String) -> List<&2, String>:
  # the document's lines, back to front - a bag, so order never matters
  lines.go(s, Nil{}, Nil{})

def cons.keep(ls: List<&2, String>, acc: List<&2, Con>) -> List<&2, Con>:
  # every line's instruction consed onto the bag; lines.of answers back
  # to front, so the bag comes out in the text's own order
  match ls:
    case Nil{}:
      acc
    case Con{h, t}:
      cons.keep(t, Con{line.of(h), acc})

def cons.of(s: String) -> List<&2, Con>:
  # the document's instruction list, in the text's own order
  cons.keep(lines.of(s), Nil{})

# ---- the state ------------------------------------------------------------------------
#
# The propagation's state: (progress, (points, (refused, (resolved,
# (conflicts, deep))))) - the sweep's marker (a Maybe: the last name a
# sweep pinned fresh, None once a sweep pins nothing - the d06 frontier
# shape, for a match can scrutinize only a parameter or a field, never
# a computed value), the points themselves (a crit-bit Map, one path
# per look - guide/lessons.md rule 14), the refused midpoints (a Set: a
# refused midpoint's operands are fixed forever, so it is counted once,
# not once per sweep), and the three counters.

def progress.clear(st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # the sweep's marker emptied: a name joins it fresh or not at all
  match st:
    case (_, rest):
      (None{}, rest)

def put.done(m: Map<&2, Pt>, refused: Set(), puts: U32, rest: U32 & U32, +k: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # the fresh point kept: counted, and the sweep's marker set - the
  # name rides the marker, so +
  match rest:
    case (cf, dp):
      (Some{k}, (m, (refused, ((puts + 1 : U32), (cf, dp)))))

def put.counted(m: Map<&2, Pt>, progress: Maybe<&2, String>, refused: Set(), rest: U32 & U32 & U32, +k: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  match rest:
    case (puts, r2):
      put.done(m, refused, puts, r2, k)

def put.fresh(m: Map<&2, Pt>, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, +k: String, p: Pt) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # unknown: the point set - the name spells itself into the map and
  # rides the call, so + - the rest peeled for the counters
  match rest:
    case (refused, r2):
      put.counted(Map.set(&2, Pt, m, k, p), progress, refused, r2, k)

def put.verdict(got: Map<&2, Pt> & Bool, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, k: String, p: Pt) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # Map.has's answer: a known name changes nothing, a fresh one is kept
  match got:
    case (m, True{}):
      (progress, (m, rest))
    case (m, False{}):
      put.fresh(m, progress, rest, k, p)

def put(st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32, +k: String, p: Pt) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # the name's point kept, unless it is known already; the name feeds
  # the lookup and rides the call, so +
  match st:
    case (progress, (m, rest)):
      put.verdict(Map.has(&2, Pt, m, k), progress, rest, k, p)

def deep.counted(progress: Maybe<&2, String>, m: Map<&2, Pt>, refused: Set(), rest: U32 & U32 & U32) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  match rest:
    case (puts, (cf, dp)):
      (progress, (m, (refused, (puts, (cf, (dp + 1 : U32))))))

def deep.seen(got: Set() & Bool, progress: Maybe<&2, String>, m: Map<&2, Pt>, rest: U32 & U32 & U32, z: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # Set.has's answer: refused once already changes nothing
  match got:
    case (refused, True{}):
      (progress, (m, (refused, rest)))
    case (refused, False{}):
      deep.counted(progress, m, Set.add(refused, z), rest)

def deep.refuse(st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32, +z: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # the exact midpoint would need a 17th halving: refused, and
  # remembered - the operands are fixed forever, so once is enough; the
  # name feeds the set and rides the call, so +
  match st:
    case (progress, (m, (refused, rest))):
      deep.seen(Set.has(refused, z), progress, m, rest, z)

def conflict.bump(st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # one more fully-known instruction that disagrees with the points
  match st:
    case (progress, (m, (refused, (puts, (cf, dp))))):
      (progress, (m, (refused, (puts, ((cf + 1 : U32), dp)))))

# ---- the firings -----------------------------------------------------------------------
#
# One instruction offered to the state: any with exactly one unknown
# name pins it. The relative instruction fires both ways (either end
# known pins the other), the midpoint instruction three (any two of
# its names pin the third).

def fire.at(st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32, k: String, x: U32, y: U32) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # an absolute instruction: the location kept at its scaled coordinates
  put(st, k, Pt{scale(x), scale(y)})

def fire.off.fwd(got: Map<&2, Pt> & Pt, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, k: String, nx: Bool, dx: U32, ny: Bool, dy: U32) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # the reference's point: the named location kept at it, offset
  match got:
    case (m, p):
      put((progress, (m, rest)), k, pt.off(p, nx, dx, ny, dy))

def fire.off.back(got: Map<&2, Pt> & Pt, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, r: String, nx: Bool, dx: U32, ny: Bool, dy: U32) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # the named location's point: the reference kept at it, the offset
  # flipped
  match got:
    case (m, p):
      put((progress, (m, rest)), r, pt.off(p, Bool.not(nx), dx, Bool.not(ny), dy))

def fire.off.k(got: Map<&2, Pt> & Bool, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, k: String, nx: Bool, dx: U32, ny: Bool, dy: U32, r: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # the reference unknown: the named location's verdict - known, and
  # the instruction pins the reference instead
  match got:
    case (m, True{}):
      fire.off.back(Map.get(Pt, Pt{0, 0}, m, k), progress, rest, r, nx, dx, ny, dy)
    case (m, False{}):
      # neither end known: nothing
      (progress, (m, rest))

def fire.off.r(got: Map<&2, Pt> & Bool, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, +k: String, nx: Bool, dx: U32, ny: Bool, dy: U32, r: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # the reference's verdict: known, the named location pinned at it;
  # else the named location looked up - k feeds the lookup below and
  # rides the call, so +
  match got:
    case (m, True{}):
      fire.off.fwd(Map.get(Pt, Pt{0, 0}, m, r), progress, rest, k, nx, dx, ny, dy)
    case (m, False{}):
      fire.off.k(Map.has(&2, Pt, m, k), progress, rest, k, nx, dx, ny, dy, r)

def fire.off(st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32, k: String, nx: Bool, dx: U32, ny: Bool, dy: U32, +r: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # k is +-dx,+-dy from r: either end known pins the other; r feeds the
  # lookup and rides the call, so +
  match st:
    case (progress, (m, rest)):
      fire.off.r(Map.has(&2, Pt, m, r), progress, rest, k, nx, dx, ny, dy, r)

def fire.mid.even(st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32, z: String, sx: U32, sy: U32, both: Bool) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # both halves whole: the midpoint kept; else refused, once
  match both:
    case True{}:
      put(st, z, Pt{U32.div(sx, 2), U32.div(sy, 2)})
    case False{}:
      deep.refuse(st, z)

def fire.mid.sum(st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32, z: String, s: Pt) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # the scaled sum: the midpoint when both halves are whole - each half
  # read twice, so +
  match s:
    case Pt{+sx, +sy}:
      fire.mid.even(st, z, sx, sy, Bool.and(U32.is_even(sx), U32.is_even(sy)))

def fire.mid.ab2(got: Map<&2, Pt> & Pt, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, z: String, pa: Pt) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # both ends known: z is their exact midpoint - or the scale's 16th
  # halving refused
  match got:
    case (m, pb):
      fire.mid.sum((progress, (m, rest)), z, pt.sum(pa, pb))

def fire.mid.ab(got: Map<&2, Pt> & Pt, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, z: String, b: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # a's point: b read, then the midpoint
  match got:
    case (m, pa):
      fire.mid.ab2(Map.get(Pt, Pt{0, 0}, m, b), progress, rest, z, pa)

def fire.mid.far2(got: Map<&2, Pt> & Pt, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, far: String, pz: Pt) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  match got:
    case (m, pnear):
      put((progress, (m, rest)), far, pt.far(pz, pnear))

def fire.mid.far(got: Map<&2, Pt> & Pt, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, far: String, near: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # z's point: the near end read, the far end doubled against it
  match got:
    case (m, pz):
      fire.mid.far2(Map.get(Pt, Pt{0, 0}, m, near), progress, rest, far, pz)

def fire.mid.zb(got: Map<&2, Pt> & Bool, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, z: String, a: String, b: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # a unknown, z known: b known? - then a is the far end from b
  match got:
    case (m, True{}):
      fire.mid.far(Map.get(Pt, Pt{0, 0}, m, z), progress, rest, a, b)
    case (m, False{}):
      # only z: nothing
      (progress, (m, rest))

def fire.mid.zfirst(got: Map<&2, Pt> & Bool, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, z: String, a: String, +b: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # a unknown: z's verdict - with b, a is the far end from it; b feeds
  # the lookup and rides the call, so +
  match got:
    case (m, True{}):
      fire.mid.zb(Map.has(&2, Pt, m, b), progress, rest, z, a, b)
    case (m, False{}):
      # nothing but z's own side: nothing
      (progress, (m, rest))

def fire.mid.zsec(got: Map<&2, Pt> & Bool, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, z: String, a: String, b: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # a known, b unknown: z's verdict - known, and b is the far end
  match got:
    case (m, True{}):
      fire.mid.far(Map.get(Pt, Pt{0, 0}, m, z), progress, rest, b, a)
    case (m, False{}):
      # only a: nothing
      (progress, (m, rest))

def fire.mid.b(got: Map<&2, Pt> & Bool, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, +z: String, a: String, b: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # a known, b's verdict: with it the midpoint, without it z pins b - z
  # feeds the lookup below and rides the call, so +
  match got:
    case (m, True{}):
      fire.mid.ab(Map.get(Pt, Pt{0, 0}, m, a), progress, rest, z, b)
    case (m, False{}):
      fire.mid.zsec(Map.has(&2, Pt, m, z), progress, rest, z, a, b)

def fire.mid.a(got: Map<&2, Pt> & Bool, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, +z: String, a: String, +b: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # a's verdict: with b, the midpoint; without it, z with a pins b - z
  # and b feed lookups below and ride their calls, so +
  match got:
    case (m, True{}):
      fire.mid.b(Map.has(&2, Pt, m, b), progress, rest, z, a, b)
    case (m, False{}):
      fire.mid.zfirst(Map.has(&2, Pt, m, z), progress, rest, z, a, b)

def fire.mid(st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32, z: String, +a: String, b: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # z is between a and b: any two of the three pin the third; a feeds
  # the lookup and rides the call, so +
  match st:
    case (progress, (m, rest)):
      fire.mid.a(Map.has(&2, Pt, m, a), progress, rest, z, a, b)

def fire(st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32, c: Con) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # one instruction offered to the state
  match c:
    case At{k, x, y}:
      fire.at(st, k, x, y)
    case Off{k, nx, dx, ny, dy, r}:
      fire.off(st, k, nx, dx, ny, dy, r)
    case Mid{z, a, b}:
      fire.mid(st, z, a, b)

# ---- the sweeps -------------------------------------------------------------------------

def round.walk(cs: List<&2, Con>, st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32, acc: List<&2, Con>) -> (Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32) & List<&2, Con>:
  # the instructions walked in order, each offered to the state, each
  # rebuilt onto the next sweep's list; the instruction feeds the
  # firing and the rebuild, so +
  match cs:
    case Nil{}:
      (st, acc)
    case Con{+c, t}:
      round.walk(t, fire(st, c), Con{c, acc})

def round.done(got: (Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32) & List<&2, Con>) -> List<&2, Con> & (Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32):
  match got:
    case (st, acc):
      (List.reverse(&2, Con, acc), st)

def round(cs: List<&2, Con>, st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32) -> List<&2, Con> & (Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32):
  # one sweep of every instruction, the marker cleared first, the list
  # rebuilt in its own order
  round.done(round.walk(cs, progress.clear(st), Nil{}))

def fix(fuel: Nat, got: List<&2, Con> & (Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32)) -> List<&2, Con> & (Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32):
  # sweeps until one pins nothing. The state's marker is the mode, for
  # a match can scrutinize only a parameter or a field: None is the
  # fixpoint, Some one more sweep. The fuel bounds the sweeps; every
  # admitting sweep pins at least one name, so the fuel only has to
  # outlast the names.
  match fuel:
    case 0n:
      got                 # dead: the fuel outlasts the sweeps
    case 1n+p:
      match got:
        case (cs, st):
          match st:
            case (progress, rest):
              match progress:
                case None{}:
                  # the sweep before pinned nothing: the fixpoint
                  (cs, (progress, rest))
                case Some{k}:
                  fix(p, round(cs, (progress, rest)))

# ---- the verify ---------------------------------------------------------------------------
#
# The propagation trusts every instruction it can use; the verify sweep
# checks every instruction it can CHECK: any whose every name is pinned
# is compared against the points exactly, and a disagreement counted.
# On a consistent document the count is zero - a parse or arithmetic
# bug shows up here as a conflict, which is what makes the count a
# tripwire worth printing.

def verify.verdict(st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32, ok: Bool) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # an instruction that agrees changes nothing; one that disagrees counts
  match ok:
    case True{}:
      st
    case False{}:
      conflict.bump(st)

def verify.at.cmp(got: Map<&2, Pt> & Pt, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, x: U32, y: U32) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # the pinned point beside the map: the absolute claim compared
  match got:
    case (m, p):
      verify.verdict((progress, (m, rest)), pt.eq(p, Pt{scale(x), scale(y)}))

def verify.at.known(got: Map<&2, Pt> & Bool, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, k: String, x: U32, y: U32) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # Map.has's answer: never pinned, nothing to check; pinned, the point
  # read
  match got:
    case (m, True{}):
      verify.at.cmp(Map.get(Pt, Pt{0, 0}, m, k), progress, rest, x, y)
    case (m, False{}):
      (progress, (m, rest))

def verify.at(st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32, +k: String, x: U32, y: U32) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # the absolute claim, if the name is pinned at all; k feeds the lookup
  # and rides the call, so +
  match st:
    case (progress, (m, rest)):
      verify.at.known(Map.has(&2, Pt, m, k), progress, rest, k, x, y)

def verify.off.rp(got: Map<&2, Pt> & Pt, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, pk: Pt, nx: Bool, dx: U32, ny: Bool, dy: U32) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # both points read: k = r +- offset, compared
  match got:
    case (m, pr):
      verify.verdict((progress, (m, rest)), pt.eq(pk, pt.off(pr, nx, dx, ny, dy)))

def verify.off.kp(got: Map<&2, Pt> & Pt, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, nx: Bool, dx: U32, ny: Bool, dy: U32, r: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # k's point: the reference read
  match got:
    case (m, pk):
      verify.off.rp(Map.get(Pt, Pt{0, 0}, m, r), progress, rest, pk, nx, dx, ny, dy)

def verify.off.r(got: Map<&2, Pt> & Bool, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, k: String, nx: Bool, dx: U32, ny: Bool, dy: U32, r: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # the reference's verdict: pinned, k's point read; else not checkable
  match got:
    case (m, True{}):
      verify.off.kp(Map.get(Pt, Pt{0, 0}, m, k), progress, rest, nx, dx, ny, dy, r)
    case (m, False{}):
      # the reference never pinned: not checkable
      (progress, (m, rest))

def verify.off.k(got: Map<&2, Pt> & Bool, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, k: String, nx: Bool, dx: U32, ny: Bool, dy: U32, +r: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # k's verdict: pinned, the reference looked up - r feeds the lookup
  # below and rides the call, so +
  match got:
    case (m, True{}):
      verify.off.r(Map.has(&2, Pt, m, r), progress, rest, k, nx, dx, ny, dy, r)
    case (m, False{}):
      # k never pinned: nothing to check
      (progress, (m, rest))

def verify.off(st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32, +k: String, nx: Bool, dx: U32, ny: Bool, dy: U32, r: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # the relative claim, if both ends are pinned; k feeds the lookup and
  # rides the call, so +
  match st:
    case (progress, (m, rest)):
      verify.off.k(Map.has(&2, Pt, m, k), progress, rest, k, nx, dx, ny, dy, r)

def verify.mid.bp(got: Map<&2, Pt> & Pt, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, pz: Pt, pa: Pt) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # all three read: 2z = a + b, compared
  match got:
    case (m, pb):
      verify.verdict((progress, (m, rest)), pt.mid.eq(pz, pa, pb))

def verify.mid.ap(got: Map<&2, Pt> & Pt, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, pz: Pt, b: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # z and a read: b's point read
  match got:
    case (m, pa):
      verify.mid.bp(Map.get(Pt, Pt{0, 0}, m, b), progress, rest, pz, pa)

def verify.mid.zp(got: Map<&2, Pt> & Pt, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, a: String, b: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # z's point: a's point read
  match got:
    case (m, pz):
      verify.mid.ap(Map.get(Pt, Pt{0, 0}, m, a), progress, rest, pz, b)

def verify.mid.b(got: Map<&2, Pt> & Bool, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, z: String, a: String, b: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # z and a pinned, b's verdict: pinned, z's point read
  match got:
    case (m, True{}):
      verify.mid.zp(Map.get(Pt, Pt{0, 0}, m, z), progress, rest, a, b)
    case (m, False{}):
      # b never pinned: not checkable
      (progress, (m, rest))

def verify.mid.a(got: Map<&2, Pt> & Bool, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, z: String, a: String, +b: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # z pinned, a's verdict: with b, the points read - b feeds the lookup
  # below and rides the call, so +
  match got:
    case (m, True{}):
      verify.mid.b(Map.has(&2, Pt, m, b), progress, rest, z, a, b)
    case (m, False{}):
      # a never pinned: not checkable
      (progress, (m, rest))

def verify.mid.z(got: Map<&2, Pt> & Bool, progress: Maybe<&2, String>, rest: Set() & U32 & U32 & U32, z: String, +a: String, b: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # z's verdict: pinned, the ends looked up - a feeds the lookup below
  # and rides the call, so +
  match got:
    case (m, True{}):
      verify.mid.a(Map.has(&2, Pt, m, a), progress, rest, z, a, b)
    case (m, False{}):
      # z never pinned: nothing to check
      (progress, (m, rest))

def verify.mid(st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32, +z: String, a: String, b: String) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # the midpoint claim, if all three names are pinned; z feeds the
  # lookup and rides the call, so +
  match st:
    case (progress, (m, rest)):
      verify.mid.z(Map.has(&2, Pt, m, z), progress, rest, z, a, b)

def verify.one(st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32, c: Con) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # one instruction checked, if it is checkable at all
  match c:
    case At{k, x, y}:
      verify.at(st, k, x, y)
    case Off{k, nx, dx, ny, dy, r}:
      verify.off(st, k, nx, dx, ny, dy, r)
    case Mid{z, a, b}:
      verify.mid(st, z, a, b)

def verify.walk(cs: List<&2, Con>, st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32) -> Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32:
  # every instruction offered to the verify
  match cs:
    case Nil{}:
      st
    case Con{c, t}:
      verify.walk(t, verify.one(st, c))

# ---- part 1 --------------------------------------------------------------------------------

def p1.some(got: Map<&2, Pt> & Pt, puts: U32, cf: U32, dp: U32) -> Maybe<&2, Pt> & U32 & U32 & U32:
  # Map.get's answer: the point beside the diagnostics
  match got:
    case (_, p):
      (Some{p}, (cf, (dp, puts)))

def p1.pointed(got: Map<&2, Pt> & Bool, +name: String, puts: U32, cf: U32, dp: U32) -> Maybe<&2, Pt> & U32 & U32 & U32:
  # Map.has's answer: the name's point, or nothing - the name feeds the
  # lookup and the read, so +
  match got:
    case (m, True{}):
      p1.some(Map.get(Pt, Pt{0, 0}, m, name), puts, cf, dp)
    case (m, False{}):
      (None{}, (cf, (dp, puts)))

def p1.verified(st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32, +name: String) -> Maybe<&2, Pt> & U32 & U32 & U32:
  # the state the sweeps and the verify leave, peeled whole: the name
  # looked up - it feeds the lookup and rides the call, so +
  match st:
    case (progress, (m, (refused, (puts, (cf, dp))))):
      p1.pointed(Map.has(&2, Pt, m, name), name, puts, cf, dp)

def p1.fixed(got: List<&2, Con> & (Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32), name: String) -> Maybe<&2, Pt> & U32 & U32 & U32:
  # the fixpoint's list and state: the verify run over both
  match got:
    case (cs, st):
      p1.verified(verify.walk(cs, st), name)

def p1.run(cs: List<&2, Con>, name: String) -> Maybe<&2, Pt> & U32 & U32 & U32:
  # the first sweep launched, its answer swept on to the fixpoint, then
  # verified
  p1.fixed(fix(1024n, round(cs, (None{}, (Map.new(&2, Pt), (Set.new(), (0, (0, 0))))))), name)

def p1.of(s: String, name: String) -> Maybe<&2, Pt> & U32 & U32 & U32:
  # any name's point, with the document's diagnostics
  p1.run(cons.of(s), name)

def p1.known.of(got: Maybe<&2, Pt> & U32 & U32 & U32) -> Bool:
  # whether the name resolved at all
  match got:
    case (Some{p}, _):
      True{}
    case (None{}, _):
      False{}

def p1.x.of.pt(p: Pt) -> U32:
  match p:
    case Pt{x, _}:
      U32.div(x, 65536)

def p1.x.of(got: Maybe<&2, Pt> & U32 & U32 & U32) -> U32:
  # the x coordinate, unscaled - 0 when the name never resolved
  match got:
    case (Some{p}, _):
      p1.x.of.pt(p)
    case (None{}, _):
      0

def p1.y.of.pt(p: Pt) -> U32:
  match p:
    case Pt{_, y}:
      U32.div(y, 65536)

def p1.y.of(got: Maybe<&2, Pt> & U32 & U32 & U32) -> U32:
  # the y coordinate, unscaled - 0 when the name never resolved
  match got:
    case (Some{p}, _):
      p1.y.of.pt(p)
    case (None{}, _):
      0

def p1.xr.of.pt(p: Pt) -> U32:
  match p:
    case Pt{x, _}:
      U32.mod(x, 65536)

def p1.xr.of(got: Maybe<&2, Pt> & U32 & U32 & U32) -> U32:
  # the x remainder: 0 when the coordinate is whole
  match got:
    case (Some{p}, _):
      p1.xr.of.pt(p)
    case (None{}, _):
      0

def p1.yr.of.pt(p: Pt) -> U32:
  match p:
    case Pt{_, y}:
      U32.mod(y, 65536)

def p1.yr.of(got: Maybe<&2, Pt> & U32 & U32 & U32) -> U32:
  # the y remainder: 0 when the coordinate is whole
  match got:
    case (Some{p}, _):
      p1.yr.of.pt(p)
    case (None{}, _):
      0

def p1.conflict.of(got: Maybe<&2, Pt> & U32 & U32 & U32) -> U32:
  # the verify conflicts: fully-known instructions that disagree
  match got:
    case (_, (cf, _)):
      cf

def p1.deep.of(got: Maybe<&2, Pt> & U32 & U32 & U32) -> U32:
  # the deep refusals: midpoints past the scale's 16th halving
  match got:
    case (_, (_, (dp, _))):
      dp

def p1.resolved.of(got: Maybe<&2, Pt> & U32 & U32 & U32) -> U32:
  # how many names the sweeps pinned
  match got:
    case (_, (_, (_, puts))):
      puts

def part1(s: String) -> Maybe<&2, Pt> & U32 & U32 & U32:
  # the SHOVEL's point, with the document's diagnostics
  p1.of(s, "SHOVEL")

def part2(s: String) -> U32:
  # TODO: part 2 unlocks once part 1 is answered
  42

# ---- the run --------------------------------------------------------------------------------

def p1.print.diags(rest: U32 & U32 & U32) -> IO(Unit):
  # the tripwires beside the resolve count - a healthy document reads
  # zero, zero
  match rest:
    case (cf, r2):
      match r2:
        case (dp, puts):
          IO.print(" (verify conflicts: " ++ U32.show(cf)
            ++ ", deep refusals: " ++ U32.show(dp)
            ++ ", resolved: " ++ U32.show(puts) ++ ")")

def p1.print.whole(x: U32, y: U32, rest: U32 & U32 & U32) -> IO(Unit):
  # the answer in the submission's own shape
  do IO<Unit>:
    IO.print("part 1: " ++ U32.show(U32.div(x, 65536)) ++ "," ++ U32.show(U32.div(y, 65536)))
    p1.print.diags(rest)

def p1.print.raw(+x: U32, +y: U32, rest: U32 & U32 & U32) -> IO(Unit):
  # a point the scale cannot show whole - loud, not silently floored;
  # each coordinate read twice below, so +
  do IO<Unit>:
    IO.print("part 1: NOT WHOLE - scaled " ++ U32.show(x) ++ "," ++ U32.show(y)
      ++ " (x remainder " ++ U32.show(U32.mod(x, 65536))
      ++ ", y remainder " ++ U32.show(U32.mod(y, 65536)) ++ ")")
    p1.print.diags(rest)

def p1.print.at(whole: Bool, x: U32, y: U32, rest: U32 & U32 & U32) -> IO(Unit):
  match whole:
    case True{}:
      p1.print.whole(x, y, rest)
    case False{}:
      p1.print.raw(x, y, rest)

def p1.print.check(+x: U32, +y: U32, rest: U32 & U32 & U32) -> IO(Unit):
  # whole when both remainders vanish; x and y read twice below, so +
  p1.print.at(Bool.and(U32.is_zero(U32.mod(x, 65536)), U32.is_zero(U32.mod(y, 65536))), x, y, rest)

def p1.print.pt(p: Pt, rest: U32 & U32 & U32) -> IO(Unit):
  match p:
    case Pt{x, y}:
      p1.print.check(x, y, rest)

def p1.print.none(rest: U32 & U32 & U32) -> IO(Unit):
  do IO<Unit>:
    IO.print("part 1: SHOVEL unresolved")
    p1.print.diags(rest)

def p1.print(got: Maybe<&2, Pt> & U32 & U32 & U32) -> IO(Unit):
  # the answer, or its loud absence, beside the tripwires
  match got:
    case (Some{p}, rest):
      p1.print.pt(p, rest)
    case (None{}, rest):
      p1.print.none(rest)

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    text : String <- H.read_file(H.input_path(args, "d07/sample.txt"), 100000)
    p1.print(part1(text))
