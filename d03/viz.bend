import Base

import ./run.bend as R
import ../draw/draw.bend as D
import ../lib/grid.bend as grid
import ../helpers.bend as H

# The day 3 answer as two contact sheets, one per part: one panel per
# span, in the walk's own span-major order. A panel is the whole board
# with its trees dimmed, the squares of that one span ringed - their
# four corner trees marked - in the span's single hue (the golden angle
# steps the hue, so spans next to each other land far apart on the
# wheel), and captioned "S<span> N<count>", the span in its own color:
# every panel is the legend of its own hue, and the counts across a
# sheet sum to that part's answer. One span per panel is what keeps the
# picture readable at any size - the real input's part 2 walk finds
# 1115 squares, but no single panel holds more than a few dozen rings.
#
# The canvas scales to the map: cells grow on the small sample maps (a
# 7x7 sample gets 20-pixel cells, not a 35-pixel stamp) and stay at
# 2-3 pixels on the 141x141 real map. The canvas rounds up to a power
# of two for the quadtree; the export crops back to the panel grid.
#
#   bend d03/viz.bend                        # the real map -> d03/viz1.ppm, d03/viz2.ppm
#   bend d03/viz.bend d03/sample196_p2.txt   # any other map
#   sips -s format png d03/viz1.ppm --out d03/viz1.png
#   sips -s format png d03/viz2.ppm --out d03/viz2.png

# The square as found: the top corner's cell and the legs.
type Sq is Data:
  Sq{x: U32, y: U32, dx: U32, dy: U32}

# ---- the bag: the part 2 walk, collecting instead of counting ---------------
#
# Mirrors run.bend's spans/legs/rows/row walks; the running count becomes
# a bag, and a hit conses its Sq instead of adding one. The bag comes out
# back to front, so one reverse puts it in the walk's order - which is
# span-major: every square of span s precedes every square of span s+1.

def collect.keep(hit: Bool, a: Array<U32>, sq: Sq, bag: List<&2, Sq>) -> Array<U32> & List<&2, Sq>:
  # a hit joins the bag
  match hit:
    case True{}:
      (a, Con{sq, bag})
    case False{}:
      (a, bag)

def collect.hit(av: Array<U32> & U32, sq: Sq, bag: List<&2, Sq>) -> Array<U32> & List<&2, Sq>:
  # the four corner flags summed: a 4 bags the square
  match av:
    case (a, sum):
      collect.keep(U32.is_eq(sum, 4), a, sq, bag)

def row.collect(fuel: Nat, av: Array<U32> & List<&2, Sq>, +o2: U32, +o3: U32, +i0: U32, +x: U32, +y: U32, +dx: U32, +dy: U32) -> Array<U32> & List<&2, Sq>:
  # one row of candidates: a hit bags the square anchored at (x, y)
  match fuel av:
    case 0n, done:
      done
    case 1n+p, (a, bag):
      row.collect(p, collect.hit(R.corners.sum(R.corners.of(i0, o2, o3), (a, 0)),
        Sq{x, y, dx, dy}, bag), o2, o3, (i0 + 1 : U32), (x + 1 : U32), y, dx, dy)

def rows.collect(fuel: Nat, av: Array<U32> & List<&2, Sq>, +width: U32, +o2: U32, +o3: U32, +base: U32, +y: U32, +dy: U32, +dx: U32, +rowfuel: Nat) -> Array<U32> & List<&2, Sq>:
  # every row: the row walk one base (a row start, nudged right by dy)
  # further down
  match fuel av:
    case 0n, done:
      done
    case 1n+p, (a, bag):
      rows.collect(p, row.collect(rowfuel, (a, bag), o2, o3, base, dy, y, dx, dy),
        width, o2, o3, (base + width : U32), (y + 1 : U32), dy, dx, rowfuel)

def legs.collect(fuel: Nat, av: Array<U32> & List<&2, Sq>, +width: U32, +height: U32, +s: U32, +dx: U32) -> Array<U32> & List<&2, Sq>:
  # the orientations of span s: the legs (dx, s - dx), each with its two
  # corner offsets o2 and o3 - run.bend's own algebra
  match fuel av:
    case 0n, done:
      done
    case 1n+p, (a, bag):
      +dy : U32 = (s - dx : U32)
      legs.collect(p, rows.collect(U32.to_nat((height - s : U32)), (a, bag), width,
        ((dy * width : U32) + dx : U32), ((dx * width : U32) - dy : U32), dy, 0, dy, dx,
        U32.to_nat((width - s : U32))), width, height, s, (dx + 1 : U32))

def spans.collect(fuel: Nat, av: Array<U32> & List<&2, Sq>, +width: U32, +height: U32, +s: U32) -> Array<U32> & List<&2, Sq>:
  # every span from 1 up, every orientation of it
  match fuel av:
    case 0n, done:
      done
    case 1n+p, (a, bag):
      spans.collect(p, legs.collect(U32.to_nat(s), (a, bag), width, height, s, 1),
        width, height, (s + 1 : U32))

def axis.spans.collect(fuel: Nat, av: Array<U32> & List<&2, Sq>, +width: U32, +height: U32, +s: U32) -> Array<U32> & List<&2, Sq>:
  # part 1's walk: one orientation per span, the (s, 0) leg alone
  match fuel av:
    case 0n, done:
      done
    case 1n+p, (a, bag):
      axis.spans.collect(p, legs.collect(1n, (a, bag), width, height, s, s),
        width, height, (s + 1 : U32))

def bag.start(av: Array<U32> & U32) -> Array<U32> & List<&2, Sq>:
  # the filled map beside an empty bag
  match av:
    case (a, count):
      (a, Nil{})

def bag.of(av: Array<U32> & List<&2, Sq>) -> List<&2, Sq>:
  # the bag in the walk's order
  match av:
    case (a, bag):
      List.reverse(&2, Sq, bag)

def squares.bag(depth: Nat, s: String, +width: U32, +height: U32) -> List<&2, Sq>:
  # every square of the map, in the order the part 2 answer counts them
  bag.of(spans.collect(U32.to_nat((U32.min(width, height) - 1 : U32)),
    bag.start(R.map.fill(s, [0 : U32^depth], 0)), width, height, 1))

def aligned.bag(depth: Nat, s: String, +width: U32, +height: U32) -> List<&2, Sq>:
  # every grid-aligned square, in the order the part 1 answer counts them
  bag.of(axis.spans.collect(U32.to_nat((U32.min(width, height) - 1 : U32)),
    bag.start(R.map.fill(s, [0 : U32^depth], 0)), width, height, 1))

# ---- one color per span ------------------------------------------------------

def hue.pick(sector: U32, t: U32) -> U32:
  # the six 60-degree sectors of the wheel, full saturation: t is the
  # sector's rising edge, scaled to 255
  match sector:
    case 0:
      D.Draw.rgb(255, t, 0)
    case 1:
      D.Draw.rgb((255 - t : U32), 255, 0)
    case 2:
      D.Draw.rgb(0, 255, t)
    case 3:
      D.Draw.rgb(0, (255 - t : U32), 255)
    case 4:
      D.Draw.rgb(t, 0, 255)
    case _:
      D.Draw.rgb(255, 0, (255 - t : U32))

def hue.rgb(+h: U32) -> U32:
  # the hue h in degrees as a packed color
  +t : U32 = U32.div((U32.mod(h, 60) * 255 : U32), 60)
  hue.pick(U32.div(h, 60), t)

def span.color(+s: U32) -> U32:
  # one color per span: the golden angle steps the hue, so spans next to
  # each other land far apart on the wheel
  hue.rgb(U32.mod((s * 137 : U32), 360))

def span.of(sq: Sq) -> U32:
  # the square's span: the sum of its legs
  match sq:
    case Sq{x, y, +dx, +dy}:
      (dx + dy : U32)

def panels.count(bag: List<&2, Sq>, +prev: U32, +n: U32) -> U32:
  # how many distinct spans the bag holds: one panel per span
  match bag:
    case Nil{}:
      n
    case Con{+sq, t}:
      +s : U32 = span.of(sq)
      +bump : U32 = (1 - Bool.to_u32(U32.is_eq(s, prev)) : U32)
      panels.count(t, s, (n + bump : U32))

# ---- the bag cut at its span boundaries ---------------------------------------
#
# The bag is span-major, so the groups are its maximal runs of one span.
# The partition is one recursive walk in depth.step's shape: the two
# verdicts - does this square continue the open group, is there a group
# open at all - travel as scrutinee parameters, computed by the caller
# from the pattern-bound square ahead, so every branch is a match case
# and no helper cycle exists. The group being built is kept reversed;
# one List.reverse closes it into the walk's order.

type Grp is Data:
  Grp{span: U32, sqs: List<&2, Sq>}

def groups.of(bag: List<&2, Sq>, same: Bool, filled: Bool, +sq: Sq, acc: List<&2, Grp>, cur: List<&2, Sq>, +prev: U32, +count: U32) -> List<&2, Grp>:
  # sq is the square the verdicts are about, not yet in cur; bag is the
  # rest. same: sq continues the open group. filled: a group is open
  match bag same filled:
    # the walk ends on sq: it closes whatever it joins
    case Nil{}, True{}, _:
      Con{Grp{prev, List.reverse(&2, Sq, Con{sq, cur})}, acc}
    case Nil{}, False{}, True{}:
      # two groups close at once: the open one, then the last square's
      # own - the accumulator is newest-first, the square's group is the
      # newer, so it conses on top
      Con{Grp{span.of(sq), Con{sq, Nil{}}}, Con{Grp{prev, List.reverse(&2, Sq, cur)}, acc}}
    case Nil{}, False{}, False{}:
      Con{Grp{span.of(sq), Con{sq, Nil{}}}, acc}
    # the walk continues: sq settles, the verdicts move to the next
    case Con{+nxt, rest}, True{}, _:
      groups.of(rest, U32.is_eq(span.of(nxt), prev), True{}, nxt, acc, Con{sq, cur}, prev, (count + 1 : U32))
    case Con{+nxt, rest}, False{}, True{}:
      groups.of(rest, U32.is_eq(span.of(nxt), span.of(sq)), True{}, nxt,
        Con{Grp{prev, List.reverse(&2, Sq, cur)}, acc}, Con{sq, Nil{}}, span.of(sq), 1)
    case Con{+nxt, rest}, False{}, False{}:
      groups.of(rest, U32.is_eq(span.of(nxt), span.of(sq)), True{}, nxt,
        acc, Con{sq, Nil{}}, span.of(sq), 1)

def groups(bag: List<&2, Sq>) -> List<&2, Grp>:
  # one Grp per span, squares in the walk's order, groups in span order.
  # The first square's span is never 0, so its verdicts are known
  match bag:
    case Nil{}:
      Nil{}
    case Con{sq, t}:
      List.reverse(&2, Grp, groups.of(t, False{}, False{}, sq, Nil{}, Nil{}, 0, 0))

# ---- the picture ---------------------------------------------------------------

def ring.width(+scale: U32) -> U32:
  # rings thicken with the cells, clamped to stay delicate
  U32.max(1, U32.min(4, U32.div(scale, 8)))

def cell.fill(img: Image, +ox: U32, +oy: U32, +cx: U32, +cy: U32, +scale: U32, +depth: Nat, +mid: U32, +col: U32) -> Image:
  # one cell's scale x scale block, at the board origin
  +x0 : U32 = (ox + (cx * scale : U32) : U32)
  +y0 : U32 = (oy + (cy * scale : U32) : U32)
  D.Draw.fill(depth, mid, img, x0, y0, (x0 + scale : U32), (y0 + scale : U32), col)

def paint.hashes(s: String, img: Image, +ox: U32, +oy: U32, +x: U32, +y: U32, +scale: U32, +depth: Nat, +mid: U32) -> Image:
  # the board at (ox, oy): every hash plants its dim scale x scale block
  # on the panel's ground
  match s:
    case SNil{}:
      img
    case SCon{h, t}:
      match h:
        case '\n':
          paint.hashes(t, img, ox, oy, 0, (y + 1 : U32), scale, depth, mid)
        case '#':
          paint.hashes(t, cell.fill(img, ox, oy, x, y, scale, depth, mid, D.Draw.rgb(95, 105, 122)),
            ox, oy, (x + 1 : U32), y, scale, depth, mid)
        case _:
          paint.hashes(t, img, ox, oy, (x + 1 : U32), y, scale, depth, mid)

def board.x(+col: U32, +P: U32, +width: U32, +scale: U32) -> U32:
  # the board's left edge in its panel: centered
  +side : U32 = (width * scale : U32)
  ((col * P : U32) + U32.div((P - side : U32), 2) : U32)

def board.y(+rowc: U32, +P: U32) -> U32:
  # the board's top edge: below the caption strip
  ((rowc * P : U32) + 24 : U32)

def paint.panel(s: String, img: Image, +col: U32, +rowc: U32, +P: U32, +scale: U32, +depth: Nat, +mid: U32, +width: U32) -> Image:
  # a panel opens: its own square of slightly lighter page (2 pixels shy
  # of the grid cell, a gutter between neighbors), then the board's
  # trees planted dim - the squares' corners and rings go on after
  +px : U32 = (col * P : U32)
  +py : U32 = (rowc * P : U32)
  +bg : Image = D.Draw.fill(depth, mid, img, px, py, ((px + P : U32) - 2 : U32),
    ((py + P : U32) - 2 : U32), D.Draw.rgb(23, 30, 41))
  paint.hashes(s, bg, board.x(col, P, width, scale), board.y(rowc, P), 0, 0, scale, depth, mid)

def ring.and.corners(sq: Sq, img: Image, +ox: U32, +oy: U32, +scale: U32, +depth: Nat, +mid: U32, +col: U32) -> Image:
  # one square on its panel: the four corner trees marked in the span's
  # hue, then the ring through their centers, on top - run.bend's own
  # corner order P, P+v, P+v', P+v+v'
  match sq:
    case Sq{+x, +y, +dx, +dy}:
      +c : U32 = U32.div((scale - 1 : U32), 2)
      +w : U32 = ring.width(scale)
      +i1 : Image = cell.fill(img, ox, oy, x, y, scale, depth, mid, col)
      +i2 : Image = cell.fill(i1, ox, oy, (x + dx : U32), (y + dy : U32), scale, depth, mid, col)
      +i3 : Image = cell.fill(i2, ox, oy, (x - dy : U32), (y + dx : U32), scale, depth, mid, col)
      +i4 : Image = cell.fill(i3, ox, oy, ((x + dx : U32) - dy : U32), ((y + dy : U32) + dx : U32), scale, depth, mid, col)
      +ax : U32 = (ox + ((x * scale : U32) + c : U32) : U32)
      +ay : U32 = (oy + ((y * scale : U32) + c : U32) : U32)
      bx : U32 = (ox + (((x + dx : U32) * scale : U32) + c : U32) : U32)
      by : U32 = (oy + (((y + dy : U32) * scale : U32) + c : U32) : U32)
      +cx : U32 = (ox + ((((x + dx : U32) - dy : U32) * scale : U32) + c : U32) : U32)
      +cy : U32 = (oy + ((((y + dy : U32) + dx : U32) * scale : U32) + c : U32) : U32)
      dxp : U32 = (ox + (((x - dy : U32) * scale : U32) + c : U32) : U32)
      dyp : U32 = (oy + (((y + dx : U32) * scale : U32) + c : U32) : U32)
      D.Draw.stroke(Con{D.P{ax, ay}, Con{D.P{bx, by},
        Con{D.P{cx, cy}, Con{D.P{dxp, dyp}, Nil{}}}}}, w, depth, mid, i4, col)

def paint.squares(sqs: List<&2, Sq>, img: Image, +ox: U32, +oy: U32, +scale: U32, +depth: Nat, +mid: U32, +col: U32) -> Image:
  # one panel's squares, one after another in the walk's order
  match sqs:
    case Nil{}:
      img
    case Con{sq, t}:
      paint.squares(t, ring.and.corners(sq, img, ox, oy, scale, depth, mid, col),
        ox, oy, scale, depth, mid, col)

def caption.paint(img: Image, +span: U32, +count: U32, +px: U32, +py: U32, +depth: Nat, +mid: U32) -> Image:
  # the panel's own legend: the span in its hue, the count in white
  +st : String = "S" ++ U32.show(span)
  +nx : U32 = (px + (8 + (12 * U32.from_nat(String.length(st)) : U32) : U32) : U32)
  +tag : Image = D.Draw.text(st, 2, depth, mid, img, (px + 8 : U32), (py + 5 : U32), 2, span.color(span))
  D.Draw.text((" N" ++ U32.show(count)), 2, depth, mid, tag, nx, (py + 5 : U32), 2, D.Draw.rgb(235, 238, 245))

def paint.groups(grps: List<&2, Grp>, img: Image, +cols: U32, +P: U32, +scale: U32, +depth: Nat, +mid: U32, +col: U32, +rowc: U32, +s: String, +width: U32) -> Image:
  # one group per panel, in span order: the panel opens, its squares go
  # on in their one hue, the caption lands last, and the grid advances
  match grps:
    case Nil{}:
      img
    case Con{+g, t}:
      match g:
        case Grp{+span, sqs}:
          +px : U32 = (col * P : U32)
          +py : U32 = (rowc * P : U32)
          +open : Image = paint.panel(s, img, col, rowc, P, scale, depth, mid, width)
          +rung : Image = paint.squares(sqs, open, board.x(col, P, width, scale), board.y(rowc, P),
            scale, depth, mid, span.color(span))
          +cap : Image = caption.paint(rung, span, U32.from_nat(List.length(&2, Sq, sqs)), px, py, depth, mid)
          +wrap : Bool = U32.is_eq((col + 1 : U32), cols)
          +ncol : U32 = Bool.pick(U32, wrap, 0, (col + 1 : U32))
          +nrow : U32 = Bool.pick(U32, wrap, (rowc + 1 : U32), rowc)
          paint.groups(t, cap, cols, P, scale, depth, mid, ncol, nrow, s, width)

def half.pow(fuel: Nat, +m: U32) -> U32:
  # m doubled once per fuel: 2^fuel * m
  match fuel:
    case 0n:
      m
    case 1n+p:
      half.pow(p, (m + m : U32))

# ---- one part's sheet ----------------------------------------------------------

type Sheet is Data:
  Sheet{img: Image, depth: Nat, mid: U32, wpx: U32, hpx: U32}

def sheet(+bag: List<&2, Sq>, s: String, +width: U32, +height: U32) -> Sheet:
  # the bag's contact sheet: a near-square grid of panels, the canvas the
  # smallest power of two that gives every panel room for its caption
  # strip and two pixels a cell - and never smaller than 512
  +panels : U32 = panels.count(bag, 0, 0)
  +maxdim : U32 = U32.max(width, height)
  +root : U32 = D.Draw.isqrt(17n, 0, 65535, panels)
  +cols : U32 = U32.max(1, Bool.pick(U32, U32.is_ge((root * root : U32), panels), root, (root + 1 : U32)))
  +need : U32 = (cols * (((maxdim * 2 : U32) + 28 : U32) : U32) : U32)
  +depth : Nat = grid.depth(U32.max(need, 512))
  +canvas : U32 = half.pow(depth, 1)
  +mid : U32 = half.pow(Nat.sub(depth, 1n), 1)
  +P : U32 = U32.div(canvas, cols)
  +scale : U32 = U32.div((P - 28 : U32), maxdim)
  +rowsc : U32 = U32.max(1, U32.div((panels + (cols - 1 : U32) : U32), cols))
  +grps : List<&2, Grp> = groups(bag)
  +img : Image = paint.groups(grps, Pix{D.Draw.rgb(13, 17, 23)}, cols, P, scale, depth, mid, 0, 0, s, width)
  Sheet{img, depth, mid, (cols * P : U32), (rowsc * P : U32)}

def sheets(aligned: List<&2, Sq>, every: List<&2, Sq>, +s: String, +width: U32, +height: U32) -> Sheet & Sheet:
  # the two sheets are independent pictures: one parallel call builds
  # both at once
  one two = sheet(aligned, s, width, height) sheet(every, s, width, height)
  (one, two)

# ---- the export: the panel grid only, no margin ---------------------------------
#
# The canvas has to be a power of two (it is an Image quadtree), but the
# picture does not: each row is read out full width and cropped to the
# grid's own pixels, and only the grid's rows are written. The shape is
# draw/ppm.bend's, with one List.take per row.

def viz.rows(fuel: Nat, f: File, +img: Image, +y: U32, +depth: Nat, +mid: U32, +wide: Nat, +wpx: Nat) -> IO(Unit):
  # one grid row per step: the canvas row, read out and cropped
  match fuel:
    case 0n:
      do IO<Unit>:
        File.close(f)
    case 1n+p:
      do IO<Unit>:
        path : List<&2, Bool> = D.Draw.path(depth, y, mid)
        colors : List<&2, U32> = D.Draw.row(path, img, wide)
        kept : List<&2, U32> = List.take(&2, U32, colors, wpx)
        bytes : List<&2, U32> = D.Draw.row.bytes(kept, Nil{})
        got : File & Unit <- H.htry(File, Unit, File.write_bytes(f, bytes))
        viz.rows(p, H.hgive(File, Unit, got), img, (y + 1 : U32), depth, mid, wide, wpx)

def viz.save(+name: String, +depth: Nat, +mid: U32, +wide: Nat, +wpx: Nat, +hpx: Nat, img: Image) -> IO(Unit):
  # the sheet as a P6 PPM, wpx x hpx and nothing else
  do IO<Unit>:
    f : File <- IO.try(File, File.open(name, "w"))
    got : File & Unit <- H.htry(File, Unit, File.write(f,
      "P6\n" ++ Nat.show(wpx) ++ " " ++ Nat.show(hpx) ++ "\n255\n"))
    viz.rows(hpx, H.hgive(File, Unit, got), img, 0, depth, mid, wide, wpx)
    IO.print("wrote " ++ name ++ " (" ++ Nat.show(wpx) ++ "x" ++ Nat.show(hpx) ++ ")")

def sheet.save(+name: String, got: Sheet) -> IO(Unit):
  # one sheet as a P6 PPM, cropped to its panel grid
  match got:
    case Sheet{img, depth, +mid, wpx, hpx}:
      do IO<Unit>:
        viz.save(name, depth, mid, U32.to_nat((mid + mid : U32)), U32.to_nat(wpx), U32.to_nat(hpx), img)

def sheet.save.both(got: Sheet & Sheet) -> IO(Unit):
  match got:
    case (one, two):
      do IO<Unit>:
        _ : Unit <- sheet.save("d03/viz1.ppm", one)
        sheet.save("d03/viz2.ppm", two)

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d03/input.txt"), 100000)
    +width : U32 = grid.width(text)
    +cells : U32 = grid.cells(text)
    +height : U32 = U32.div(cells, width)
    +aligned : List<&2, Sq> = aligned.bag(grid.depth(cells), text, width, height)
    +every : List<&2, Sq> = squares.bag(grid.depth(cells), text, width, height)
    IO.print("part 1: " ++ Nat.show(List.length(&2, Sq, aligned)) ++ " squares, "
      ++ U32.show(panels.count(aligned, 0, 0)) ++ " spans")
    IO.print("part 2: " ++ Nat.show(List.length(&2, Sq, every)) ++ " squares, "
      ++ U32.show(panels.count(every, 0, 0)) ++ " spans")
    both : Sheet & Sheet = sheets(aligned, every, text, width, height)
    sheet.save.both(both)
