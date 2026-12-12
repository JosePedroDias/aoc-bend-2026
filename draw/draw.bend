import Base

# Pure 2D drawing over the Image quadtree — no effects, no linking. Every
# primitive is a function Image -> Image, so it runs on every lane, and
# the native Window (or a PPM export, or headless App.play tests) just
# shows the value this code builds.
#
# A window holds a square quadtree: Pix{color} paints a whole sub-square,
# Qua{tl, tr, bl, br} splits it in four. A screen is 2^depth pixels wide;
# pass depth and mid = 2^(depth-1) together (256px -> 8n and 128).
#
# Coordinates: x grows right, y grows down, (0, 0) is the top-left corner.
# Colors are 0xRRGGBB packed U32s (Draw.rgb). Fill boxes are half-open:
# they cover x0 <= x < x1 and y0 <= y < y1. Polygon points are pixel
# coordinates on the shape's boundary. Nothing clips, so keep coordinates
# inside the screen; stroke stamps clamp at the top and left edge, and
# circles need r >= 1.
#
# The API is one idea - polygons - over two atoms:
#   Draw.pixel / Draw.get               set and read one pixel
#   Draw.fill                           paint a half-open box (the engine)
#   Draw.poly(points, color)            even-odd scanline fill
#   Draw.stroke(points, width, color)   closed outline, w x w stamps
#   Draw.circle.points(cx, cy, r)       the circle AS a polygon
#   Draw.text(...)                      a stroke-segment font: each glyph
#                                       is a few open point paths
#   Draw.row / Draw.count / Draw.row.bytes    readouts; the last is the
#   trivial PPM export - PPM to PNG stays a shell call (sips on macOS)

# ---- colors -------------------------------------------------------------

def Draw.rgb(r: U32, g: U32, b: U32) -> U32:
  ((r * 65536 : U32) + ((g * 256 : U32) + b : U32) : U32)

# ---- screen sizes --------------------------------------------------------

def Draw.pow2(k: Nat) -> U32:
  # 2^k - a screen's side from its depth, half of it from one less
  match k:
    case 0n:
      1
    case 1n+p:
      +h : U32 = Draw.pow2(p)
      (h + h : U32)

# ---- pixel set and read -------------------------------------------------

# Which quadrant a point lands in. The picks construct tiny data values,
# which is cheap on every lane.
type Quad is Data:
  QTL{}
  QTR{}
  QBL{}
  QBR{}

def Draw.px.quad(+qy: Bool, +qx: Bool) -> Quad:
  Bool.pick(Quad, qy, Bool.pick(Quad, qx, QBR{}, QBL{}), Bool.pick(Quad, qx, QTR{}, QTL{}))

# The rebuilt node: res goes into the quadrant q names; the match is the
# placement, so no pick branch ever holds an Image.
def Draw.px.rebuild(q: Quad, tl: Image, tr: Image, bl: Image, br: Image, res: Image) -> Image:
  match q:
    case QTL{}:
      Qua{res, tr, bl, br}
    case QTR{}:
      Qua{tl, res, bl, br}
    case QBL{}:
      Qua{tl, tr, res, br}
    case QBR{}:
      Qua{tl, tr, bl, res}

# Set the pixel at (x, y). Descends the tree, splitting solid Pix leaves on
# the way; each level makes exactly ONE recursive call, and the match in
# Draw.px.rebuild places its result (native picks evaluate both branches
# eagerly, so no pick branch may hold a recursive call).
def Draw.px(+depth: Nat, img: Image, +ox: U32, +oy: U32, +mid: U32, +x: U32, +y: U32, +color: U32) -> Image:
  match depth img:
    case 0n, _:
      Pix{color}
    case 1n+p, Pix{+c}:
      Draw.px.rebuild(
        Draw.px.quad(U32.is_ge((y - oy : U32), mid), U32.is_ge((x - ox : U32), mid)),
        Pix{c}, Pix{c}, Pix{c}, Pix{c},
        Draw.px(p, Pix{c},
          Bool.pick(U32, U32.is_ge((x - ox : U32), mid), (ox + mid : U32), ox),
          Bool.pick(U32, U32.is_ge((y - oy : U32), mid), (oy + mid : U32), oy),
          (mid >> 1n : U32), x, y, color))
    case 1n+p, Qua{+tl, +tr, +bl, +br}:
      Draw.px.rebuild(
        Draw.px.quad(U32.is_ge((y - oy : U32), mid), U32.is_ge((x - ox : U32), mid)),
        tl, tr, bl, br,
        Draw.px(p,
          Bool.pick(Image, U32.is_ge((y - oy : U32), mid),
            Bool.pick(Image, U32.is_ge((x - ox : U32), mid), br, bl),
            Bool.pick(Image, U32.is_ge((x - ox : U32), mid), tr, tl)),
          Bool.pick(U32, U32.is_ge((x - ox : U32), mid), (ox + mid : U32), ox),
          Bool.pick(U32, U32.is_ge((y - oy : U32), mid), (oy + mid : U32), oy),
          (mid >> 1n : U32), x, y, color))

def Draw.pixel(depth: Nat, +mid: U32, img: Image, +x: U32, +y: U32, +color: U32) -> Image:
  Draw.px(depth, img, 0, 0, mid, x, y, color)

# Read the pixel at (x, y): the color of the leaf that covers it. A solid
# node answers at once; only a mixed node descends, the same single
# recursive call px makes.
def Draw.get.go(+depth: Nat, img: Image, +ox: U32, +oy: U32, +mid: U32, +x: U32, +y: U32) -> U32:
  match depth img:
    case _, Pix{c}:
      c
    case 0n, Qua{_, _, _, _}:
      0
    case 1n+p, Qua{tl, tr, bl, br}:
      Draw.get.go(p,
        Bool.pick(Image, U32.is_ge((y - oy : U32), mid),
          Bool.pick(Image, U32.is_ge((x - ox : U32), mid), br, bl),
          Bool.pick(Image, U32.is_ge((x - ox : U32), mid), tr, tl)),
        Bool.pick(U32, U32.is_ge((x - ox : U32), mid), (ox + mid : U32), ox),
        Bool.pick(U32, U32.is_ge((y - oy : U32), mid), (oy + mid : U32), oy),
        (mid >> 1n : U32), x, y)

def Draw.get(depth: Nat, +mid: U32, img: Image, +x: U32, +y: U32) -> U32:
  Draw.get.go(depth, img, 0, 0, mid, x, y)

# ---- filled boxes -------------------------------------------------------

# The covered/disjoint verdict for one node, computed by the CALLER and
# passed down: branching on it needs a match, and matches can only
# scrutinize parameters. An empty rect (x0 >= x1 or y0 >= y1) is disjoint
# from everything.
type FillV is Data:
  FillV{cov: Bool, dis: Bool}

# The verdict for one node against the box [x0, x1) x [y0, y1): covered
# means the box holds the node's whole square, missed means they never
# meet. A node's pixel side is 2*mid - except a leaf pixel (mid 0),
# which still occupies one cell; without that, a 1-wide strip against a
# node boundary paints the cell at its exclusive edge too (the
# rect_outlines_exactly_its_box law caught it: 51 painted, 36 owed).
def Draw.fill.v(+ox: U32, +oy: U32, +mid: U32, +x0: U32, +y0: U32, +x1: U32, +y1: U32) -> FillV:
  +side = Bool.pick(U32, U32.is_eq(mid, 0), 1, (mid + mid : U32))
  FillV{
    (U32.is_ge(ox, x0) && U32.is_ge(oy, y0)
      && U32.is_ge(x1, (ox + side : U32))
      && U32.is_ge(y1, (oy + side : U32))),
    (U32.is_ge(ox, x1) || U32.is_ge(oy, y1) || U32.is_ge(x0, x1) || U32.is_ge(y0, y1)
      || U32.is_ge(x0, (ox + side : U32))
      || U32.is_ge(y0, (oy + side : U32)))
  }

# Fill [x0, x1) x [y0, y1) with color. Quadtree-aware: a node the rect
# covers whole becomes one Pix, a node the rect misses is returned as it
# was, and only the edges keep descending. The verdict v was computed by
# the parent, so only the partial case recurses - and its four recursive
# calls sit in match case bodies, which are lazy on every lane.
def Draw.fill.go(+depth: Nat, img: Image, +ox: U32, +oy: U32, +mid: U32, +x0: U32, +y0: U32, +x1: U32, +y1: U32, +color: U32, v: FillV) -> Image:
  match depth img v:
    case _, _, FillV{True{}, _}:
      Pix{color}
    case _, keep, FillV{False{}, True{}}:
      keep
    case 0n, keep, FillV{False{}, False{}}:
      keep
    case 1n+p, Pix{+c}, FillV{False{}, False{}}:
      Qua{
        Draw.fill.go(p, Pix{c}, ox, oy, (mid >> 1n : U32), x0, y0, x1, y1, color,
          Draw.fill.v(ox, oy, (mid >> 1n : U32), x0, y0, x1, y1)),
        Draw.fill.go(p, Pix{c}, (ox + mid : U32), oy, (mid >> 1n : U32), x0, y0, x1, y1, color,
          Draw.fill.v((ox + mid : U32), oy, (mid >> 1n : U32), x0, y0, x1, y1)),
        Draw.fill.go(p, Pix{c}, ox, (oy + mid : U32), (mid >> 1n : U32), x0, y0, x1, y1, color,
          Draw.fill.v(ox, (oy + mid : U32), (mid >> 1n : U32), x0, y0, x1, y1)),
        Draw.fill.go(p, Pix{c}, (ox + mid : U32), (oy + mid : U32), (mid >> 1n : U32), x0, y0, x1, y1, color,
          Draw.fill.v((ox + mid : U32), (oy + mid : U32), (mid >> 1n : U32), x0, y0, x1, y1))
      }
    case 1n+p, Qua{tl, tr, bl, br}, FillV{False{}, False{}}:
      Qua{
        Draw.fill.go(p, tl, ox, oy, (mid >> 1n : U32), x0, y0, x1, y1, color,
          Draw.fill.v(ox, oy, (mid >> 1n : U32), x0, y0, x1, y1)),
        Draw.fill.go(p, tr, (ox + mid : U32), oy, (mid >> 1n : U32), x0, y0, x1, y1, color,
          Draw.fill.v((ox + mid : U32), oy, (mid >> 1n : U32), x0, y0, x1, y1)),
        Draw.fill.go(p, bl, ox, (oy + mid : U32), (mid >> 1n : U32), x0, y0, x1, y1, color,
          Draw.fill.v(ox, (oy + mid : U32), (mid >> 1n : U32), x0, y0, x1, y1)),
        Draw.fill.go(p, br, (ox + mid : U32), (oy + mid : U32), (mid >> 1n : U32), x0, y0, x1, y1, color,
          Draw.fill.v((ox + mid : U32), (oy + mid : U32), (mid >> 1n : U32), x0, y0, x1, y1))
      }

def Draw.fill(+depth: Nat, +mid: U32, img: Image, +x0: U32, +y0: U32, +x1: U32, +y1: U32, +color: U32) -> Image:
  Draw.fill.go(depth, img, 0, 0, mid, x0, y0, x1, y1, color, Draw.fill.v(0, 0, mid, x0, y0, x1, y1))

# ---- points and stroking ------------------------------------------------

# A 2D point: P{60, 104} is (60, 104).
type Point is Data:
  P{x: U32, y: U32}

# Reverse a list - the circle walk collects backwards, and the PPM rows
# come out blue-first.
def Draw.rev(a, -A: Kind(a), xs: List<a, A>, acc: List<a, A>) -> List<a, A>:
  match xs:
    case Nil{}:
      acc
    case Con{h, t}:
      Draw.rev(a, A, t, Con{h, acc})

def Draw.wide(+x0: U32, +x1: U32) -> U32:
  Bool.pick(U32, U32.is_ge(x1, x0), (x1 - x0 : U32), (x0 - x1 : U32))

def Draw.tall(+y0: U32, +y1: U32) -> U32:
  Bool.pick(U32, U32.is_ge(y1, y0), (y1 - y0 : U32), (y0 - y1 : U32))

# The positions of the 1px line, collected as they are walked. Integer
# walk: the major axis steps every pixel, the minor axis steps when an
# error accumulator crosses; all U32, no signed arithmetic, and walking
# off the left/top edge is the caller's job to avoid. fuel counts the
# pixels left to walk; 4294967295 steps backwards.
def Draw.seg.walk(+fuel: Nat, +x: U32, +y: U32, +dm: U32, +dM: U32, +x_major: Bool, +sx_pos: Bool, +sy_pos: Bool, +err: U32, acc: List<&2, Point>) -> List<&2, Point>:
  match fuel:
    case 0n:
      acc
    case 1n+p:
      Draw.seg.walk(p,
        Bool.pick(U32, x_major,
          (x + Bool.pick(U32, sx_pos, 1, 4294967295) : U32),
          Bool.pick(U32, U32.is_ge((err + dm : U32), dM),
            (x + Bool.pick(U32, sx_pos, 1, 4294967295) : U32),
            x)),
        Bool.pick(U32, x_major,
          Bool.pick(U32, U32.is_ge((err + dm : U32), dM),
            (y + Bool.pick(U32, sy_pos, 1, 4294967295) : U32),
            y),
          (y + Bool.pick(U32, sy_pos, 1, 4294967295) : U32)),
        dm, dM, x_major, sx_pos, sy_pos,
        Bool.pick(U32, U32.is_ge((err + dm : U32), dM),
          ((err + dm : U32) - dM : U32),
          (err + dm : U32)),
        Con{P{x, y}, acc})

# One stamp: the w x w box around (x, y). The left and top sides clamp
# to the screen's edge; the right and bottom clip the way fill does.
def Draw.seg.stamp(+depth: Nat, +mid: U32, img: Image, +x: U32, +y: U32, +hw: U32, +w: U32, +color: U32) -> Image:
  Draw.fill(depth, mid, img,
    Bool.pick(U32, U32.is_ge(x, hw), (x - hw : U32), 0),
    Bool.pick(U32, U32.is_ge(y, hw), (y - hw : U32), 0),
    (x + (w - hw : U32) : U32), (y + (w - hw : U32) : U32), color)

def Draw.seg.stamps(points: List<&2, Point>, +depth: Nat, +mid: U32, img: Image, +hw: U32, +w: U32, +color: U32) -> Image:
  match points:
    case Nil{}:
      img
    case Con{p, t}:
      match p:
        case P{+x, +y}:
          Draw.seg.stamps(t, depth, mid,
            Draw.seg.stamp(depth, mid, img, x, y, hw, w, color), hw, w, color)

# One stroked segment from (x0, y0) to (x1, y1): walk the 1px line, stamp
# a w x w box on every position. Width 1 is the plain 1px line; joints
# between consecutive segments are covered by the stamps' overlap, and
# perfect diagonals come out about 0.7*w thick - axis-aligned segments
# are exact.
def Draw.seg(+x0: U32, +y0: U32, +x1: U32, +y1: U32, +width: U32, +depth: Nat, +mid: U32, img: Image, +color: U32) -> Image:
  +w = Draw.wide(x0, x1)
  +h = Draw.tall(y0, y1)
  +x_major = U32.is_ge(w, h)
  +dm = Bool.pick(U32, x_major, h, w)
  +dM = Bool.pick(U32, x_major, w, h)
  walked : List<&2, Point> = Draw.seg.walk(U32.to_nat((dM + 1 : U32)),
    x0, y0, dm, dM, x_major, U32.is_ge(x1, x0), U32.is_ge(y1, y0), 0, Nil{})
  Draw.seg.stamps(walked, depth, mid, img, U32.div(width, 2), width, color)

# A segment between two points.
def Draw.seg.edge(a: Point, b: Point, +width: U32, +depth: Nat, +mid: U32, img: Image, +color: U32) -> Image:
  match a b:
    case P{ax, ay}, P{bx, by}:
      Draw.seg(ax, ay, bx, by, width, depth, mid, img, color)

# The open path through a point list: edge after edge, no closing edge -
# the glyph strokes go through here.
def Draw.stroke.path(rest: List<&2, Point>, prev: Point, +width: U32, +depth: Nat, +mid: U32, img: Image, +color: U32) -> Image:
  match rest:
    case Nil{}:
      img
    case Con{+p, t}:
      Draw.stroke.path(t, p, width, depth, mid,
        Draw.seg.edge(prev, p, width, depth, mid, img, color), color)

# The closed outline: the open path plus the closing edge back to the
# first vertex.
def Draw.stroke.go(rest: List<&2, Point>, first: Point, prev: Point, +width: U32, +depth: Nat, +mid: U32, img: Image, +color: U32) -> Image:
  match rest:
    case Nil{}:
      Draw.seg.edge(prev, first, width, depth, mid, img, color)
    case Con{+p, t}:
      Draw.stroke.go(t, first, p, width, depth, mid,
        Draw.seg.edge(prev, p, width, depth, mid, img, color), color)

# The outline of a closed polygon, stroke width w.
def Draw.stroke(points: List<&2, Point>, +width: U32, +depth: Nat, +mid: U32, img: Image, +color: U32) -> Image:
  match points:
    case Nil{}:
      img
    case Con{+h, t}:
      Draw.stroke.go(t, h, h, width, depth, mid, img, color)

# ---- the circle as a polygon --------------------------------------------

# floor(sqrt(n)) for any U32: a binary-search bracket over 0..65535; 17
# steps halve any range. lo <= answer <= hi holds throughout.
def Draw.isqrt(fuel: Nat, +lo: U32, +hi: U32, +n: U32) -> U32:
  match fuel:
    case 0n:
      lo
    case 1n+p:
      +mid = ((lo + (hi + 1 : U32) : U32) >> 1n : U32)
      +big = U32.is_gt((mid * mid : U32), n)
      Draw.isqrt(p, Bool.pick(U32, big, lo, mid), Bool.pick(U32, big, (mid - 1 : U32), hi), n)

# The circle as a point list: four octant walks chained east -> south ->
# west -> north, sharing one accumulator, so the single reverse at the
# end puts every point in traversal order - a closed polygon of 4r
# points (r >= 1). Column dx of an octant stands isqrt(r*r - dx*dx)
# tall. There is no circle fill and no ring of separate code: filling or
# stroking a circle is Draw.poly or Draw.stroke over these points.
def Draw.circle.w4(+fuel: Nat, +cx: U32, +cy: U32, +r: U32, +dx: U32, acc: List<&2, Point>) -> List<&2, Point>:
  match fuel:
    case 0n:
      Draw.rev(&2, Point, acc, Nil{})
    case 1n+p:
      Draw.circle.w4(p, cx, cy, r, (dx + 1 : U32),
        Con{P{(cx + dx : U32),
          (cy - Draw.isqrt(17n, 0, 65535, ((r * r : U32) - (dx * dx : U32) : U32)) : U32)}, acc})

def Draw.circle.w3(+fuel: Nat, +cx: U32, +cy: U32, +r: U32, +dx: U32, acc: List<&2, Point>) -> List<&2, Point>:
  match fuel:
    case 0n:
      # r 0 would wrap r - 1 into a huge fuel; a point-circle has no
      # last side to walk
      Draw.circle.w4(U32.to_nat(Bool.pick(U32, U32.is_ge(r, 1), (r - 1 : U32), 0)),
        cx, cy, r, 1, acc)
    case 1n+p:
      Draw.circle.w3(p, cx, cy, r, (dx - 1 : U32),
        Con{P{(cx - dx : U32),
          (cy - Draw.isqrt(17n, 0, 65535, ((r * r : U32) - (dx * dx : U32) : U32)) : U32)}, acc})

def Draw.circle.w2(+fuel: Nat, +cx: U32, +cy: U32, +r: U32, +dx: U32, acc: List<&2, Point>) -> List<&2, Point>:
  match fuel:
    case 0n:
      Draw.circle.w3(U32.to_nat(r), cx, cy, r, (r - 1 : U32), acc)
    case 1n+p:
      Draw.circle.w2(p, cx, cy, r, (dx + 1 : U32),
        Con{P{(cx - dx : U32),
          (cy + Draw.isqrt(17n, 0, 65535, ((r * r : U32) - (dx * dx : U32) : U32)) : U32)}, acc})

def Draw.circle.w1(+fuel: Nat, +cx: U32, +cy: U32, +r: U32, +dx: U32, acc: List<&2, Point>) -> List<&2, Point>:
  match fuel:
    case 0n:
      Draw.circle.w2(U32.to_nat(r), cx, cy, r, 1, acc)
    case 1n+p:
      Draw.circle.w1(p, cx, cy, r, (dx - 1 : U32),
        Con{P{(cx + dx : U32),
          (cy + Draw.isqrt(17n, 0, 65535, ((r * r : U32) - (dx * dx : U32) : U32)) : U32)}, acc})

# The circle of radius r around (cx, cy), as a polygon.
def Draw.circle.points(+cx: U32, +cy: U32, +r: U32) -> List<&2, Point>:
  Draw.circle.w1(U32.to_nat((r + 1 : U32)), cx, cy, r, r, Nil{})

# ---- polygon fill -------------------------------------------------------

# The crossing itself, branched by match: the division runs only in the
# True case, where dy > 0 is guaranteed (horizontal edges never cross).
def Draw.xing.cross(crosses: Bool, +up: Bool, +xlo: U32, +num: U32, +dy: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match crosses:
    case False{}:
      acc
    case True{}:
      Con{Bool.pick(U32, up,
        (xlo + U32.div(num, dy) : U32),
        (xlo - U32.div(num, dy) : U32)), acc}

# The x where the edge a-b crosses scanline y, prepended when it does.
# Slanted edges answer on the half-open span [ylo, yhi) - a shoulder row
# sees one crossing per side, not two - plus one addition: an edge that
# bottoms out on the polygon's last row hi crosses there too, so a
# V-bottom paints its tip. Horizontal edges never cross (dy 0, which
# also guards the division); Draw.flats paints their runs outright. All
# arithmetic before the match is safe to evaluate eagerly (wraps are
# harmless); the division is guarded by the match inside
# Draw.xing.cross.
def Draw.xing(a: Point, b: Point, +y: U32, +hi: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match a b:
    case P{+ax, +ay}, P{+bx, +by}:
      +ylo = Bool.pick(U32, U32.is_lt(ay, by), ay, by)
      +yhi = Bool.pick(U32, U32.is_lt(ay, by), by, ay)
      +xlo = Bool.pick(U32, U32.is_lt(ay, by), ax, bx)
      +xhi = Bool.pick(U32, U32.is_lt(ay, by), bx, ax)
      +dy = (yhi - ylo : U32)
      +up = U32.is_ge(xhi, xlo)
      +dx = Bool.pick(U32, up, (xhi - xlo : U32), (xlo - xhi : U32))
      Draw.xing.cross((U32.is_gt(dy, 0) && U32.is_ge(y, ylo)
        && (U32.is_lt(y, yhi) || U32.is_eq(yhi, hi))),
        up, xlo, U32.mul((y - ylo : U32), dx), dy, acc)

# Every edge's crossing of scanline y, in vertex order (closing edge
# included).
def Draw.xings(rest: List<&2, Point>, first: Point, prev: Point, +y: U32, +hi: U32, +acc: List<&2, U32>) -> List<&2, U32>:
  match rest:
    case Nil{}:
      Draw.xing(prev, first, y, hi, acc)
    case Con{+p, t}:
      Draw.xings(t, first, p, y, hi, Draw.xing(prev, p, y, hi, acc))

def Draw.sorted.insert(+xs: List<&2, U32>, +v: U32) -> List<&2, U32>:
  match xs:
    case Nil{}:
      Con{v, Nil{}}
    case Con{h, t}:
      Bool.pick(List<&2, U32>, U32.is_gt(h, v), Con{v, xs}, Con{h, Draw.sorted.insert(t, v)})

def Draw.sort(xs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}:
      acc
    case Con{h, t}:
      Draw.sort(t, Draw.sorted.insert(acc, h))

# Fills each sorted pair of crossings on row y (the even-odd rule); an odd
# tail crossing is ignored.
def Draw.spans(xs: List<&2, U32>, +depth: Nat, +mid: U32, +img: Image, +y: U32, +color: U32) -> Image:
  match xs:
    case Nil{}:
      img
    case Con{a, Con{b, t}}:
      Draw.spans(t, depth, mid, Draw.fill(depth, mid, img, a, y, (b + 1 : U32), (y + 1 : U32), color), y, color)
    case Con{a, Nil{}}:
      img

# The horizontal edges of the point list, painted outright: a horizontal
# edge never crosses a scanline, so the shelf it traces - the flat top
# and bottom of a shape, or a rasterized circle's quantized side runs -
# would be invisible to the crossings below.
def Draw.flat(horiz: Bool, +ax: U32, +ay: U32, +bx: U32, +by: U32, +depth: Nat, +mid: U32, +img: Image, +color: U32) -> Image:
  match horiz:
    case True{}:
      Draw.fill(depth, mid, img,
        Bool.pick(U32, U32.is_lt(ax, bx), ax, bx),
        ay,
        (Bool.pick(U32, U32.is_lt(ax, bx), bx, ax) + 1 : U32),
        (ay + 1 : U32), color)
    case False{}:
      img

def Draw.flat.edge(a: Point, b: Point, +depth: Nat, +mid: U32, +img: Image, +color: U32) -> Image:
  match a b:
    case P{ax, +ay}, P{bx, +by}:
      Draw.flat(U32.is_eq(ay, by), ax, ay, bx, by, depth, mid, img, color)

def Draw.flats(rest: List<&2, Point>, first: Point, prev: Point, +depth: Nat, +mid: U32, +img: Image, +color: U32) -> Image:
  match rest:
    case Nil{}:
      Draw.flat.edge(prev, first, depth, mid, img, color)
    case Con{+p, t}:
      Draw.flats(t, first, p, depth, mid, Draw.flat.edge(prev, p, depth, mid, img, color), color)

def Draw.poly.rows(fuel: Nat, +points: List<&2, Point>, +first: Point, +depth: Nat, +mid: U32, +img: Image, +y: U32, +hi: U32, +color: U32) -> Image:
  match fuel:
    case 0n:
      img
    case 1n+p:
      crossed : List<&2, U32> = Draw.xings(points, first, first, y, hi, Nil{})
      sorted : List<&2, U32> = Draw.sort(crossed, Nil{})
      painted : Image = Draw.spans(sorted, depth, mid, img, y, color)
      Draw.poly.rows(p, points, first, depth, mid, painted, (y + 1 : U32), hi, color)

def Draw.miny(points: List<&2, Point>, +cur: U32) -> U32:
  match points:
    case Nil{}:
      cur
    case Con{p, t}:
      match p:
        case P{px, +py}:
          Draw.miny(t, Bool.pick(U32, U32.is_lt(py, cur), py, cur))

def Draw.maxy(points: List<&2, Point>, +cur: U32) -> U32:
  match points:
    case Nil{}:
      cur
    case Con{p, t}:
      match p:
        case P{px, +py}:
          Draw.maxy(t, Bool.pick(U32, U32.is_gt(py, cur), py, cur))

# Even-odd fill of an arbitrary polygon (concave and self-intersecting
# included): the horizontal edges paint their runs first, then per
# scanline the slanted edges' crossings are sorted and filled in pairs.
def Draw.poly(+points: List<&2, Point>, +depth: Nat, +mid: U32, img: Image, +color: U32) -> Image:
  match points:
    case Nil{}:
      img
    case Con{+h, t}:
      match h:
        case P{+hx, +hy}:
          +lo = Draw.miny(points, hy)
          +hi = Draw.maxy(points, hy)
          filled : Image = Draw.flats(t, h, h, depth, mid, img, color)
          Draw.poly.rows(U32.to_nat(((hi - lo : U32) + 1 : U32)), points, h, depth, mid, filled, lo, hi, color)

# ---- the stroke-segment font --------------------------------------------

# Each glyph is a few strokes; each stroke is an open path of points on
# a 5x7 grid (x 0..4, y 0..6, y down), so a dot is a zero-length stroke.
# Unknown characters draw nothing. Every stroke goes through the same
# stamping machinery, so the text width weighs the glyphs.
def Draw.glyph(c: Char) -> List<&2, List<&2, Point>>:
  match c:
    case 'A':
      [[P{0, 6}, P{0, 2}, P{2, 0}, P{4, 2}, P{4, 6}],
       [P{0, 3}, P{4, 3}]]
    case 'B':
      [[P{0, 0}, P{0, 6}],
       [P{0, 0}, P{3, 0}, P{4, 1}, P{4, 2}, P{3, 3}, P{0, 3}],
       [P{0, 3}, P{3, 3}, P{4, 4}, P{4, 5}, P{3, 6}, P{0, 6}]]
    case 'C':
      [[P{4, 1}, P{3, 0}, P{1, 0}, P{0, 1}, P{0, 5}, P{1, 6}, P{3, 6}, P{4, 5}]]
    case 'D':
      [[P{0, 0}, P{0, 6}],
       [P{0, 0}, P{2, 0}, P{3, 1}, P{4, 2}, P{4, 4}, P{3, 5}, P{2, 6}, P{0, 6}]]
    case 'E':
      [[P{4, 0}, P{0, 0}, P{0, 6}, P{4, 6}],
       [P{0, 3}, P{3, 3}]]
    case 'F':
      [[P{4, 0}, P{0, 0}, P{0, 6}],
       [P{0, 3}, P{3, 3}]]
    case 'G':
      [[P{4, 1}, P{3, 0}, P{1, 0}, P{0, 1}, P{0, 5}, P{1, 6}, P{3, 6}, P{4, 5}, P{4, 3}, P{2, 3}]]
    case 'H':
      [[P{0, 0}, P{0, 6}],
       [P{4, 0}, P{4, 6}],
       [P{0, 3}, P{4, 3}]]
    case 'I':
      [[P{0, 0}, P{4, 0}],
       [P{2, 0}, P{2, 6}],
       [P{0, 6}, P{4, 6}]]
    case 'J':
      [[P{4, 0}, P{4, 5}, P{3, 6}, P{1, 6}, P{0, 5}]]
    case 'K':
      [[P{0, 0}, P{0, 6}],
       [P{4, 0}, P{0, 3}, P{4, 6}]]
    case 'L':
      [[P{0, 0}, P{0, 6}, P{4, 6}]]
    case 'M':
      [[P{0, 6}, P{0, 0}, P{2, 2}, P{4, 0}, P{4, 6}]]
    case 'N':
      [[P{0, 6}, P{0, 0}, P{4, 6}, P{4, 0}]]
    case 'O':
      [[P{1, 0}, P{3, 0}, P{4, 1}, P{4, 5}, P{3, 6}, P{1, 6}, P{0, 5}, P{0, 1}, P{1, 0}]]
    case 'P':
      [[P{0, 6}, P{0, 0}, P{3, 0}, P{4, 1}, P{4, 2}, P{3, 3}, P{0, 3}]]
    case 'Q':
      [[P{1, 0}, P{3, 0}, P{4, 1}, P{4, 5}, P{3, 6}, P{1, 6}, P{0, 5}, P{0, 1}, P{1, 0}],
       [P{2, 4}, P{4, 6}]]
    case 'R':
      [[P{0, 6}, P{0, 0}, P{3, 0}, P{4, 1}, P{4, 2}, P{3, 3}, P{0, 3}],
       [P{1, 3}, P{4, 6}]]
    case 'S':
      [[P{4, 1}, P{3, 0}, P{1, 0}, P{0, 1}, P{0, 2}, P{1, 3}, P{3, 3}, P{4, 4}, P{4, 5}, P{3, 6}, P{1, 6}, P{0, 5}]]
    case 'T':
      [[P{0, 0}, P{4, 0}],
       [P{2, 0}, P{2, 6}]]
    case 'U':
      [[P{0, 0}, P{0, 5}, P{1, 6}, P{3, 6}, P{4, 5}, P{4, 0}]]
    case 'V':
      [[P{0, 0}, P{2, 6}, P{4, 0}]]
    case 'W':
      [[P{0, 0}, P{0, 6}, P{2, 4}, P{4, 6}, P{4, 0}]]
    case 'X':
      [[P{0, 0}, P{4, 6}],
       [P{4, 0}, P{0, 6}]]
    case 'Y':
      [[P{0, 0}, P{2, 3}, P{4, 0}],
       [P{2, 3}, P{2, 6}]]
    case 'Z':
      [[P{0, 0}, P{4, 0}, P{0, 6}, P{4, 6}]]
    case '0':
      [[P{1, 0}, P{3, 0}, P{4, 1}, P{4, 5}, P{3, 6}, P{1, 6}, P{0, 5}, P{0, 1}, P{1, 0}],
       [P{4, 1}, P{0, 5}]]
    case '1':
      [[P{0, 1}, P{1, 0}, P{2, 0}, P{2, 6}],
       [P{0, 6}, P{4, 6}]]
    case '2':
      [[P{0, 1}, P{1, 0}, P{3, 0}, P{4, 1}, P{4, 2}, P{0, 6}, P{4, 6}]]
    case '3':
      [[P{0, 0}, P{4, 0}],
       [P{4, 0}, P{2, 3}, P{4, 6}, P{0, 6}]]
    case '4':
      [[P{3, 6}, P{3, 0}, P{0, 4}, P{4, 4}]]
    case '5':
      [[P{4, 0}, P{0, 0}, P{0, 3}, P{3, 3}, P{4, 4}, P{4, 5}, P{3, 6}, P{1, 6}, P{0, 5}]]
    case '6':
      [[P{4, 1}, P{3, 0}, P{1, 0}, P{0, 1}, P{0, 5}, P{1, 6}, P{3, 6}, P{4, 5}, P{4, 4}, P{3, 3}, P{0, 3}]]
    case '7':
      [[P{0, 0}, P{4, 0}, P{1, 6}]]
    case '8':
      [[P{1, 0}, P{3, 0}, P{4, 1}, P{4, 2}, P{3, 3}, P{1, 3}, P{0, 2}, P{0, 1}, P{1, 0}],
       [P{1, 3}, P{3, 3}, P{4, 4}, P{4, 5}, P{3, 6}, P{1, 6}, P{0, 5}, P{0, 4}, P{1, 3}]]
    case '9':
      [[P{0, 5}, P{1, 6}, P{3, 6}, P{4, 5}, P{4, 1}, P{3, 0}, P{1, 0}, P{0, 1}, P{0, 2}, P{1, 3}, P{4, 3}]]
    case ' ':
      Nil{}
    case '!':
      [[P{1, 0}, P{1, 4}],
       [P{1, 6}, P{1, 6}]]
    case '?':
      [[P{0, 1}, P{1, 0}, P{3, 0}, P{4, 1}, P{4, 2}, P{2, 4}, P{2, 5}],
       [P{2, 6}, P{2, 6}]]
    case '.':
      [[P{2, 6}, P{2, 6}]]
    case ',':
      [[P{2, 5}, P{1, 6}]]
    case '-':
      [[P{0, 3}, P{4, 3}]]
    case '+':
      [[P{0, 3}, P{4, 3}],
       [P{2, 1}, P{2, 5}]]
    case '/':
      [[P{4, 0}, P{0, 6}]]
    case ':':
      [[P{2, 1}, P{2, 1}],
       [P{2, 4}, P{2, 4}]]
    case '=':
      [[P{0, 2}, P{4, 2}],
       [P{0, 4}, P{4, 4}]]
    case '(':
      [[P{3, 0}, P{2, 1}, P{2, 5}, P{3, 6}]]
    case ')':
      [[P{1, 0}, P{2, 1}, P{2, 5}, P{1, 6}]]
    case _:
      Nil{}

# A point list moved to the pen and scaled. The list comes out reversed;
# open paths paint the same either way.
def Draw.at(points: List<&2, Point>, +ox: U32, +oy: U32, +scale: U32, acc: List<&2, Point>) -> List<&2, Point>:
  match points:
    case Nil{}:
      Draw.rev(&2, Point, acc, Nil{})
    case Con{p, t}:
      match p:
        case P{+x, +y}:
          Draw.at(t, ox, oy, scale,
            Con{P{(ox + (x * scale : U32) : U32), (oy + (y * scale : U32) : U32)}, acc})

# One stroke of one glyph: the first point placed at the pen, the rest an
# ordinary open path.
def Draw.stroke.at(stroke: List<&2, Point>, +ox: U32, +oy: U32, +scale: U32, +width: U32, +depth: Nat, +mid: U32, img: Image, +color: U32) -> Image:
  match stroke:
    case Nil{}:
      img
    case Con{h, t}:
      match h:
        case P{hx, hy}:
          Draw.stroke.path(Draw.at(t, ox, oy, scale, Nil{}),
            P{(ox + (hx * scale : U32) : U32), (oy + (hy * scale : U32) : U32)},
            width, depth, mid, img, color)

# One glyph: stroke after stroke.
def Draw.glyph.go(strokes: List<&2, List<&2, Point>>, +width: U32, +depth: Nat, +mid: U32, img: Image, +ox: U32, +oy: U32, +scale: U32, +color: U32) -> Image:
  match strokes:
    case Nil{}:
      img
    case Con{s, t}:
      Draw.glyph.go(t, width, depth, mid,
        Draw.stroke.at(s, ox, oy, scale, width, depth, mid, img, color),
        ox, oy, scale, color)

# A string in the stroke-segment font; the pen advances 6*scale per
# glyph.
def Draw.text(s: String, +width: U32, +depth: Nat, +mid: U32, img: Image, +x: U32, +y: U32, +scale: U32, +color: U32) -> Image:
  match s:
    case SNil{}:
      img
    case SCon{h, t}:
      Draw.text(t, width, depth, mid,
        Draw.glyph.go(Draw.glyph(h), width, depth, mid, img, x, y, scale, color),
        (x + (6 * scale : U32) : U32), y, scale, color)

# ---- reading rows back out (tests, image export) ------------------------

# The path of one row: one Bool per level, True = top half. y is the row
# index; mid is the half width of the current (sub)square.
def Draw.path(depth: Nat, +y: U32, +mid: U32) -> List<&2, Bool>:
  match depth:
    case 0n:
      Nil{}
    case 1n+p:
      Con{Bool.pick(Bool, U32.is_lt(y, mid), True{}, False{}),
        Draw.path(p, Bool.pick(U32, U32.is_lt(y, mid), y, (y - mid : U32)), (mid >> 1n : U32))}

def Draw.replicate(n: Nat, +c: U32) -> List<&2, U32>:
  match n:
    case 0n:
      Nil{}
    case 1n+p:
      Con{c, Draw.replicate(p, c)}

# The colors of row y, left to right. count is the pixel width of the node
# being read (the screen width at the top call).
def Draw.row(+path: List<&2, Bool>, img: Image, +count: Nat) -> List<&2, U32>:
  match path img:
    case Nil{}, Pix{+c}:
      Draw.replicate(count, c)
    case Nil{}, Qua{a, b, c, d}:
      Nil{}
    case Con{True{}, t}, Qua{tl, tr, bl, br}:
      List.append(&2, U32,
        Draw.row(t, tl, Nat.div(count, 2n)),
        Draw.row(t, tr, Nat.div(count, 2n)))
    case Con{False{}, t}, Qua{tl, tr, bl, br}:
      List.append(&2, U32,
        Draw.row(t, bl, Nat.div(count, 2n)),
        Draw.row(t, br, Nat.div(count, 2n)))
    case Con{True{}, t}, Pix{+c}:
      List.append(&2, U32,
        Draw.row(t, Pix{c}, Nat.div(count, 2n)),
        Draw.row(t, Pix{c}, Nat.div(count, 2n)))
    case Con{False{}, t}, Pix{+c}:
      List.append(&2, U32,
        Draw.row(t, Pix{c}, Nat.div(count, 2n)),
        Draw.row(t, Pix{c}, Nat.div(count, 2n)))

# ---- counting (the image as a number) ---------------------------------------

# Count the pixels painted exactly `want`: a Pix node counts its whole
# square at once - area is the pixel count of the square the node covers,
# a quarter of it per child - so the walk visits nodes, not pixels, and a
# pruned tree is cheap to measure. fuel is the depth left; a Qua deeper
# than fuel would be malformed and counts nothing. Pair (fuel, area) the
# way the drawing calls pair (depth, mid): a 256x256 screen is (8n, 65536).
def Draw.count(+fuel: Nat, +area: U32, img: Image, +want: U32) -> U32:
  match fuel img:
    case _, Pix{c}:
      Bool.pick(U32, U32.is_eq(c, want), area, 0)
    case 0n, Qua{_, _, _, _}:
      0
    case 1n+p, Qua{tl, tr, bl, br}:
      ((Draw.count(p, (area >> 2n : U32), tl, want)
        + Draw.count(p, (area >> 2n : U32), tr, want) : U32)
        + (Draw.count(p, (area >> 2n : U32), bl, want)
          + Draw.count(p, (area >> 2n : U32), br, want) : U32) : U32)

# ---- PPM (P6) export --------------------------------------------------------

def Draw.red(+c: U32) -> U32:
  ((c >> 16n : U32) .&. 255 : U32)

def Draw.green(+c: U32) -> U32:
  ((c >> 8n : U32) .&. 255 : U32)

def Draw.blue(+c: U32) -> U32:
  (c .&. 255 : U32)

# One row of colors to PPM bytes, R G B per pixel. Prepends blue-first in
# reverse byte order (blue, green, red) and reverses once at the end, so
# pixels come out in order and each pixel's bytes land as R, G, B.
def Draw.row.bytes(colors: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match colors:
    case Nil{}:
      Draw.rev(&2, U32, acc, Nil{})
    case Con{+c, t}:
      Draw.row.bytes(t, Con{Draw.blue(c), Con{Draw.green(c), Con{Draw.red(c), acc}}})
