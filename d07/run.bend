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
# bend guide pitfalls, runtime rule 6).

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
# per look - bend guide pitfalls, runtime rule 4), the refused midpoints (a Set: a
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

# ---- part 2: the elimination -----------------------------------------------------------------------
#
# What propagation cannot reach, elimination solves. The X's chain
# bottoms out in coincidences no single instruction can fire: two
# lines claiming the same offset from different references (the
# references then coincide), midpoints of equally-shifted pairs,
# cycles of offsets and midpoints. So part 2 reads the document as
# the linear system it is - one row per instruction over the names
# part 1 could not pin, the pinned ones folded into the rows'
# right-hand sides - and solves it by sparse Gaussian elimination in
# EXACT 2^4 fixed point: the forward pass pivots the rows in leading
# column order, the backward pass eliminates each pivot column from
# the earlier rows, and a row reduced to nothing means its column's
# value is the right-hand side itself. Every value the elimination
# meets is dyadic - an instruction's coefficients are ±1 and ±2, and
# midpoints halve - so the scale holds a denominator of sixteen
# exactly, with the pivot's round trip (below) the tripwire that
# would say loudly if a document halved deeper than that. The solved
# values are lifted to part 1's scale and verified EXACTLY there:
# arithmetic that lied would die in the verify, not in the answer.

type Ent is Data:
  # one row entry: a column and its coefficient at the 2^4 scale
  Ent{c: U32, v: U32}

type Row is Data:
  # one equation: sparse entries over columns, both right-hand sides
  # at the 2^4 scale
  Row{ents: List<&2, Ent>, rx: U32, ry: U32}

# ---- part 2: the fixed point -------------------------------------------------------------------
#
# The wraparound is the sign: mod 2^32, a high-bit value IS its
# negative, which is how part 1 already carries its offsets. The one
# place the wrap needs help is a right shift - U32.div floors
# unsigned, so shifting a high-bit value would drop the weight the
# wrap carries - and there the shift restores it by hand: the
# arithmetic shift, spelled out (bend guide pitfalls, runtime rule 8).

def p2.neg(v: U32) -> U32:
  # the value's negative: the wrap is the sign
  U32.sub(0, v)

def p2.halve.hi(x: U32, hi: Bool) -> U32:
  # the halving that respects the wrap: a high-bit value is a negative
  # one, and its true half keeps the weight the wrap carried (2^31
  # back, once halved)
  match hi:
    case True{}:
      U32.add(U32.div(x, 2), 2147483648)
    case False{}:
      U32.div(x, 2)

def p2.halve(+x: U32) -> U32:
  p2.halve.hi(x, U32.is_lt(2147483647, x))

def p2.mul.hi(p: U32, hi: Bool) -> U32:
  # the product shifted back to the scale, the wrap respected (2^32 -
  # 2^28): two scale-16 values multiply into a scale-256 one
  match hi:
    case True{}:
      U32.add(U32.div(p, 16), 4026531840)
    case False{}:
      U32.div(p, 16)

def p2.mul(f: U32, y: U32) -> U32:
  # f times y, both at the scale, the product shifted back down to it
  # - exact, for the values are dyadic and the scale holds them
  +p : U32 = U32.mul(f, y)
  p2.mul.hi(p, U32.is_lt(2147483647, p))

def p2.div.go(fuel: Nat, mode: U32, x: U32, h: U32, big: Bool, small: Bool) -> U32:
  # the quotient walked to the head's own exponent: the head a power
  # of two (the instruction shapes make it so), its magnitude walked
  # to the scale's own 16 while the quotient halves or doubles with
  # each step - one def, for the walk and its verdicts are a cycle:
  # mode 0 weighs the head against one (big/small the caller's
  # verdicts, re-weighed each step)
  match fuel mode:
    case 0n, _:
      x                  # dead: the fuel outlasts the head's bits
    case 1n+p, 0:
      match big small:
        case True{}, _:
          # the head over one: halve the quotient, halve the head
          +h2 : U32 = U32.div(h, 2)
          p2.div.go(p, 0, p2.halve(x), h2, U32.is_lt(16, h2), U32.is_lt(h2, 16))
        case False{}, True{}:
          # the head under one: double the quotient, double the head
          +h3 : U32 = U32.mul(h, 2)
          p2.div.go(p, 0, U32.mul(x, 2), h3, U32.is_lt(16, h3), U32.is_lt(h3, 16))
        case False{}, False{}:
          x              # the head at one: the quotient is the answer
    case _, _:
      x                  # dead: the mode 0 is the whole machine

def p2.div.walk(+x: U32, +h: U32) -> U32:
  # the head's first weighing
  p2.div.go(16n, 0, x, h, U32.is_lt(16, h), U32.is_lt(h, 16))

def p2.div.signed(x: U32, h: U32, neg: Bool) -> U32:
  # the head's sign, read once on the way in: a negative head negates
  # the quotient and walks the magnitude
  match neg:
    case True{}:
      p2.div.walk(U32.sub(0, x), U32.sub(0, h))
    case False{}:
      p2.div.walk(x, h)

def p2.div(+x: U32, +h: U32) -> U32:
  # x / h at the scale: the pivot's normalization, exact while the
  # head is a power of two - the shape the instruction coefficients
  # make. A head outside that law cannot round-trip, and the pivot's
  # creation counts it
  p2.div.signed(x, h, U32.is_lt(2147483647, h))

def p2.pt.hi(p: U32, hi: Bool) -> U32:
  # part 1's 2^16 scale brought down to the elimination's 2^4, the
  # wrap respected (2^32 - 2^20)
  match hi:
    case True{}:
      U32.add(U32.div(p, 4096), 4293918720)
    case False{}:
      U32.div(p, 4096)

def p2.pt.part(+p: U32) -> U32:
  p2.pt.hi(p, U32.is_lt(2147483647, p))

def p2.pt(p: Pt) -> U32 & U32:
  # a pinned point's coordinates at the elimination's scale: a whole
  # number, for part 1 pins only whole points
  match p:
    case Pt{+x, +y}:
      (p2.pt.part(x), p2.pt.part(y))

def p2.snap(v: U32) -> U32:
  # the solved coordinate lifted to part 1's 2^16 scale: 2^12
  # doublings, exact for the dyadic values, wrap and all - merged
  # below and verified there
  U32.mul(v, 4096)

def p2.signed(v: U32, neg: Bool) -> U32:
  # the magnitude at the scale, the offset's sign applied - the row's
  # right-hand side; the flag is the parse's own
  match neg:
    case True{}:
      U32.sub(0, U32.mul(v, 16))
    case False{}:
      U32.mul(v, 16)

# ---- part 2: the entries ----------------------------------------------------------------------------

def ents.ins(fuel: Nat, mode: U32, acc: List<&2, Ent>, +ec: U32, +ev: U32, hc: U32, hv: U32, t: List<&2, Ent>, before: Bool) -> List<&2, Ent>:
  # one entry inserted in column order - one def, for the walk and its
  # verdict are a cycle (bend guide pitfalls, refusal 4): mode 0 walks the list,
  # mode 1 judges the challenger against the head it found
  match fuel mode:
    case 0n, _:
      acc                    # dead: the fuel outlasts the entries
    case 1n+p, 0:
      match acc:
        case Nil{}:
          Con{Ent{ec, ev}, Nil{}}
        case Con{Ent{h2c, h2v}, t2}:
          +h3 : U32 = h2c
          ents.ins(p, 1, Nil{}, ec, ev, h3, h2v, t2, U32.is_lt(ec, h3))
    case 1n+p, 1:
      match before:
        case True{}:
          Con{Ent{ec, ev}, Con{Ent{hc, hv}, t}}
        case False{}:
          Con{Ent{hc, hv}, ents.ins(p, 0, t, ec, ev, 0, 0, Nil{}, True{})}
    case _, _:
      acc                # dead: the modes 0 and 1 are the whole machine

def ents.sort.go(l: List<&2, Ent>, acc: List<&2, Ent>) -> List<&2, Ent>:
  match l:
    case Nil{}:
      acc
    case Con{e, t}:
      match e:
        case Ent{ec, ev}:
          ents.sort.go(t, ents.ins(64n, 0, acc, ec, ev, 0, 0, Nil{}, True{}))

def ents.sort(l: List<&2, Ent>) -> List<&2, Ent>:
  # the entries put in column order
  ents.sort.go(l, Nil{})

def p2.sub.of(ys: List<&2, Ent>, +f: U32) -> List<&2, Ent>:
  # the pivot's remaining entries, negated by the multiplier
  match ys:
    case Nil{}:
      Nil{}
    case Con{Ent{yc, yv}, t}:
      Con{Ent{yc, p2.neg(p2.mul(f, yv))}, p2.sub.of(t, f)}

def p2.sub(fuel: Nat, mode: U32, xs: List<&2, Ent>, ys: List<&2, Ent>, +f: U32, +xc: U32, +xv: U32, tx: List<&2, Ent>, +yc: U32, +yv: U32, ty: List<&2, Ent>, +v: U32, eq: Bool, lt: Bool) -> List<&2, Ent>:
  # xs - f*ys, both sides in column order, the entries that cancel to
  # exactly nothing dropped - one def, for the merge and its
  # verdicts are a cycle: mode 0 walks, 1 compares the columns, 2
  # weighs the combination, 3 orders the columns, 4 judges the drop
  match fuel mode:
    case 0n, _:
      xs                     # dead: the fuel outlasts the entries
    case 1n+p, 0:
      match xs ys:
        case Nil{}, ys2:
          p2.sub.of(ys2, f)
        case xs2, Nil{}:
          xs2
        case Con{Ent{x2c, x2v}, tx2}, Con{Ent{y2c, y2v}, ty2}:
          +x3 : U32 = x2c
          +y3 : U32 = y2c
          p2.sub(p, 1, Nil{}, Nil{}, f, x3, x2v, tx2, y3, y2v, ty2, 0, U32.is_eq(x3, y3), False{})
    case 1n+p, 1:
      match eq:
        case True{}:
          p2.sub(p, 2, xs, ys, f, xc, xv, tx, yc, yv, ty, U32.sub(xv, p2.mul(f, yv)), True{}, False{})
        case False{}:
          p2.sub(p, 3, xs, ys, f, xc, xv, tx, yc, yv, ty, 0, False{}, U32.is_lt(xc, yc))
    case 1n+p, 2:
      p2.sub(p, 4, xs, ys, f, xc, xv, tx, yc, yv, ty, v, True{}, U32.is_zero(v))
    case 1n+p, 3:
      match lt:
        case True{}:
          # x's column first: x kept, the ys walk on
          Con{Ent{xc, xv}, p2.sub(p, 0, tx, Con{Ent{yc, yv}, ty}, f, 0, 0, Nil{}, 0, 0, Nil{}, 0, True{}, False{})}
        case False{}:
          # y's column first: the negated pivot entry kept
          Con{Ent{yc, p2.neg(p2.mul(f, yv))}, p2.sub(p, 0, Con{Ent{xc, xv}, tx}, ty, f, 0, 0, Nil{}, 0, 0, Nil{}, 0, True{}, False{})}
    case 1n+p, 4:
      match lt:
        case True{}:
          # cancelled to nothing: neither side survives the column
          p2.sub(p, 0, tx, ty, f, 0, 0, Nil{}, 0, 0, Nil{}, 0, True{}, False{})
        case False{}:
          Con{Ent{xc, v}, p2.sub(p, 0, tx, ty, f, 0, 0, Nil{}, 0, 0, Nil{}, 0, True{}, False{})}
    case _, _:
      xs                 # dead: the modes 0 to 4 are the whole machine

def p2.drop(fuel: Nat, mode: U32, ents: List<&2, Ent>, +c: U32, t: List<&2, Ent>, +ec: U32, ev: U32, eq: Bool) -> List<&2, Ent>:
  # the entry at the column removed - one def, for the walk and its
  # verdict are a cycle
  match fuel mode:
    case 0n, _:
      ents                   # dead: the fuel outlasts the entries
    case 1n+p, 0:
      match ents:
        case Nil{}:
          Nil{}
        case Con{Ent{e2c, e2v}, t2}:
          +e3 : U32 = e2c
          p2.drop(p, 1, Nil{}, c, t2, e3, e2v, U32.is_eq(e3, c))
    case 1n+p, 1:
      match eq:
        case True{}:
          t
        case False{}:
          Con{Ent{ec, ev}, p2.drop(p, 0, t, c, Nil{}, 0, 0, False{})}
    case _, _:
      ents               # dead: the modes 0 and 1 are the whole machine

def p2.find(fuel: Nat, mode: U32, ents: List<&2, Ent>, +c: U32, t: List<&2, Ent>, +ec: U32, +ev: U32, eq: Bool, lt: Bool) -> Maybe<&2, U32>:
  # the row's coefficient at the column, if it holds one - the entries
  # in column order, so the column past the head is absent; one def,
  # for the walk and its verdicts are a cycle
  match fuel mode:
    case 0n, _:
      None{}                 # dead: the fuel outlasts the entries
    case 1n+p, 0:
      match ents:
        case Nil{}:
          None{}
        case Con{Ent{e2c, e2v}, t2}:
          +e3 : U32 = e2c
          p2.find(p, 1, Nil{}, c, t2, e3, e2v, U32.is_eq(e3, c), False{})
    case 1n+p, 1:
      match eq:
        case True{}:
          Some{ev}
        case False{}:
          p2.find(p, 2, ents, c, t, ec, ev, False{}, U32.is_lt(c, ec))
    case 1n+p, 2:
      match lt:
        case True{}:
          None{}             # the column past the head: absent
        case False{}:
          p2.find(p, 0, t, c, Nil{}, 0, 0, False{}, False{})
    case _, _:
      None{}             # dead: the modes 0 to 2 are the whole machine

def ents.norm(ents: List<&2, Ent>, +h: U32) -> List<&2, Ent>:
  # every coefficient divided by the row's head
  match ents:
    case Nil{}:
      Nil{}
    case Con{e, t}:
      match e:
        case Ent{ec, ev}:
          Con{Ent{ec, p2.div(ev, h)}, ents.norm(t, h)}

def row.head(r: Row) -> U32:
  # the row's leading column; an empty row's nowhere - the sentinel
  # column, which no pivot holds
  match r:
    case Row{Con{Ent{c, _}, _}, _, _}:
      c
    case Row{Nil{}, _, _}:
      4294967295

# ---- part 2: the columns ------------------------------------------------------------------------------

def p2.names(c: Con) -> List<&2, String>:
  # the instruction's names
  match c:
    case At{k, _, _}:
      Con{k, Nil{}}
    case Off{k, _, _, _, _, r}:
      Con{k, Con{r, Nil{}}}
    case Mid{z, a, b}:
      Con{z, Con{a, Con{b, Nil{}}}}

def p2.cols(fuel: Nat, mode: U32, cs: List<&2, Con>, ns: List<&2, String>, +k: String, +cols: Map<&2, U32>, +next: U32, got: Map<&2, U32> & Bool) -> Map<&2, U32> & U32:
  # every name numbered by first appearance - the pinned ones too, for
  # the numbering is only the elimination's working order; one def,
  # for the instructions and their names are a cycle: mode 0 pops an
  # instruction, 1 pops a name, 2 judges the numbering
  match fuel mode:
    case 0n, _:
      (cols, next)           # dead: the fuel outlasts the names
    case 1n+p, 0:
      match cs:
        case Nil{}:
          (cols, next)
        case Con{c, t}:
          p2.cols(p, 1, t, p2.names(c), k, cols, next, got)
    case 1n+p, 1:
      match ns:
        case Nil{}:
          p2.cols(p, 0, cs, Nil{}, k, cols, next, got)
        case Con{+k2, t}:
          p2.cols(p, 2, cs, t, k2, cols, next, Map.has(&2, U32, cols, k2))
    case 1n+p, 2:
      match got:
        case (m, True{}):
          p2.cols(p, 1, cs, ns, k, m, next, (Map.new(&2, U32), True{}))
        case (m, False{}):
          p2.cols(p, 1, cs, ns, k, Map.set(&2, U32, m, k, next), (next + 1 : U32), (Map.new(&2, U32), True{}))
    case _, _:
      (cols, next)       # dead: the modes 0 to 2 are the whole machine

# ---- part 2: the rows -----------------------------------------------------------------------------------

def p2.slot.value(+cf: U32, rx: U32, ry: U32, acc: List<&2, Ent>, v: U32 & U32) -> U32 & U32 & List<&2, Ent>:
  # the right-hand sides less the coefficient times the value
  match v:
    case (vx, vy):
      (U32.sub(rx, p2.mul(cf, vx)), (U32.sub(ry, p2.mul(cf, vy)), acc))

def p2.slot.point(+cf: U32, +cols: Map<&2, U32>, rx: U32, ry: U32, acc: List<&2, Ent>, got: Map<&2, Pt> & Pt) -> U32 & U32 & List<&2, Ent>:
  # the pinned name's point beside the map it came from
  match got:
    case (_, p):
      p2.slot.value(cf, rx, ry, acc, p2.pt(p))

def p2.slot.col(cf: U32, rx: U32, ry: U32, acc: List<&2, Ent>, got: Map<&2, U32> & U32) -> U32 & U32 & List<&2, Ent>:
  # the unpinned name's column beside the map it came from: the entry
  # consed
  match got:
    case (_, col):
      (rx, (ry, ents.ins(64n, 0, acc, col, cf, 0, 0, Nil{}, True{})))

def p2.row.kept(acc: List<&2, Row>, rx: U32, ry: U32, +ents: List<&2, Ent>) -> List<&2, Row>:
  # the row kept when it holds an entry at all
  match ents:
    case Nil{}:
      acc                   # every name pinned: part 1 owns the instruction
    case _:
      Con{Row{ents.sort(ents), rx, ry}, acc}

def p2.slot.offer(+nm: String, +cf: U32, +known: Map<&2, Pt>, +cols: Map<&2, U32>, rx: U32, ry: U32, acc: List<&2, Ent>, got: Map<&2, Pt> & Bool) -> U32 & U32 & List<&2, Ent>:
  # Map.has's answer: a pinned name folds into the right-hand sides,
  # an unpinned one becomes an entry
  match got:
    case (k2, True{}):
      p2.slot.point(cf, cols, rx, ry, acc, Map.get(Pt, Pt{0, 0}, k2, nm))
    case (k2, False{}):
      p2.slot.col(cf, rx, ry, acc, Map.get(U32, 0, cols, nm))

def p2.slot(got: U32 & U32 & List<&2, Ent>, p: String & U32, +known: Map<&2, Pt>, +cols: Map<&2, U32>) -> U32 & U32 & List<&2, Ent>:
  # one (name, coefficient) slot against the state the earlier slots
  # left: a pinned name folds into the right-hand sides, an unpinned
  # one becomes an entry
  match got p:
    case (rx, (ry, acc)), (nm, cf):
      +n2 : String = nm
      +c2 : U32 = cf
      p2.slot.offer(n2, c2, known, cols, rx, ry, acc, Map.has(&2, Pt, known, n2))

def p2.row.keep(acc: List<&2, Row>, got: U32 & U32 & List<&2, Ent>) -> List<&2, Row>:
  # the folded slots, split open for the keep
  match got:
    case (rx, (ry, ents)):
      p2.row.kept(acc, rx, ry, ents)

def p2.row(c: Con, +known: Map<&2, Pt>, +cols: Map<&2, U32>, acc: List<&2, Row>) -> List<&2, Row>:
  # one instruction's row: its (name, coefficient) slots composed, the
  # offsets in true units
  match c:
    case At{k, x, y}:
      acc                   # dead: an absolute instruction always pins its name in part 1
    case Off{k, nx, dx, ny, dy, r}:
      p2.row.keep(acc, p2.slot(p2.slot((p2.signed(dx, nx), (p2.signed(dy, ny), Nil{})), (r, p2.neg(16)), known, cols), (k, 16), known, cols))
    case Mid{z, a, b}:
      p2.row.keep(acc, p2.slot(p2.slot(p2.slot((0, (0, Nil{})), (b, p2.neg(16)), known, cols), (a, p2.neg(16)), known, cols), (z, 32), known, cols))

def p2.rows(cs: List<&2, Con>, +known: Map<&2, Pt>, +cols: Map<&2, U32>, acc: List<&2, Row>) -> List<&2, Row>:
  # every instruction's row onto the bag
  match cs:
    case Nil{}:
      acc
    case Con{c, t}:
      p2.rows(t, known, cols, p2.row(c, known, cols, acc))

# ---- part 2: the forward pass -----------------------------------------------------------------------------

def p2.forward.drop(t: List<&2, Row>, m: Map<&2, Row>, b: U32, rx: U32, ry: U32, ok: Bool) -> List<&2, Row> & Map<&2, Row> & U32:
  # the emptied row's right-hand sides: exactly zero, or the document
  # disagrees with itself
  match ok:
    case True{}:
      (t, (m, b))
    case False{}:
      (t, (m, (b + 1 : U32)))

def p2.forward.put(t: List<&2, Row>, m: Map<&2, Row>, b: U32, ec: U32, ents2: List<&2, Ent>, qx: U32, qy: U32, ok: Bool) -> List<&2, Row> & Map<&2, Row> & U32:
  # the round trip's verdict: the quotient times the head is the
  # right-hand side again - a head outside the power-of-two law
  # cannot pass it, and the count says so loudly
  match ok:
    case True{}:
      (t, (Map.set(&2, Row, m, U32.show(ec), Row{ents2, qx, qy}), b))
    case False{}:
      (t, (Map.set(&2, Row, m, U32.show(ec), Row{ents2, qx, qy}), (b + 1 : U32)))

def p2.forward.live(t: List<&2, Row>, m: Map<&2, Row>, b: U32, ec: U32, +ev: U32, +rx: U32, +ry: U32, ents2: List<&2, Ent>, +qx: U32, +qy: U32) -> List<&2, Row> & Map<&2, Row> & U32:
  # the normalized row beside its round trip: each quotient times the
  # head is its right-hand side again
  p2.forward.put(t, m, b, ec, ents2, qx, qy, Bool.and(U32.is_eq(p2.mul(qx, ev), rx), U32.is_eq(p2.mul(qy, ev), ry)))

def p2.forward.free(r: Row, t: List<&2, Row>, m: Map<&2, Row>, b: U32) -> List<&2, Row> & Map<&2, Row> & U32:
  # no pivot at the leading column: an empty row drops, a live one is
  # normalized into the pivot
  match r:
    case Row{Nil{}, +rx, +ry}:
      p2.forward.drop(t, m, b, rx, ry, Bool.and(U32.is_zero(rx), U32.is_zero(ry)))
    case Row{Con{e, ents}, +rx, +ry}:
      match e:
        case Ent{ec, ev2}:
          +ev : U32 = ev2
          p2.forward.live(t, m, b, ec, ev, rx, ry, ents.norm(ents, ev), p2.div(rx, ev), p2.div(ry, ev))

def p2.forward.step(got: Map<&2, Row> & Row, +r: Row, t: List<&2, Row>, b: U32) -> List<&2, Row> & Map<&2, Row> & U32:
  # the pivot lookup beside the popped row
  match got r:
    case (m, Row{Con{Ent{4294967295, 0}, Nil{}}, _, _}), _:
      p2.forward.free(r, t, m, b)
    case (m, Row{pt2, prx, pry}), Row{Con{e, ents}, rx, ry}:
      # the pivot's head implicit and unit: the row folded flat
      # against it, its own head cancelled exactly
      match e:
        case Ent{ec, ev2}:
          +ev : U32 = ev2
          (Con{Row{p2.sub(128n, 0, ents, pt2, ev, 0, 0, Nil{}, 0, 0, Nil{}, 0, True{}, False{}), U32.sub(rx, p2.mul(ev, prx)), U32.sub(ry, p2.mul(ev, pry))}, t}, (m, b))
    case (m, _), Row{Nil{}, _, _}:
      # dead: an empty row holds no head to fold against
      (Con{r, t}, (m, b))

def p2.forward(fuel: Nat, st: List<&2, Row> & Map<&2, Row> & U32) -> Map<&2, Row> & U32:
  # the pending rows, one folded or pivoted per fuel - one def, for
  # the loop and its steps are a cycle, the state riding in the slot:
  # a row whose leading column has a pivot folds flat against it and
  # is requeued; one whose column is free is normalized into the
  # pivot; one that reduced to nothing drops, the document agreeing
  # with itself or not
  match fuel st:
    case 0n, (_, (m, b)):
      (m, b)                # dead: the fuel outlasts the rows
    case 1n+p, (Nil{}, (m, b)):
      (m, b)                # the bag empty: the fixpoint
    case 1n+p, (Con{+r, t}, (m, b)):
      p2.forward(p, p2.forward.step(Map.get(Row, Row{Con{Ent{4294967295, 0}, Nil{}}, 0, 0}, m, U32.show(row.head(r))), r, t, b))

# ---- part 2: the backward pass ------------------------------------------------------------------------------

def p2.back(fuel: Nat, mode: U32, +c: U32, +oc: U32, +pivots: Map<&2, Row>, hasv: Map<&2, Row> & Bool, got1: Map<&2, Row> & Row, got2: Maybe<&2, U32>, got3: Map<&2, Row> & Row) -> Map<&2, Row>:
  # the pivot columns from the top down, each eliminated from every
  # earlier pivot row - one def, for the columns and their verdicts
  # are a cycle: mode 0 steps a column, 1 judges its pivot, 2 offers
  # the earlier row, 3 judges its entry, 4 folds; c counts the columns
  # still above, oc walks the earlier ones down. A row reduced to
  # nothing means its column's value is the right-hand side itself
  match fuel mode:
    case 0n, _:
      pivots                # dead: the fuel outlasts the columns
    case 1n+p, 0:
      match c:
        case 0:
          pivots            # below column 0: done
        case _:
          p2.back(p, 1, c, oc, pivots, Map.has(&2, Row, pivots, U32.show((c - 1 : U32))), got1, got2, got3)
    case 1n+p, 1:
      match hasv:
        case (m, True{}):
          p2.back(p, 2, c, (c - 1 : U32), pivots, (Map.new(&2, Row), True{}), Map.get(Row, Row{Con{Ent{4294967295, 0}, Nil{}}, 0, 0}, pivots, U32.show((c - 1 : U32))), got2, got3)
        case (m, False{}):
          p2.back(p, 0, (c - 1 : U32), oc, m, (Map.new(&2, Row), True{}), got1, got2, got3)
    case 1n+p, 2:
      # the earlier row beside the map it came from: its entry at the
      # column, if any
      match got1:
        case (m, Row{ents, rx, ry}):
          +m2 : Map<&2, Row> = m
          p2.back(p, 3, c, oc, m2, hasv, (Map.new(&2, Row), Row{Con{Ent{4294967295, 0}, Nil{}}, 0, 0}), p2.find(128n, 0, ents, (c - 1 : U32), Nil{}, 0, 0, False{}, False{}), got3)
    case 1n+p, 3:
      match oc:
        case 0:
          match got2:
            case None{}:
              # the earliest column free of this one: the column done
              p2.back(p, 0, (c - 1 : U32), oc, pivots, hasv, got1, got2, got3)
            case Some{v}:
              +v2 : U32 = v
              p2.back(p, 4, c, oc, pivots, hasv, Map.get(Row, Row{Con{Ent{4294967295, 0}, Nil{}}, 0, 0}, pivots, U32.show(oc)), Some{v2}, Map.get(Row, Row{Con{Ent{4294967295, 0}, Nil{}}, 0, 0}, pivots, U32.show((c - 1 : U32))))
        case _:
          match got2:
            case None{}:
              # the row free of the column: the next one down
              p2.back(p, 2, c, (oc - 1 : U32), pivots, hasv, Map.get(Row, Row{Con{Ent{4294967295, 0}, Nil{}}, 0, 0}, pivots, U32.show((oc - 1 : U32))), None{}, got3)
            case Some{v}:
              +v2 : U32 = v
              p2.back(p, 4, c, oc, pivots, hasv, Map.get(Row, Row{Con{Ent{4294967295, 0}, Nil{}}, 0, 0}, pivots, U32.show(oc)), Some{v2}, Map.get(Row, Row{Con{Ent{4294967295, 0}, Nil{}}, 0, 0}, pivots, U32.show((c - 1 : U32))))
    case 1n+p, 4:
      # the pivot beside the map it came from: the earlier row folded
      # against it, its entry at the column gone with the pivot's
      # implicit unit head
      match got1:
        case (m, Row{ents, rx, ry}):
          match got2:
            case Some{v}:
              match got3:
                case (m3, Row{pents, prx, pry}):
                  +v2 : U32 = v
                  p2.back(p, 3, c, oc, Map.set(&2, Row, m3, U32.show(oc), Row{p2.sub(128n, 0, p2.drop(64n, 0, ents, (c - 1 : U32), Nil{}, 0, 0, False{}), pents, v2, 0, 0, Nil{}, 0, 0, Nil{}, 0, True{}, False{}), U32.sub(rx, p2.mul(v2, prx)), U32.sub(ry, p2.mul(v2, pry))}), hasv, (Map.new(&2, Row), Row{Con{Ent{4294967295, 0}, Nil{}}, 0, 0}), None{}, (Map.new(&2, Row), Row{Con{Ent{4294967295, 0}, Nil{}}, 0, 0}))
            case None{}:
              pivots          # dead: mode 4 only follows a Some
    case _, _:
      pivots             # dead: the modes 0 to 4 are the whole machine

# ---- part 2: the values ------------------------------------------------------------------------------------

def p2.values(fuel: Nat, mode: U32, +c: U32, +pivots: Map<&2, Row>, +vals: Map<&2, Pt>, n: U32, got: Map<&2, Row> & Row) -> Map<&2, Pt> & U32:
  # the reduced pivot rows read, one column per fuel - an empty row
  # means its column's value is the right-hand side itself, snapped to
  # the fixed point; a row still entangled, or a column without a
  # pivot, is not a value
  match fuel mode:
    case 0n, _:
      (vals, n)
    case 1n+p, 0:
      p2.values(p, 1, c, pivots, vals, n, Map.get(Row, Row{Con{Ent{0, 16}, Nil{}}, 0, 0}, pivots, U32.show(c)))
    case 1n+p, 1:
      match got:
        case (m, Row{Nil{}, rx, ry}):
          # determined: the value snapped and kept
          p2.values(p, 0, (c + 1 : U32), m, Map.set(&2, Pt, vals, U32.show(c), Pt{p2.snap(rx), p2.snap(ry)}), (n + 1 : U32), (Map.new(&2, Row), Row{Con{Ent{0, 16}, Nil{}}, 0, 0}))
        case (m, _):
          p2.values(p, 0, (c + 1 : U32), m, vals, n, (Map.new(&2, Row), Row{Con{Ent{0, 16}, Nil{}}, 0, 0}))
    case _, _:
      (vals, n)          # dead: the modes 0 and 1 are the whole machine

def p2.merge(fuel: Nat, mode: U32, pairs: List<&2, +Sigma<String, _ => U32>>, +vals: Map<&2, Pt>, m: Map<&2, Pt>, +k: String, +c: U32, got1: Map<&2, Pt> & Bool, got2: Map<&2, Pt> & Pt) -> Map<&2, Pt>:
  # the columns' (name, column) pairs: a determined column hands its
  # snapped point to the name - one def, for the walk and its lookups
  # are a cycle
  match fuel mode:
    case 0n, _:
      m
    case 1n+p, 0:
      match pairs:
        case Nil{}:
          m
        case Con{(k2, c2), t}:
          +k3 : String = k2
          +c3 : U32 = c2
          p2.merge(p, 1, t, vals, m, k3, c3, Map.has(&2, Pt, vals, U32.show(c3)), got2)
    case 1n+p, 1:
      match got1:
        case (v2, True{}):
          p2.merge(p, 2, pairs, vals, m, k, c, (Map.new(&2, Pt), True{}), Map.get(Pt, Pt{0, 0}, v2, U32.show(c)))
        case (_, False{}):
          p2.merge(p, 0, pairs, vals, m, k, c, (Map.new(&2, Pt), True{}), got2)
    case 1n+p, 2:
      match got2:
        case (v2, point):
          p2.merge(p, 0, pairs, vals, Map.set(&2, Pt, m, k, point), k, c, (Map.new(&2, Pt), True{}), (Map.new(&2, Pt), Pt{0, 0}))
    case _, _:
      m                  # dead: the modes 0 to 2 are the whole machine

# ---- part 2: the answer -------------------------------------------------------------------------------------

def p2.some.got(+n: U32, cf: U32, got: Map<&2, Pt> & Pt) -> Maybe<&2, Pt> & U32 & U32:
  # Map.get's answer: the point beside the diagnostics
  match got:
    case (_, p):
      (Some{p}, (cf, n))

def p2.some(name: String, +n: U32, cf: U32, m: Map<&2, Pt>) -> Maybe<&2, Pt> & U32 & U32:
  p2.some.got(n, cf, Map.get(Pt, Pt{0, 0}, m, name))

def p2.pointed(name: String, +n: U32, cf: U32, got: Map<&2, Pt> & Bool, m: Map<&2, Pt>) -> Maybe<&2, Pt> & U32 & U32:
  # Map.has's answer: the name's point, or its loud absence
  match got:
    case (m2, True{}):
      p2.some(name, n, cf, m2)
    case (_, False{}):
      (None{}, (cf, n))

def p2.conflicted(s: String, +name: String, n: U32, st: Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32) -> Maybe<&2, Pt> & U32 & U32:
  # the verify's state: the conflicts beside the lookup
  match st:
    case (_, rest):
      match rest:
        case (+m, rest2):
          match rest2:
            case (_, rest3):
              match rest3:
                case (cf, _):
                  p2.pointed(name, n, cf, Map.has(&2, Pt, m, name), m)

def p2.verified(+s: String, +name: String, m: Map<&2, Pt>, n: U32) -> Maybe<&2, Pt> & U32 & U32:
  # the solved points merged into part 1's, every fully-pinned
  # instruction verified against them, the name looked up
  p2.conflicted(s, name, n, verify.walk(cons.of(s), (None{}, (m, (Set.new(), (0, (0, 0)))))))

def p2.valued(s: String, name: String, +cols: Map<&2, U32>, +m: Map<&2, Pt>, bad: U32, got: Map<&2, Pt> & U32) -> Maybe<&2, Pt> & U32 & U32:
  # the snapped values beside their count: merged into the pinned
  # points, verified
  match got:
    case (vals, n):
      p2.verified(s, name, p2.merge(65536n, 0, Map.to_list(&2, U32, cols), vals, m, "", 0, (Map.new(&2, Pt), True{}), (Map.new(&2, Pt), Pt{0, 0})), (n + bad : U32))

def p2.solved(s: String, name: String, +cols: Map<&2, U32>, +next: U32, +m: Map<&2, Pt>, pivots: Map<&2, Row>, bad: U32) -> Maybe<&2, Pt> & U32 & U32:
  # the reduced rows read: the determined columns snapped and merged
  p2.valued(s, name, cols, m, bad, p2.values(U32.to_nat((next + next : U32)), 0, 0, pivots, Map.new(&2, Pt), 0, (Map.new(&2, Row), Row{Con{Ent{0, 16}, Nil{}}, 0, 0})))

def p2.forwarded(s: String, name: String, +cols: Map<&2, U32>, +next: U32, +m: Map<&2, Pt>, got: Map<&2, Row> & U32) -> Maybe<&2, Pt> & U32 & U32:
  # the pivots beside the inconsistent count: the backward pass
  match got:
    case (pivots, bad):
      p2.solved(s, name, cols, next, m, p2.back(4194304n, 0, next, 0, pivots, (Map.new(&2, Row), True{}), (Map.new(&2, Row), Row{Con{Ent{4294967295, 0}, Nil{}}, 0, 0}), None{}, (Map.new(&2, Row), Row{Con{Ent{4294967295, 0}, Nil{}}, 0, 0})), bad)

def p2.eliminated(s: String, name: String, +cols: Map<&2, U32>, +next: U32, +m: Map<&2, Pt>, rows: List<&2, Row>) -> Maybe<&2, Pt> & U32 & U32:
  # the rows eliminated: the forward pass first
  p2.forwarded(s, name, cols, next, m, p2.forward(1048576n, (rows, (Map.new(&2, Row), 0))))

def p2.numbered(+s: String, name: String, +m: Map<&2, Pt>, got: Map<&2, U32> & U32) -> Maybe<&2, Pt> & U32 & U32:
  # the names beside their count: the rows built over them
  match got:
    case (+cols, next):
      p2.eliminated(s, name, cols, next, m, p2.rows(cons.of(s), m, cols, Nil{}))

def p2.pinned(+s: String, name: String, got: List<&2, Con> & Maybe<&2, String> & Map<&2, Pt> & Set() & U32 & U32 & U32) -> Maybe<&2, Pt> & U32 & U32:
  # part 1's fixpoint: the pinned points peeled out, the rest to solve
  match got:
    case (_, st):
      match st:
        case (_, rest):
          match rest:
            case (m, _):
              p2.numbered(s, name, m, p2.cols(65536n, 0, cons.of(s), Nil{}, "", Map.new(&2, U32), 0, (Map.new(&2, U32), True{})))

def p2.of(+s: String, name: String) -> Maybe<&2, Pt> & U32 & U32:
  # any name's point, by propagation and elimination, with the
  # document's diagnostics: the verify conflicts beside the
  # determined count
  p2.pinned(s, name, fix(1024n, round(cons.of(s), (None{}, (Map.new(&2, Pt), (Set.new(), (0, (0, 0))))))))

def p2.known.of(got: Maybe<&2, Pt> & U32 & U32) -> Bool:
  # whether the name resolved at all
  match got:
    case (Some{p}, _):
      True{}
    case (None{}, _):
      False{}

def p2.x.of.pt(p: Pt) -> U32:
  match p:
    case Pt{x, _}:
      U32.div(x, 65536)

def p2.x.of(got: Maybe<&2, Pt> & U32 & U32) -> U32:
  # the x coordinate, unscaled - 0 when the name never resolved
  match got:
    case (Some{p}, _):
      p2.x.of.pt(p)
    case (None{}, _):
      0

def p2.y.of.pt(p: Pt) -> U32:
  match p:
    case Pt{_, y}:
      U32.div(y, 65536)

def p2.y.of(got: Maybe<&2, Pt> & U32 & U32) -> U32:
  # the y coordinate, unscaled - 0 when the name never resolved
  match got:
    case (Some{p}, _):
      p2.y.of.pt(p)
    case (None{}, _):
      0

def p2.xr.of.pt(p: Pt) -> U32:
  match p:
    case Pt{x, _}:
      U32.mod(x, 65536)

def p2.xr.of(got: Maybe<&2, Pt> & U32 & U32) -> U32:
  # the x remainder: 0 when the coordinate is whole
  match got:
    case (Some{p}, _):
      p2.xr.of.pt(p)
    case (None{}, _):
      0

def p2.yr.of.pt(p: Pt) -> U32:
  match p:
    case Pt{_, y}:
      U32.mod(y, 65536)

def p2.yr.of(got: Maybe<&2, Pt> & U32 & U32) -> U32:
  # the y remainder: 0 when the coordinate is whole
  match got:
    case (Some{p}, _):
      p2.yr.of.pt(p)
    case (None{}, _):
      0

def p2.conflict.of(got: Maybe<&2, Pt> & U32 & U32) -> U32:
  # the verify conflicts: fully-pinned instructions that disagree
  match got:
    case (_, (cf, _)):
      cf

def p2.determined.of(got: Maybe<&2, Pt> & U32 & U32) -> U32:
  # how many columns the elimination solved
  match got:
    case (_, (_, n)):
      n

def part2(s: String) -> Maybe<&2, Pt> & U32 & U32:
  # the X's point, with the document's diagnostics
  p2.of(s, "X")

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

def p2.print.diags(rest: U32 & U32) -> IO(Unit):
  # the tripwires beside the solved count - a healthy document reads
  # zero conflicts
  match rest:
    case (cf, n):
      IO.print(" (verify conflicts: " ++ U32.show(cf)
        ++ ", determined: " ++ U32.show(n) ++ ")")

def p2.print.whole(x: U32, y: U32, rest: U32 & U32) -> IO(Unit):
  do IO<Unit>:
    IO.print("part 2: " ++ U32.show(U32.div(x, 65536)) ++ "," ++ U32.show(U32.div(y, 65536)))
    p2.print.diags(rest)

def p2.print.raw(+x: U32, +y: U32, rest: U32 & U32) -> IO(Unit):
  # a point the scale cannot show whole - loud, not silently floored;
  # each coordinate read twice below, so +
  do IO<Unit>:
    IO.print("part 2: NOT WHOLE - scaled " ++ U32.show(x) ++ "," ++ U32.show(y)
      ++ " (x remainder " ++ U32.show(U32.mod(x, 65536))
      ++ ", y remainder " ++ U32.show(U32.mod(y, 65536)) ++ ")")
    p2.print.diags(rest)

def p2.print.at(whole: Bool, x: U32, y: U32, rest: U32 & U32) -> IO(Unit):
  match whole:
    case True{}:
      p2.print.whole(x, y, rest)
    case False{}:
      p2.print.raw(x, y, rest)

def p2.print.check(+x: U32, +y: U32, rest: U32 & U32) -> IO(Unit):
  p2.print.at(Bool.and(U32.is_zero(U32.mod(x, 65536)), U32.is_zero(U32.mod(y, 65536))), x, y, rest)

def p2.print.pt(p: Pt, rest: U32 & U32) -> IO(Unit):
  match p:
    case Pt{x, y}:
      p2.print.check(x, y, rest)

def p2.print.none(rest: U32 & U32) -> IO(Unit):
  do IO<Unit>:
    IO.print("part 2: X unresolved")
    p2.print.diags(rest)

def p2.print(got: Maybe<&2, Pt> & U32 & U32) -> IO(Unit):
  # the answer, or its loud absence, beside the tripwires
  match got:
    case (Some{p}, rest):
      p2.print.pt(p, rest)
    case (None{}, rest):
      p2.print.none(rest)

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d07/sample.txt"), 100000)
    p1.print(part1(text))
    p2.print(part2(text))
