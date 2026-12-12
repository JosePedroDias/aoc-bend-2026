import Base

import ../helpers.bend as H
import ../lib/big.bend as big
import ./run.bend as D

# d12/viz.bend — the workshop, animated.
#
# Given a book (default the statement's sample), four animations, their
# frames written as P3 pixmaps under the input's basename, one subfolder
# per phase:
#
#   growth  T's recursive map, one frame per expansion depth - every
#           name a color, eight on the palette - drawn on one fixed
#           canvas, the name blocks shrinking as the map grows: G names
#           a side, then G^2, G^3 ... down to 1px a name at the deepest
#           depth whose map still fits 1024px (depth 3 on the sample,
#           depth 1 on a wider book).
#   zero    the statement's own warmup: the map deployed mundanely with
#           zero expansions (a G x G arrangement of mundane rooms), its
#           shortest west-door-to-east-door path drawn cell by cell -
#           the statement's own 40 steps on the sample.
#   once    the same walk one expansion deep (a G^3 x G^3 floor), when
#           that floor still fits the canvas at 2px a cell - the
#           fractal threading its middle doors. A book whose G^3 floor
#           out-pixels the canvas skips this phase.
#   tables  the contraction itself: one frame per level (ten - D(0)
#           through D(9)), every room a tile, its 4x4 table D(k,x)[s][t]
#           drawn as heat - the source side the row, the target the
#           column - scaled to the level's own farthest finite
#           distance, the seam's infinities black, the tile's border
#           the room's palette color. Level 9 is the answer's own
#           table: the frames ARE the computation, at the answer's
#           full depth - the one part of the solution the floors can
#           never show.
#
# Every walk checks itself as it runs: its step count must equal
# run.bend's own contraction D(k+1, T)[W][E] - the zero walk part0, the
# once walk part.n(1).
#
#   bend d12/viz.bend                     # the sample -> d12/sample/{growth,zero,once}/
#   bend d12/viz.bend d12/input.txt       # the real book -> its own phases
#   bend d12/viz.bend -o d12/viz          # the compiled renderer
#
# Then ffmpeg reads the PPMs straight (it parses P3 natively):
#
#   ffmpeg -framerate 1  -i d12/sample/growth/%04d.ppm -vf "split[a][b];[a]palettegen[p];[b][p]paletteuse" -loop 0 d12/sample/growth.gif
#   ffmpeg -framerate 8  -i d12/sample/zero/%04d.ppm  -vf "split[a][b];[a]palettegen[p];[b][p]paletteuse" -loop 0 d12/sample/zero.gif
#   ffmpeg -framerate 12 -i d12/sample/once/%04d.ppm  -vf "split[a][b];[a]palettegen[p];[b][p]paletteuse" -loop 0 d12/sample/once.gif
#   ffmpeg -framerate 1  -i d12/sample/tables/%04d.ppm -vf "split[a][b];[a]palettegen[p];[b][p]paletteuse" -loop 0 d12/sample/tables.gif
#
# mp4s want even sides (625 is odd - pad by one):
#
#   ffmpeg -framerate 8 -i d12/sample/zero/%04d.ppm -vf "pad=626:626:0:0:color=black" -pix_fmt yuv420p d12/sample/zero.mp4
#
# The zero walk's frames: entry portal green, exit blue, the walked path
# red, floors parchment, walls near-black; the mundane diagrams' own
# walls show the room grid. A long walk strides - one frame per stride
# cells - so a frame count stays around a hundred thirty.

# ---- the small kit -----------------------------------------------------------------

def viz.pre(s: String, acc: String) -> String:
  # s's chars consed onto acc's front: s prepended, in order (the frame
  # builder's only string op - linear, no appends)
  match s:
    case SNil{}:
      acc
    case SCon{h, t}:
      SCon{h, viz.pre(t, acc)}

def viz.runs(fuel: Nat, +color: String, acc: String) -> String:
  # the color prepended once per pixel of the block's side
  match fuel:
    case 0n:
      acc
    case 1n+q:
      viz.runs(q, color, viz.pre(color, acc))

def viz.writen(fuel: Nat, f: File, +line: String) -> IO(File):
  # the same pixel-row written fuel times, the handle handed back
  match fuel:
    case 0n:
      IO.pure(File, f)
    case 1n+q:
      do IO<File>:
        got : File & Unit <- H.htry(File, Unit, File.write(f, line))
        viz.writen(q, H.hgive(File, Unit, got), line)

def viz.rev.go(s: String, acc: List<&2, Char>) -> List<&2, Char>:
  # the string's chars consed onto the bag, reversed
  match s:
    case SNil{}:
      acc
    case SCon{h, t}:
      viz.rev.go(t, Con{h, acc})

def viz.rev(s: String) -> String:
  # the string turned around
  String.from_list(viz.rev.go(s, Nil{}))

def folder.end(name: String, ext: String) -> String:
  # the walk's verdict: the segment before the last dot when there was
  # one, the whole segment when there was none (both collected
  # reversed: they turn around here)
  match ext:
    case SNil{}:
      viz.rev(name)
    case SCon{c, t}:
      viz.rev(ext)

def folder.go(p: String, st: String & String) -> String:
  # the path walked: the chars since the last slash collected, rotated
  # at each dot - the segment before the last dot is the name
  match p st:
    case SNil{}, (name, ext):
      folder.end(name, ext)
    case SCon{'/', t}, (name, ext):
      folder.go(t, (SNil{}, SNil{}))
    case SCon{'.', t}, (name, ext):
      folder.go(t, (SNil{}, name))
    case SCon{h, t}, (name, ext):
      folder.go(t, (SCon{h, name}, ext))

def folder.dir.go(p: String, seg: String, acc: String) -> String:
  # the directory prefix accumulated: every finished segment joined
  # back with its slash (paths are short - the joins are trivial)
  match p:
    case SNil{}:
      acc
    case SCon{'/', t}:
      folder.dir.go(t, SNil{}, (acc ++ viz.rev(seg) ++ "/"))
    case SCon{h, t}:
      folder.dir.go(t, SCon{h, seg}, acc)

def folder.dir(path: String) -> String:
  # the input's directory, through the last slash ("" when none)
  folder.dir.go(path, SNil{}, "")

def folder.of(+path: String) -> String:
  # the frames' folder: the input's own directory, the basename without
  # its extension - the frames sit beside their input, inside d12
  (folder.dir(path) ++ folder.go(path, (SNil{}, SNil{})))

def viz.digit(+k: U32, +pow: U32) -> Char:
  # one decimal digit of k / pow, as a char
  Chr{(48 + U32.mod(U32.div(k, pow), 10) : U32)}

def viz.d4(+k: U32) -> String:
  # the frame number as exactly four digits - ffmpeg's %04d pattern
  SCon{viz.digit(k, 1000), SCon{viz.digit(k, 100), SCon{viz.digit(k, 10), SCon{viz.digit(k, 1), SNil{}}}}}

def viz.path(+folder: String, +phase: String, +fn: U32) -> String:
  # the frame's file name: folder/phase/DDDD.ppm
  (folder ++ "/" ++ phase ++ "/" ++ viz.d4(fn) ++ ".ppm")

def viz.mkdir(+dir: String) -> IO(Unit):
  # the frames' folder created (mkdir -p carries the parent)
  do IO<Unit>:
    mk : Result<&1, &1, U32 & String, U32 & (String & String)> <- Process.run("/bin/mkdir", ["-p", dir], "", 4096, 5000)
    IO.pure(Unit, Unit{})

# ---- the map's own name walk ---------------------------------------------------------

def viz.pow(+g: U32, e: Nat) -> U32:
  # g to the e
  match e:
    case 0n:
      1
    case 1n+q:
      (g * viz.pow(g, q) : U32)

def viz.sub.at.of(got: Maybe<&2, U32>) -> U32:
  # List.get's answer unwrapped
  match got:
    case Some{v}:
      v
    case None{}:
      0    # dead: the diagram holds its names

def viz.sub.at(subs: List<&2, U32>, p: U32) -> U32:
  # the diagram's name at p, row-major
  viz.sub.at.of(List.get(&2, U32, subs, U32.to_nat(p)))

def viz.room.at.of(got: Maybe<&2, D.Room>) -> D.Room:
  # List.get's answer unwrapped
  match got:
    case Some{r}:
      r
    case None{}:
      D.Room{Nil{}, Set.new()}    # dead: the book holds its rooms

def viz.room.at(rooms: List<&2, D.Room>, i: U32) -> D.Room:
  # the book's room at i
  viz.room.at.of(List.get(&2, D.Room, rooms, U32.to_nat(i)))

def viz.name.subs(room: D.Room, +g: U32, +r: U32, +c: U32) -> U32:
  # the room's diagram name at (r, c)
  match room:
    case D.Room{subs, opens}:
      viz.sub.at(subs, ((r * g : U32) + c : U32))

def viz.name.at.go(fuel: Nat, +n: U32, +rooms: List<&2, D.Room>, +g: U32, x: U32, +r: U32, +c: U32) -> U32:
  # the depth-fuel map of room x's name at (r, c), the map n names a
  # side: one block level peeled per step (the child blocks a Gth of
  # the map), the diagram's own name answered at the bottom
  match fuel:
    case 0n:
      viz.name.subs(viz.room.at(rooms, x), g, r, c)
    case 1n+q:
      +b : U32 = U32.div(n, g)
      viz.name.at.go(q, b, rooms, g, viz.name.subs(viz.room.at(rooms, x), g, U32.div(r, b), U32.div(c, b)), U32.mod(r, b), U32.mod(c, b))

def viz.name.at(+k: Nat, +rooms: List<&2, D.Room>, +g: U32, x: U32, +r: U32, +c: U32) -> U32:
  # the depth-k map of room x's name at (r, c) - the map G^(k+1) names
  # a side, its child blocks a Gth of it per level
  viz.name.at.go(k, viz.pow(g, (1n + k : Nat)), rooms, g, x, r, c)

# ---- the growth frames -----------------------------------------------------------------

def viz.pal.put(m: Map<&2, String>, i: U32, c: String) -> Map<&2, String>:
  # one color seated at its index
  Map.set(&2, String, m, U32.show(i), c)

def viz.pal() -> Map<&2, String>:
  # the eight colors, one per room (the palette cycles past eight)
  viz.pal.put(viz.pal.put(viz.pal.put(viz.pal.put(viz.pal.put(viz.pal.put(viz.pal.put(viz.pal.put(
    Map.new(&2, String), 0, "255 170 60 "), 1, "60 180 170 "), 2, "235 90 90 "),
    3, "100 100 220 "), 4, "120 200 90 "), 5, "190 100 200 "), 6, "90 150 220 "),
    7, "220 190 120 ")

def viz.pal.at.of(got: Map<&2, String> & String) -> String:
  # the lookup's answer beside the table
  match got:
    case (m, c):
      c

def viz.pal.at(pal: Map<&2, String>, i: U32) -> String:
  # the room's color: the palette at i mod 8
  viz.pal.at.of(Map.get(String, "", pal, U32.show(U32.mod(i, 8))))

def viz.max.k.step(k: U32, fits: Bool) -> U32:
  # the fit verdict routed: the next depth when the depth-k map still
  # fits the cap, k answered otherwise
  match fits:
    case True{}:
      (k + 1 : U32)
    case False{}:
      k

def viz.max.k.go(fuel: Nat, +g: U32, +k: U32) -> U32:
  # the depths climbed while the maps fit the canvas cap: the depth-k
  # map is G^(k+1) wide, 1024px is as wide as a frame gets, and the
  # fuel (ten) bounds the climb
  match fuel:
    case 0n:
      k
    case 1n+q:
      viz.max.k.go(q, g, viz.max.k.step(k, U32.is_lt(viz.pow(g, U32.to_nat((k + 2 : U32))), 1025)))

def viz.max.k(g: U32) -> U32:
  # the deepest drawable depth
  viz.max.k.go(10n, g, 0)

def viz.grow.row(fuel: Nat, +rooms: List<&2, D.Room>, +g: U32, +t: U32, +k: Nat, +n: U32, +s: U32, +pal: Map<&2, String>, +p: U32, acc: String) -> String:
  # the map's pixel-row: names p descending (p the row-major name
  # index), each an s-pixel color run
  match fuel:
    case 0n:
      acc
    case 1n+q:
      viz.grow.row(q, rooms, g, t, k, n, s, pal, (p - 1 : U32),
        viz.runs(U32.to_nat(s), viz.pal.at(pal, viz.name.at(k, rooms, g, t, U32.div(p, n), U32.mod(p, n))), acc))

def viz.grow.rows(fuel: Nat, f: File, +rooms: List<&2, D.Room>, +g: U32, +t: U32, +k: Nat, +n: U32, +s: U32, +pal: Map<&2, String>, +r: U32) -> IO(File):
  # the map's name-rows: row r's pixel-row built and written s times
  # (each name s pixels tall)
  match fuel:
    case 0n:
      IO.pure(File, f)
    case 1n+q:
      do IO<File>:
        line : String = viz.pre("\n", viz.grow.row(U32.to_nat(n), rooms, g, t, k, n, s, pal, ((r * n : U32) + (n - 1 : U32) : U32), ""))
        f2 : File <- viz.writen(U32.to_nat(s), f, line)
        viz.grow.rows(q, f2, rooms, g, t, k, n, s, pal, (r + 1 : U32))

def viz.grow.frame(+folder: String, +fn: U32, +rooms: List<&2, D.Room>, +g: U32, +t: U32, +k: Nat, +n: U32, +s: U32, +pal: Map<&2, String>, +canvas: U32) -> IO(Unit):
  # one growth frame file: the P3 header, the map's n name-rows, the
  # handle closed
  do IO<Unit>:
    f : File <- IO.try(File, File.open(viz.path(folder, "growth", fn), "w"))
    head : File & Unit <- H.htry(File, Unit, File.write(f, ("P3\n" ++ U32.show(canvas) ++ " " ++ U32.show(canvas) ++ "\n255\n")))
    f2 : File <- viz.grow.rows(U32.to_nat(n), H.hgive(File, Unit, head), rooms, g, t, k, n, s, pal, 0)
    File.close(f2)

def viz.grow.frames(fuel: Nat, +folder: String, +rooms: List<&2, D.Room>, +g: U32, +t: U32, +k: Nat, +fn: U32, +pal: Map<&2, String>, +canvas: U32) -> IO(Unit):
  # the depths walked: depth k's frame (n names a side, s pixels a
  # name), the walk going on
  match fuel:
    case 0n:
      IO.pure(Unit, Unit{})
    case 1n+q:
      do IO<Unit>:
        +n : U32 = viz.pow(g, (1n + k : Nat))
        +s : U32 = U32.div(canvas, n)
        IO.print("  depth " ++ U32.show(fn) ++ ": " ++ U32.show(n) ++ " names a side, " ++ U32.show(s) ++ "px a name\n")
        viz.grow.frame(folder, fn, rooms, g, t, k, n, s, pal, canvas)
        viz.grow.frames(q, folder, rooms, g, t, (1n + k : Nat), (fn + 1 : U32), pal, canvas)

# ---- the walks: the deployed floor ------------------------------------------------------

def viz.floor.seat(+p: U32, acc: Set(), ok: Bool) -> Set():
  # the open verdict routed: the cell seated when it is floor
  match ok:
    case True{}:
      Set.add(acc, U32.show(p))
    case False{}:
      acc

def viz.floor.open.cell(room: D.Room, +g: U32, +r: U32, +c: U32) -> Bool:
  # the covering room's opens asked at the local cell
  match room:
    case D.Room{subs, opens}:
      D.open.at(opens, ((U32.mod(r, g) * g : U32) + U32.mod(c, g) : U32))

def viz.floor.open.k(k: Nat, +rooms: List<&2, D.Room>, +g: U32, +t: U32, +f: U32, +p: U32) -> Bool:
  # the depth-k deployed floor's verdict at p: the covering block's
  # room walked off the map (one name lookup a level), the room asked
  # at the local cell
  viz.floor.open.cell(viz.room.at(rooms, viz.name.at(k, rooms, g, t,
    U32.div(U32.div(p, f), g), U32.div(U32.mod(p, f), g))), g,
    U32.mod(U32.div(p, f), g), U32.mod(U32.mod(p, f), g))

def viz.floor.opens(+k: Nat, fuel: Nat, +rooms: List<&2, D.Room>, +g: U32, +t: U32, +f: U32, +p: U32, acc: Set()) -> Set():
  # the floor's cells walked: the open ones seated (their p the key)
  match fuel:
    case 0n:
      acc
    case 1n+q:
      viz.floor.opens(k, q, rooms, g, t, f, (p + 1 : U32), viz.floor.seat(p, acc, viz.floor.open.k(k, rooms, g, t, f, p)))

def viz.dist.at.of(got: Map<&2, U32> & U32) -> U32:
  # the lookup's answer beside the table
  match got:
    case (m, d):
      d

def viz.dist.at(m: Map<&2, U32>, +p: U32) -> U32:
  # the table's answer for p - the seam when p was never reached (never
  # a real distance, so the walk-back never takes it)
  viz.dist.at.of(Map.get(U32, 4294967295, m, U32.show(p)))

def viz.fbfs.seat(cells: List<&2, U32>, +d: U32, m: Map<&2, U32>) -> Map<&2, U32>:
  # the layer's cells seated at the distance
  match cells:
    case Nil{}:
      m
    case Con{h, t}:
      viz.fbfs.seat(t, d, Map.set(&2, U32, m, U32.show(h), d))

type FPhase is Data:
  # the floor BFS machine's steps: the pair computed by a layer's fold
  # rides in the phase, so the branches stay patterns
  FmFold{}
  FmFresh{seen2: Set(), next: List<&2, U32>}
  FmDone{}

type FSt is Data:
  # the floor BFS machine's whole state: the floor's opens beside the
  # tables, the frontier and its layer distance, the phase
  FSt{opens: Set(), f: U32, frontier: List<&2, U32>, seen: Set(), dist: Map<&2, U32>, d: U32, phase: FPhase}

def viz.fbfs.fresh(opens: Set(), f: U32, frontier: List<&2, U32>, seen: Set(), dist: Map<&2, U32>, d: U32, got: Set() & List<&2, U32>) -> FSt:
  # the layer's fresh pair seated into the phase (the old state kept,
  # the pair's answer matched on its own parameter)
  match got:
    case (seen2, next):
      FSt{opens, f, frontier, seen, dist, d, FmFresh{seen2, next}}

def viz.fbfs.step(st: FSt) -> FSt:
  # one unit of the floor's BFS: a frontier folded into its fresh pair
  # (the pair seated in the phase), the pair's layer seated at d+1 and
  # walked, the exhausted frontier done
  match st:
    case FSt{+opens, +f, +frontier, +seen, dist, d, FmFold{}}:
      viz.fbfs.fresh(opens, f, frontier, seen, dist, d, D.d0.expand(frontier, f, opens, (seen, Nil{})))
    case FSt{opens, f, frontier, seen, +dist, +d, FmFresh{seen2, +next}}:
      match next:
        case Nil{}:
          FSt{opens, f, frontier, seen, dist, d, FmDone{}}
        case _:
          FSt{opens, f, next, seen2, viz.fbfs.seat(next, (d + 1 : U32), dist), (d + 1 : U32), FmFold{}}
    case FSt{opens, f, frontier, seen, dist, d, FmDone{}}:
      FSt{opens, f, frontier, seen, dist, d, FmDone{}}

def viz.fbfs.dist.of(st: FSt) -> Map<&2, U32>:
  # the machine's answer: the distance table
  match st:
    case FSt{a, b, c, e, dist, f2, ph}:
      dist

def viz.fbfs.go(fuel: Nat, st: FSt) -> Map<&2, U32>:
  # the machine run until its work is done or its fuel runs out - the
  # done phase stops the walk, so the fuel is a wide-open safety bound
  match fuel st:
    case 0n, _:
      viz.fbfs.dist.of(st)
    case _, FSt{a, b, c, e, dist, f2, FmDone{}}:
      dist
    case 1n+p, _:
      viz.fbfs.go(p, viz.fbfs.step(st))

def viz.back.pick.if(h: U32, hit: Bool, rest: Unit -> Maybe<&2, U32>) -> Maybe<&2, U32>:
  # the distance verdict: the matching candidate answered, the rest
  # walked otherwise (lists.bend's find.if shape)
  match hit:
    case True{}:
      Some{h}
    case False{}:
      rest(Unit{})

def viz.back.pick(cs: List<&2, U32>, +m: Map<&2, U32>, +want: U32) -> Maybe<&2, U32>:
  # the candidates walked: the first one seated at want's distance
  match cs:
    case Nil{}:
      None{}
    case Con{+h, t}:
      viz.back.pick.if(h, U32.is_eq(viz.dist.at(m, h), want), u => viz.back.pick(t, m, want))

def viz.back.found(got: Maybe<&2, U32>) -> U32:
  # the walk's candidate unwrapped
  match got:
    case Some{p}:
      p
    case None{}:
      0    # dead: every path cell holds a nearer neighbour

def viz.back.go(fuel: Nat, +m: Map<&2, U32>, +f: U32, +p: U32, +d: U32, acc: List<&2, U32>) -> List<&2, U32>:
  # the path walked back: from the east portal at distance d down to
  # the start, each cell consed (the walk turns around at the end)
  match fuel d:
    case 0n, _:
      acc    # dead: the fuel bounds the walk
    case _, 0:
      Con{p, acc}    # arrived: the start seated too
    case 1n+q, _:
      viz.back.go(q, m, f, viz.back.found(viz.back.pick(D.cands(p, f), m, (d - 1 : U32))), (d - 1 : U32), Con{p, acc})

def viz.stride.of(+steps: U32) -> U32:
  # one frame per stride cells: every step of a short walk, about a
  # hundred thirty frames of a long one
  (1 + U32.div(steps, 128) : U32)

# ---- the walk frames --------------------------------------------------------------------

def viz.walk.cell.f(open: Bool) -> String:
  # the floor verdict: parchment floor, near-black wall
  match open:
    case True{}:
      "235 230 215 "
    case False{}:
      "26 26 34 "

def viz.walk.cell.p(opens: Set(), p: U32, onpath: Bool) -> String:
  # the path verdict: the walked cells red, the rest the floor's own
  match onpath:
    case True{}:
      "200 40 40 "
    case False{}:
      viz.walk.cell.f(D.set.has.got(Set.has(opens, U32.show(p))))

def viz.walk.cell.e(pathset: Set(), opens: Set(), +p: U32, ise: Bool) -> String:
  # the east portal verdict: the exit blue, the rest the path's own
  match ise:
    case True{}:
      "60 120 255 "
    case False{}:
      viz.walk.cell.p(opens, p, D.set.has.got(Set.has(pathset, U32.show(p))))

def viz.walk.cell.w(ee: U32, pathset: Set(), opens: Set(), +p: U32, isw: Bool) -> String:
  # the west portal verdict: the entry green, the rest the east's own
  match isw:
    case True{}:
      "60 200 90 "
    case False{}:
      viz.walk.cell.e(pathset, opens, p, U32.is_eq(p, ee))

def viz.walk.cell(opens: Set(), pathset: Set(), ew: U32, ee: U32, +p: U32) -> String:
  # the floor cell's color: the entry green, the exit blue, the walked
  # path red, the floor parchment, the walls near-black
  viz.walk.cell.w(ee, pathset, opens, p, U32.is_eq(p, ew))

def viz.walk.row(fuel: Nat, +opens: Set(), +pathset: Set(), +ew: U32, +ee: U32, +fs: U32, +w: U32, +p: U32, acc: String) -> String:
  # the cell-row's pixel-row: cells p descending, each a w-px color run
  match fuel:
    case 0n:
      acc
    case 1n+q:
      viz.walk.row(q, opens, pathset, ew, ee, fs, w, (p - 1 : U32), viz.runs(U32.to_nat(w), viz.walk.cell(opens, pathset, ew, ee, p), acc))

def viz.walk.rows(fuel: Nat, f: File, +opens: Set(), +pathset: Set(), +ew: U32, +ee: U32, +fs: U32, +w: U32, +r: U32) -> IO(File):
  # the floor's cell-rows: row r's pixel-row built and written w times
  match fuel:
    case 0n:
      IO.pure(File, f)
    case 1n+q:
      do IO<File>:
        line : String = viz.pre("\n", viz.walk.row(U32.to_nat(fs), opens, pathset, ew, ee, fs, w, ((r * fs : U32) + (fs - 1 : U32) : U32), ""))
        f2 : File <- viz.writen(U32.to_nat(w), f, line)
        viz.walk.rows(q, f2, opens, pathset, ew, ee, fs, w, (r + 1 : U32))

def viz.walk.frame(+folder: String, +phase: String, +fn: U32, +opens: Set(), +pathset: Set(), +ew: U32, +ee: U32, +fs: U32, +w: U32, +canvas: U32) -> IO(Unit):
  # one frame file: the P3 header, the floor's cell-rows, the handle
  # closed
  do IO<Unit>:
    f : File <- IO.try(File, File.open(viz.path(folder, phase, fn), "w"))
    head : File & Unit <- H.htry(File, Unit, File.write(f, ("P3\n" ++ U32.show(canvas) ++ " " ++ U32.show(canvas) ++ "\n255\n")))
    f2 : File <- viz.walk.rows(U32.to_nat(fs), H.hgive(File, Unit, head), opens, pathset, ew, ee, fs, w, 0)
    File.close(f2)

def viz.walk.write.go(+folder: String, +phase: String, +fn: U32, +opens: Set(), +pathset: Set(), +ew: U32, +ee: U32, +fs: U32, +w: U32, +canvas: U32) -> IO(U32):
  # the frame written, the file counter bumped
  do IO<U32>:
    viz.walk.frame(folder, phase, fn, opens, pathset, ew, ee, fs, w, canvas)
    return (fn + 1 : U32)

def viz.walk.write.if(+folder: String, +phase: String, +fn: U32, +opens: Set(), +pathset: Set(), +ew: U32, +ee: U32, +fs: U32, +w: U32, +canvas: U32, boundary: Bool) -> IO(U32):
  # the boundary's verdict routed: the frame written only when it is one
  match boundary:
    case True{}:
      viz.walk.write.go(folder, phase, fn, opens, pathset, ew, ee, fs, w, canvas)
    case False{}:
      IO.pure(U32, fn)

def viz.walk.frames(fuel: Nat, +folder: String, +phase: String, +opens: Set(), +ew: U32, +ee: U32, +fs: U32, +w: U32, +canvas: U32, +stride: U32, path: List<&2, U32>, +j: U32, +fn: U32, pathset: Set()) -> IO(U32):
  # the path walked: each cell seated into the path set, a frame written
  # at every stride boundary, the final cell always written - the file
  # counter answered
  match fuel path:
    case 0n, _:
      IO.pure(U32, fn)
    case 1n+q, Nil{}:
      IO.pure(U32, fn)    # dead: the path holds its cells
    case 1n+q, Con{h, Nil{}}:
      do IO<U32>:
        fn2 : U32 <- viz.walk.write.if(folder, phase, fn, opens, Set.add(pathset, U32.show(h)), ew, ee, fs, w, canvas, True{})
        IO.pure(U32, fn2)
    case 1n+q, Con{h, Con{+h2, +t2}}:
      do IO<U32>:
        +pathset2 : Set() = Set.add(pathset, U32.show(h))
        fn2 : U32 <- viz.walk.write.if(folder, phase, fn, opens, pathset2, ew, ee, fs, w, canvas, U32.is_eq(U32.mod(j, stride), 0))
        viz.walk.frames(q, folder, phase, opens, ew, ee, fs, w, canvas, stride, Con{h2, t2}, (j + 1 : U32), fn2, pathset2)

def viz.agree.print(mine: big.Big, theirs: big.Big, ok: Bool) -> IO(Unit):
  # the agreement verdict: the walk and the contraction spell the same
  # count, or the disagreement spelled
  match ok:
    case True{}:
      IO.print("  the contraction agrees: " ++ big.show(theirs) ++ " steps\n")
    case False{}:
      IO.print("  MISMATCH: the walk says " ++ big.show(mine) ++ ", the contraction says " ++ big.show(theirs) ++ "\n")

def viz.agree.route(+mine: big.Big, +theirs: big.Big) -> IO(Unit):
  # the walk's own count checked against the contraction's
  viz.agree.print(mine, theirs, big.is.eq(mine, theirs))

def viz.walk.phase(+k: Nat, +rooms: List<&2, D.Room>, +g: U32, +t: U32, +folder: String, +phase: String, +canvas: U32, +text: String) -> IO(Unit):
  # the depth-k deployed workshop walked: the floor's open cells
  # seated, the BFS machine run from the arrangement's own west door,
  # the path walked back from the east, one frame per stride of it -
  # and the walk's own length checked against the contraction's
  # D(k+1, T)[W][E]
  do IO<Unit>:
    +f : U32 = viz.pow(g, (2n + k : Nat))
    +w : U32 = U32.div(canvas, f)
    +ew : U32 = (U32.div(f, 2) * f : U32)
    +ee : U32 = ((ew + f : U32) - 1 : U32)
    +opens : Set() = viz.floor.opens(k, U32.to_nat((f * f : U32)), rooms, g, t, f, 0, Set.new())
    +dist : Map<&2, U32> = viz.fbfs.go(U32.to_nat((f * f : U32)), FSt{opens, f, Con{ew, Nil{}},
      Set.add(Set.new(), U32.show(ew)), Map.set(&2, U32, Map.new(&2, U32), U32.show(ew), 0), 0, FmFold{}})
    +steps : U32 = viz.dist.at(dist, ee)
    path : List<&2, U32> = List.reverse(&2, U32, viz.back.go(U32.to_nat((steps + 2 : U32)), dist, f, ee, steps, Nil{}))
    +stride : U32 = viz.stride.of(steps)
    viz.mkdir((folder ++ "/" ++ phase))
    IO.print("  " ++ phase ++ ": " ++ U32.show((steps + 1 : U32)) ++ " cells, " ++ U32.show(steps) ++ " steps")
    fn : U32 <- viz.walk.frames(U32.to_nat((steps + 2 : U32)), folder, phase, opens, ew, ee, f, w, canvas, stride, path, 0, 0, Set.new())
    IO.print(" - " ++ U32.show(fn) ++ " frames, one per " ++ U32.show(stride) ++ " cells\n")
    viz.agree.route(big.of(steps), D.part.n(k, text))

def viz.walk.maybe(+rooms: List<&2, D.Room>, +g: U32, +t: U32, +folder: String, +text: String, once: Bool) -> IO(Unit):
  # the once-expanded walk, when its floor still fits the canvas (2px
  # a cell)
  match once:
    case True{}:
      viz.walk.phase(1n, rooms, g, t, folder, "once", (((g * g : U32) * g : U32) * 2 : U32), text)
    case False{}:
      IO.print("  once: skipped - the floor out-pixels the canvas\n")

def viz.walks(+rooms: List<&2, D.Room>, +g: U32, +t: U32, +folder: String, +canvas: U32, +text: String) -> IO(Unit):
  # the walks: the map deployed mundanely at depth 0 (the statement's
  # own warmup) and, when its floor still fits the canvas, at depth 1
  do IO<Unit>:
    IO.print("walks: the map deployed mundanely, west door to east\n")
    viz.walk.phase(0n, rooms, g, t, folder, "zero", canvas, text)
    viz.walk.maybe(rooms, g, t, folder, text, U32.is_lt(((g * g : U32) * g : U32), canvas))

# ---- the tables, level by level -------------------------------------------------------
#
# The contraction itself, animated: one frame per level, every room a
# tile - its 4x4 table D(k,x)[s][t] drawn as heat (the source side s the
# row, the target t the column), scaled to the level's own farthest
# finite distance, the seam's infinities black, the zero diagonal
# darkest, the tile's border the room's own palette color (the growth
# frames' color - the two animations cross-reference). Level 0 is the
# mundane BFS; level 9 is the answer's own table - the ten frames ARE
# the computation that produces the day's number, the one part of the
# solution the floors can never show.

def viz.bg() -> String:
  # the tables' frames' background: near-black
  "16 16 22 "

def viz.tables.w(+per: U32) -> U32:
  # the frame's width: the margins, the tiles, the gaps between them
  (((per * 84 : U32) + (((per - 1 : U32) * 6 : U32) + 16 : U32) : U32))

def viz.tables.h(+rows: U32) -> U32:
  # the frame's height: the margins, the tile-rows, the gaps
  (((rows * 84 : U32) + (((rows - 1 : U32) * 6 : U32) + 16 : U32) : U32))

def viz.rooms.len(rooms: List<&2, D.Room>, n: U32) -> U32:
  # the book's rooms counted
  match rooms:
    case Nil{}:
      n
    case Con{h, t}:
      viz.rooms.len(t, (n + 1 : U32))

def viz.per.step(r: U32, fits: Bool) -> U32:
  # the square verdict routed: the side when r*r seats the rooms, the
  # next side otherwise
  match fits:
    case True{}:
      r
    case False{}:
      (r + 1 : U32)

def viz.per.go(fuel: Nat, +n: U32, +r: U32) -> U32:
  # the sides climbed until one squares the rooms
  match fuel:
    case 0n:
      r
    case 1n+q:
      viz.per.go(q, n, viz.per.step(r, U32.is_lt((n - 1 : U32), (r * r : U32))))

def viz.per(n: U32) -> U32:
  # the tile grid's side: the smallest r with r*r seating the rooms
  viz.per.go(10n, n, 1)

def viz.mul16(+d: big.Big) -> big.Big:
  # the distance scaled by sixteen (four doublings)
  +d2 : big.Big = big.add(d, d)
  +d4 : big.Big = big.add(d2, d2)
  +d8 : big.Big = big.add(d4, d4)
  big.add(d8, d8)

def viz.thr(fuel: Nat, +m: big.Big, prev: big.Big, acc: List<&2, big.Big>) -> List<&2, big.Big>:
  # the sixteen thresholds: m, 2m, ..., 16m (a bag - the count walks it)
  match fuel:
    case 0n:
      acc
    case 1n+q:
      +t2 : big.Big = big.add(prev, m)
      viz.thr(q, m, t2, Con{t2, acc})

def viz.heat.step(cnt: U32, lt: Bool) -> U32:
  # the threshold verdict: the count bumped when the scaled distance tops it
  match lt:
    case True{}:
      (cnt + 1 : U32)
    case False{}:
      cnt

def viz.heat.count(thrs: List<&2, big.Big>, +d16: big.Big, cnt: U32) -> U32:
  # the thresholds counted that the scaled distance tops - the bucket
  match thrs:
    case Nil{}:
      cnt
    case Con{h, t}:
      viz.heat.count(t, d16, viz.heat.step(cnt, big.is.lt(h, d16)))

def viz.ramp() -> List<&2, String>:
  # the seventeen buckets' colors, cold to hot (the zero diagonal darkest)
  Con{"30 34 46 ", Con{"20 40 92 ", Con{"25 60 120 ", Con{"30 85 150 ",
  Con{"40 110 175 ", Con{"55 135 200 ", Con{"80 160 215 ", Con{"115 185 225 ",
  Con{"150 205 230 ", Con{"185 220 225 ", Con{"215 225 205 ", Con{"235 225 175 ",
  Con{"245 210 140 ", Con{"250 190 105 ", Con{"250 165 75 ", Con{"245 135 50 ",
  Con{"220 80 25 ", Nil{}}}}}}}}}}}}}}}}}}

def viz.ramp.at(fuel: Nat, colors: List<&2, String>) -> String:
  # the ramp walked fuel steps: the bucket's color
  match fuel colors:
    case 0n, Con{h, t}:
      h
    case 1n+q, Con{h, t}:
      viz.ramp.at(q, t)
    case _, Nil{}:
      "0 0 0 "    # dead: the ramp holds its seventeen

def viz.slot.inf(+thrs: List<&2, big.Big>, +ramp: List<&2, String>, +d: big.Big, inf: Bool) -> String:
  # the seam verdict: the infinity black, the finite distance bucketed
  match inf:
    case True{}:
      "8 8 12 "
    case False{}:
      viz.ramp.at(U32.to_nat(viz.heat.count(thrs, viz.mul16(d), 0)), ramp)

def viz.slot.color(+thrs: List<&2, big.Big>, +ramp: List<&2, String>, +d: big.Big) -> String:
  # the slot's color: the infinity black or its bucket's ramp color
  viz.slot.inf(thrs, ramp, d, big.is.inf(d))

def viz.max.lt(+d: big.Big, +max: big.Big, lt: Bool) -> big.Big:
  # the comparison verdict: the larger kept
  match lt:
    case True{}:
      d
    case False{}:
      max

def viz.max.inf(+d: big.Big, +max: big.Big, inf: Bool) -> big.Big:
  # the seam verdict: the infinities passed by
  match inf:
    case True{}:
      max
    case False{}:
      viz.max.lt(d, max, big.is.lt(max, d))

def viz.max.seat(+max: big.Big, +d: big.Big) -> big.Big:
  # one slot's distance folded: the finite larger kept
  viz.max.inf(d, max, big.is.inf(d))

def viz.max.tgt(sides: List<&2, U32>, +table: Map<&2, big.Big>, +i: U32, +s: U32, max: big.Big) -> big.Big:
  # the four target sides walked: each slot's distance folded
  match sides:
    case Nil{}:
      max
    case Con{+t2, ts}:
      viz.max.tgt(ts, table, i, s, viz.max.seat(max, D.D.get(table, D.D.key(i, s, t2))))

def viz.max.src(sides: List<&2, U32>, +table: Map<&2, big.Big>, +i: U32, max: big.Big) -> big.Big:
  # the four source sides walked: each's targets walked
  match sides:
    case Nil{}:
      max
    case Con{+s, t}:
      viz.max.src(t, table, i, viz.max.tgt(D.sides4(), table, i, s, max))

def viz.max.go(rooms: List<&2, D.Room>, +i: U32, +table: Map<&2, big.Big>, max: big.Big) -> big.Big:
  # the rooms walked: the farthest finite distance in the level's tables
  match rooms:
    case Nil{}:
      max
    case Con{h, t}:
      viz.max.go(t, (i + 1 : U32), table, viz.max.src(D.sides4(), table, i, max))

def viz.tile.cells(fuel: Nat, +t: U32, +thrs: List<&2, big.Big>, +ramp: List<&2, String>, +table: Map<&2, big.Big>, +i: U32, +s: U32, acc: String) -> String:
  # one tile's four slot colors, the columns walked right to left
  match fuel:
    case 0n:
      acc
    case 1n+q:
      viz.tile.cells(q, (t - 1 : U32), thrs, ramp, table, i, s,
        viz.runs(20n, viz.slot.color(thrs, ramp, D.D.get(table, D.D.key(i, s, t))), acc))

def viz.tile.heat(+thrs: List<&2, big.Big>, +ramp: List<&2, String>, +table: Map<&2, big.Big>, +pal: Map<&2, String>, +i: U32, +s: U32) -> String:
  # one tile's heat pixel-row: the room's palette color the border, its
  # four slot colors the cells
  viz.runs(2n, viz.pal.at(pal, i), viz.tile.cells(4n, 3, thrs, ramp, table, i, s, viz.runs(2n, viz.pal.at(pal, i), "")))

def viz.tiles.border.left(+first: U32, +x: U32, +pal: Map<&2, String>, +acc: String, leftmost: Bool) -> String:
  # the row-position verdict: the leftmost tile carries no gap
  match leftmost:
    case True{}:
      viz.pre(viz.runs(84n, viz.pal.at(pal, (first + x : U32)), ""), acc)
    case False{}:
      viz.pre(viz.runs(6n, viz.bg(), ""), viz.pre(viz.runs(84n, viz.pal.at(pal, (first + x : U32)), ""), acc))

def viz.tiles.border.seat(+first: U32, +x: U32, +pal: Map<&2, String>, +acc: String, ok: Bool) -> String:
  # the room verdict: the tile's border run and the gap prepended
  match ok:
    case True{}:
      viz.tiles.border.left(first, x, pal, acc, U32.is_eq(x, 0))
    case False{}:
      acc

def viz.tiles.border.line(fuel: Nat, +n: U32, +first: U32, +x: U32, +pal: Map<&2, String>, +acc: String) -> String:
  # the tile-row's border pixel-line, the tiles walked right to left
  match fuel:
    case 0n:
      viz.pre(viz.runs(8n, viz.bg(), ""), acc)
    case 1n+q:
      viz.tiles.border.line(q, n, first, (x - 1 : U32), pal,
        viz.tiles.border.seat(first, x, pal, acc, U32.is_lt((first + x : U32), n)))

def viz.tiles.heat.left(+first: U32, +x: U32, +thrs: List<&2, big.Big>, +ramp: List<&2, String>, +table: Map<&2, big.Big>, +pal: Map<&2, String>, +s: U32, +acc: String, leftmost: Bool) -> String:
  # the row-position verdict: the leftmost tile carries no gap
  match leftmost:
    case True{}:
      viz.pre(viz.tile.heat(thrs, ramp, table, pal, (first + x : U32), s), acc)
    case False{}:
      viz.pre(viz.runs(6n, viz.bg(), ""), viz.pre(viz.tile.heat(thrs, ramp, table, pal, (first + x : U32), s), acc))

def viz.tiles.heat.seat(+first: U32, +x: U32, +thrs: List<&2, big.Big>, +ramp: List<&2, String>, +table: Map<&2, big.Big>, +pal: Map<&2, String>, +s: U32, +acc: String, ok: Bool) -> String:
  # the room verdict: the tile's heat row and the gap prepended
  match ok:
    case True{}:
      viz.tiles.heat.left(first, x, thrs, ramp, table, pal, s, acc, U32.is_eq(x, 0))
    case False{}:
      acc

def viz.tiles.heat.line(fuel: Nat, +n: U32, +first: U32, +x: U32, +thrs: List<&2, big.Big>, +ramp: List<&2, String>, +table: Map<&2, big.Big>, +pal: Map<&2, String>, +s: U32, +acc: String) -> String:
  # one source side's pixel-line across the tile-row
  match fuel:
    case 0n:
      viz.pre(viz.runs(8n, viz.bg(), ""), acc)
    case 1n+q:
      viz.tiles.heat.line(q, n, first, (x - 1 : U32), thrs, ramp, table, pal, s,
        viz.tiles.heat.seat(first, x, thrs, ramp, table, pal, s, acc, U32.is_lt((first + x : U32), n)))

def viz.tiles.heat.rows(fuel: Nat, f: File, +n: U32, +per: U32, +first: U32, +s: U32, +thrs: List<&2, big.Big>, +ramp: List<&2, String>, +table: Map<&2, big.Big>, +pal: Map<&2, String>) -> IO(File):
  # the tile's four source sides: each one's pixel-line written twenty times
  match fuel:
    case 0n:
      IO.pure(File, f)
    case 1n+q:
      do IO<File>:
        line : String = viz.pre("\n", viz.tiles.heat.line(U32.to_nat(per), n, first, (per - 1 : U32), thrs, ramp, table, pal, s, viz.runs(8n, viz.bg(), "")))
        f2 : File <- viz.writen(20n, f, line)
        viz.tiles.heat.rows(q, f2, n, per, first, (s + 1 : U32), thrs, ramp, table, pal)

def viz.tiles.gap(f: File, +per: U32, first: Bool) -> IO(File):
  # the gap before a tile-row (none before the first)
  match first:
    case True{}:
      IO.pure(File, f)
    case False{}:
      viz.writen(6n, f, viz.pre("\n", viz.runs(U32.to_nat(viz.tables.w(per)), viz.bg(), "")))

def viz.tiles.rows(fuel: Nat, f: File, +n: U32, +per: U32, +first: U32, +thrs: List<&2, big.Big>, +ramp: List<&2, String>, +table: Map<&2, big.Big>, +pal: Map<&2, String>, firstrow: Bool) -> IO(File):
  # the tile-rows: the gap, the border, the four heat rows, the border
  match fuel:
    case 0n:
      IO.pure(File, f)
    case 1n+q:
      do IO<File>:
        f1 : File <- viz.tiles.gap(f, per, firstrow)
        +border : String = viz.pre("\n", viz.tiles.border.line(U32.to_nat(per), n, first, (per - 1 : U32), pal, viz.runs(8n, viz.bg(), "")))
        f2 : File <- viz.writen(2n, f1, border)
        f3 : File <- viz.tiles.heat.rows(4n, f2, n, per, first, 0, thrs, ramp, table, pal)
        f4 : File <- viz.writen(2n, f3, border)
        viz.tiles.rows(q, f4, n, per, (first + per : U32), thrs, ramp, table, pal, False{})

def viz.tables.frame(+folder: String, +fn: U32, +n: U32, +per: U32, +rows: U32, +thrs: List<&2, big.Big>, +ramp: List<&2, String>, +table: Map<&2, big.Big>, +pal: Map<&2, String>) -> IO(Unit):
  # one level's frame file: the P3 header, the margins, the tile grid
  do IO<Unit>:
    +w : U32 = viz.tables.w(per)
    +h : U32 = viz.tables.h(rows)
    f : File <- IO.try(File, File.open(viz.path(folder, "tables", fn), "w"))
    head : File & Unit <- H.htry(File, Unit, File.write(f, ("P3\n" ++ U32.show(w) ++ " " ++ U32.show(h) ++ "\n255\n")))
    f2 : File <- viz.writen(8n, H.hgive(File, Unit, head), viz.pre("\n", viz.runs(U32.to_nat(w), viz.bg(), "")))
    f3 : File <- viz.tiles.rows(U32.to_nat(rows), f2, n, per, 0, thrs, ramp, table, pal, True{})
    f4 : File <- viz.writen(8n, f3, viz.pre("\n", viz.runs(U32.to_nat(w), viz.bg(), "")))
    File.close(f4)

def viz.tables.frames(fuel: Nat, +folder: String, +rooms: List<&2, D.Room>, +g: U32, +targets: Map<&2, U32>, +pal: Map<&2, String>, +fn: U32, +table: Map<&2, big.Big>) -> IO(Unit):
  # the levels walked: level fn's frame drawn, the next level's tables
  # computed, the walk going on - ten frames, D(0) to D(9)
  match fuel:
    case 0n:
      IO.pure(Unit, Unit{})
    case 1n+q:
      do IO<Unit>:
        +max : big.Big = viz.max.go(rooms, 0, table, big.of(0))
        +thrs : List<&2, big.Big> = viz.thr(16n, max, big.Big{0, 0}, Nil{})
        +ramp : List<&2, String> = viz.ramp()
        +n : U32 = viz.rooms.len(rooms, 0)
        +per : U32 = viz.per(n)
        +rows : U32 = U32.div(((n + per : U32) - 1 : U32), per)
        IO.print("  level " ++ U32.show(fn) ++ ": the tables' farthest finite distance " ++ big.show(max) ++ "\n")
        viz.tables.frame(folder, fn, n, per, rows, thrs, ramp, table, pal)
        viz.tables.frames(q, folder, rooms, g, targets, pal, (fn + 1 : U32), D.levels.go(1n, table, rooms, g, targets))

def viz.tables(+rooms: List<&2, D.Room>, +g: U32, +folder: String, +pal: Map<&2, String>) -> IO(Unit):
  # the contraction animated: one frame per level, every room a tile
  do IO<Unit>:
    +targets : Map<&2, U32> = D.targets.of(g)
    +table : Map<&2, big.Big> = D.d0.rooms(rooms, g, 0, Map.new(&2, big.Big))
    viz.mkdir((folder ++ "/tables"))
    IO.print("tables: every room's 4x4 distances, one frame per level\n")
    viz.tables.frames(10n, folder, rooms, g, targets, pal, 0, table)

# ---- main --------------------------------------------------------------------------------

def viz.setup(got: List<&2, D.Room> & U32 & Map<&2, U32>, +folder: String, +text: String) -> IO(Unit):
  # the parse's answers beside the folder and the text: the whole
  # animation - the growth, then the walks
  match got:
    case (+rooms, (+g, idx)):
      do IO<Unit>:
        +t : U32 = D.t.of(idx)
        +maxk : U32 = viz.max.k(g)
        +canvas : U32 = viz.pow(g, U32.to_nat((maxk + 1 : U32)))
        +pal : Map<&2, String> = viz.pal()
        viz.mkdir((folder ++ "/growth"))
        IO.print("growth: T's recursive map, one frame per depth\n")
        viz.grow.frames(U32.to_nat((maxk + 1 : U32)), folder, rooms, g, t, 0n, 0, pal, canvas)
        viz.walks(rooms, g, t, folder, canvas, text)
        viz.tables(rooms, g, folder, pal)

def main() -> IO(Unit):
  # the workshop animated: the growth and the walks, the frames under
  # the input's basename
  do IO<Unit>:
    args : List<String> <- IO.args()
    +path : String = H.input_path(args, "d12/sample.txt")
    +text : String <- H.read_file(path, 200000)
    +folder : String = folder.of(path)
    IO.print("the workshop at " ++ folder ++ ", animated\n")
    viz.setup(D.rooms.of(text), folder, text)
