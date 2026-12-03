import Base

import ./run.bend as R
import ../draw/draw.bend as D
import ../helpers.bend as H

# The day 3 map as two pictures, one per part: the board at five pixels a
# cell, the hashes white, every square ringed in its span's color (the
# golden angle steps the hue, so sizes next to each other land far apart
# on the wheel) and numbered at its center, in the order that part's own
# walk finds them. The rings go on first, the labels last and in white,
# so the numbers stay readable on top of the overlay. The images are
# exactly the board, nothing else: the canvas rounds up to a power of two
# for the quadtree, the export crops back.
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
# back to front, so one reverse puts it in the walk's order - the order
# the answer counts in, which the labels number.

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

# ---- the picture --------------------------------------------------------------

def sat.sub(+a: U32, +b: U32) -> U32:
  # a - b, floored at the screen's edge
  Bool.pick(U32, U32.is_ge(a, b), (a - b : U32), 0)

def paint.hashes(s: String, img: Image, +x: U32, +y: U32, +scale: U32, +depth: Nat, +mid: U32) -> Image:
  # the board: every hash paints its scale x scale block white, cell by
  # cell, on the dark background the caller started
  match s:
    case SNil{}:
      img
    case SCon{h, t}:
      match h:
        case '\n':
          paint.hashes(t, img, 0, (y + 1 : U32), scale, depth, mid)
        case '#':
          paint.hashes(t, D.Draw.fill(depth, mid, img, (x * scale : U32),
            (y * scale : U32), ((x * scale : U32) + scale : U32),
            ((y * scale : U32) + scale : U32), D.Draw.rgb(255, 255, 255)),
            (x + 1 : U32), y, scale, depth, mid)
        case _:
          paint.hashes(t, img, (x + 1 : U32), y, scale, depth, mid)

def paint.ring(sq: Sq, +scale: U32, +depth: Nat, +mid: U32, img: Image) -> Image:
  # the square's four corners, ringed in its span's color - the corners
  # at cell centers, so a span-1 square comes out as its own outline
  match sq:
    case Sq{+x, +y, +dx, +dy}:
      +c : U32 = U32.div((scale - 1 : U32), 2)
      +col : U32 = span.color((dx + dy : U32))
      +ax : U32 = ((x * scale : U32) + c : U32)
      +ay : U32 = ((y * scale : U32) + c : U32)
      bx : U32 = (((x + dx : U32) * scale : U32) + c : U32)
      by : U32 = (((y + dy : U32) * scale : U32) + c : U32)
      +cx : U32 = ((((x + dx : U32) - dy : U32) * scale : U32) + c : U32)
      +cy : U32 = ((((y + dy : U32) + dx : U32) * scale : U32) + c : U32)
      dxp : U32 = (((x - dy : U32) * scale : U32) + c : U32)
      dyp : U32 = (((y + dx : U32) * scale : U32) + c : U32)
      D.Draw.stroke(Con{D.P{ax, ay}, Con{D.P{bx, by},
        Con{D.P{cx, cy}, Con{D.P{dxp, dyp}, Nil{}}}}}, 1, depth, mid, img, col)

def paint.label(sq: Sq, +n: U32, +scale: U32, +depth: Nat, +mid: U32, img: Image) -> Image:
  # the square's number at its center, in white - double stroke on a
  # doubled glyph, drawn after every ring so it stays readable
  match sq:
    case Sq{+x, +y, +dx, +dy}:
      +c : U32 = U32.div((scale - 1 : U32), 2)
      +ax : U32 = ((x * scale : U32) + c : U32)
      +ay : U32 = ((y * scale : U32) + c : U32)
      +cx : U32 = ((((x + dx : U32) - dy : U32) * scale : U32) + c : U32)
      +cy : U32 = ((((y + dy : U32) + dx : U32) * scale : U32) + c : U32)
      +label : String = U32.show(n)
      +tx : U32 = sat.sub(U32.div((ax + cx : U32), 2),
        U32.div(((12 * U32.from_nat(String.length(label)) : U32) - 2 : U32), 2))
      +ty : U32 = sat.sub(U32.div((ay + cy : U32), 2), 7)
      D.Draw.text(label, 2, depth, mid, img, tx, ty, 2, D.Draw.rgb(255, 255, 255))

def paint.rings(bag: List<&2, Sq>, img: Image, +scale: U32, +depth: Nat, +mid: U32) -> Image:
  # ring after ring, in the walk's order
  match bag:
    case Nil{}:
      img
    case Con{sq, t}:
      paint.rings(t, paint.ring(sq, scale, depth, mid, img), scale, depth, mid)

def paint.labels(bag: List<&2, Sq>, img: Image, +n: U32, +scale: U32, +depth: Nat, +mid: U32) -> Image:
  # the numbers last, on top of every ring: the nth square gets its n
  match bag:
    case Nil{}:
      img
    case Con{sq, t}:
      paint.labels(t, paint.label(sq, n, scale, depth, mid, img), (n + 1 : U32),
        scale, depth, mid)

def half.pow(fuel: Nat, +m: U32) -> U32:
  # m doubled once per fuel: 2^fuel * m, the canvas's half width
  match fuel:
    case 0n:
      m
    case 1n+p:
      half.pow(p, (m + m : U32))

# ---- the export: the board only, no margin ------------------------------------
#
# The canvas has to be a power of two (it is an Image quadtree), but the
# picture does not: each row is read out full width and cropped to the
# board's own pixels, and only the board's rows are written. The shape is
# draw/ppm.bend's, with one List.take per row.

def viz.rows(fuel: Nat, f: File, +img: Image, +y: U32, +depth: Nat, +mid: U32, +wide: Nat, +wpx: Nat) -> IO(Unit):
  # one board row per step: the canvas row, read out and cropped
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
  # the board as a P6 PPM, wpx x hpx and nothing else
  do IO<Unit>:
    f : File <- IO.try(File, File.open(name, "w"))
    got : File & Unit <- H.htry(File, Unit, File.write(f,
      "P6\n" ++ Nat.show(wpx) ++ " " ++ Nat.show(hpx) ++ "\n255\n"))
    viz.rows(hpx, H.hgive(File, Unit, got), img, 0, depth, mid, wide, wpx)
    IO.print("wrote " ++ name ++ " (" ++ Nat.show(wpx) ++ "x" ++ Nat.show(hpx) ++ ")")

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d03/input.txt"), 100000)
    +width : U32 = R.width.of(text, 0)
    +cells : U32 = R.cells.of(text, 0)
    +height : U32 = U32.div(cells, width)
    +aligned : List<&2, Sq> = aligned.bag(R.map.depth(cells), text, width, height)
    +every : List<&2, Sq> = squares.bag(R.map.depth(cells), text, width, height)
    IO.print("part 1: " ++ Nat.show(List.length(&2, Sq, aligned)) ++ " squares")
    IO.print("part 2: " ++ Nat.show(List.length(&2, Sq, every)) ++ " squares")
    # the canvas: the board at five pixels a cell, rounded up to a power
    # of two (a 141-wide board is 705 pixels on a 1024 canvas)
    +pixels : U32 = (U32.max(width, height) * 5 : U32)
    +depth : Nat = R.map.depth(pixels)
    +mid : U32 = half.pow(Nat.sub(depth, 1n), 1)
    +board : Image = paint.hashes(text, Pix{D.Draw.rgb(16, 20, 28)}, 0, 0, 5, depth, mid)
    part1 : Image = paint.rings(aligned, board, 5, depth, mid)
    # labels off for this run - uncomment to draw the numbers back on top
    # part1 : Image = paint.labels(aligned, part1, 1, 5, depth, mid)
    viz.save("d03/viz1.ppm", depth, mid, U32.to_nat((mid + mid : U32)),
      U32.to_nat((width * 5 : U32)), U32.to_nat((height * 5 : U32)), part1)
    part2 : Image = paint.rings(every, board, 5, depth, mid)
    # part2 : Image = paint.labels(every, part2, 1, 5, depth, mid)
    viz.save("d03/viz2.ppm", depth, mid, U32.to_nat((mid + mid : U32)),
      U32.to_nat((width * 5 : U32)), U32.to_nat((height * 5 : U32)), part2)
