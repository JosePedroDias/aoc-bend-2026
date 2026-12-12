import Base

import ./run.bend as R
import ../draw/draw.bend as D
import ../lib/grid.bend as grid
import ../helpers.bend as H

# The boards the answers measure, drawn as the statement's own glyphs:
# one PPM per part. Part 1 measures the board its sweep deduces - the
# damaged traces that survive score nothing, drawn as small warm dots;
# part 2 measures the repaired board - every trace a pipe, together one
# single closed loop. '-' is a horizontal segment, '|' vertical, 'F'
# the down-to-right corner, '7' down-to-left, 'L' up-to-right, 'J'
# up-to-left - each cell strokes its two connections through its
# center, so adjacent cells join into continuous pipes - and '#'
# obstructs, drawn as a solid slate block.
#
# The search runs here a second time: run.bend's own driver answers the
# score, and its Job ferries a Maybe<&2, Score> - a board cannot ride
# it, so this driver is viz's own worklist over the same imported
# machinery (the records, the folds, the union-find, the pick and ban
# chains, the pass driver - all run.bend's own defs), its Fin carrying
# the repaired board instead. The arrays ride the pairs their
# operations answer, so nothing is ever read twice - the same trick
# run.bend's own completion uses.
#
#   bend d09/viz.bend                        # the 6x6 walkthrough -> viz1.ppm, viz2.ppm
#   bend d09/viz.bend d09/input.txt          # the real mainboard
#   sips -s format png d09/viz1.ppm --out d09/viz1.png
#   sips -s format png d09/viz2.ppm --out d09/viz2.png

# ---- the viz worklist: a Job that carries boards ------------------------------
#
# The same shape as run.bend's Job/Next, but VFin's answer is the
# repaired board, not a score: the completion plants the free cells'
# shapes into a fresh deduction, and that board is what the driver
# answers. A VBoth ferries a branch's pick and ban sides to the
# driver's own scrutinee; a VMore stacks the ban sides under the pick
# sides, pick first - the prototype's own depth-first order.

type VJ is Type:
  # one search step: a VRun is the state arrays with the component count,
  # the branch edge a stalling pass remembered (k0 the first unfinished
  # free cell, d0 its first unknown candidate), and the mode - 1 a pass
  # to run, 2 the stall to branch, 3 the completion, 0 dead. A VFin is a
  # finished answer (the repaired board, None a dead search); a VBoth is
  # a branch's two sides
  VRun{st: Array<U32>, picked: Array<U32>, parent: Array<U32>, comps: U32, k0: U32, d0: U32, mode: U32}
  VFin{answer: Maybe<&1, Array<U32>>}
  VBoth{pick: VJ, ban: VJ}

type VN is Type:
  # the pending work: a job over the rest, or nothing
  VStop{}
  VMore{job: VJ, rest: VN}

# ---- the branch: run.bend's own clone design, answering VJ --------------------

def viz.branch.unioned(got: Array<U32> & (U32 & Bool), st_c: Array<U32>, picked_c: Array<U32>, st_ban: Array<U32>, picked_o: Array<U32>, parent_o: Array<U32>, +comps: U32) -> VJ:
  # the pick's union answered: a cycle is legal only as the whole board's
  # own closing edge - an illegal pick dies at once, the ban side still
  # answered under it
  match got:
    case (parent_c, (comps2, legal)):
      match legal:
        case True{}:
          VBoth{VRun{st_c, picked_c, parent_c, comps2, 0, 0, 1}, VRun{st_ban, picked_o, parent_o, comps, 0, 0, 1}}
        case False{}:
          VBoth{VFin{None{}}, VRun{st_ban, picked_o, parent_o, comps, 0, 0, 1}}

def viz.branch.st(ss: Array<U32> & Array<U32>, picked_o: Array<U32>, picked_c: Array<U32>, parent_o: Array<U32>, parent_c: Array<U32>, +comps: U32, +k0: U32, +d0: U32, +pw: U32) -> VJ:
  # the edge states cloned: both sides of the branch edge set - the copy
  # picked, the original banned - and the pick's bumps and union run,
  # the union's legality the pick side's own life
  match ss:
    case (st_o, st_c):
      +e : U32 = R.p2.eid(pw, k0, d0)
      +v : U32 = R.p2.nof(pw, k0, d0)
      viz.branch.unioned(R.p2.union(parent_c, comps, k0, v),
        Array.set(U32, st_c, e, 1),
        R.p2.bump(R.p2.bump(picked_c, k0), v),
        Array.set(U32, st_o, e, 2),
        picked_o, parent_o, comps)

def viz.branch.parent(pp: Array<U32> & Array<U32>, st: Array<U32>, picked_o: Array<U32>, picked_c: Array<U32>, +comps: U32, +k0: U32, +d0: U32, +pw: U32) -> VJ:
  # the forest cloned: the copy takes the pick's union, the edge states
  # cloned next
  match pp:
    case (parent_o, parent_c):
      viz.branch.st(Array.clone(U32, st), picked_o, picked_c, parent_o, parent_c, comps, k0, d0, pw)

def viz.branch.picked(pp: Array<U32> & Array<U32>, st: Array<U32>, parent: Array<U32>, +comps: U32, +k0: U32, +d0: U32, +pw: U32) -> VJ:
  # the picked counts cloned: the copy takes the pick's two bumps - both
  # ends of the edge counted - the forest cloned next
  match pp:
    case (picked_o, picked_c):
      viz.branch.parent(Array.clone(U32, parent), st, picked_o, picked_c, comps, k0, d0, pw)

def viz.branch(st: Array<U32>, picked: Array<U32>, parent: Array<U32>, +comps: U32, +k0: U32, +d0: U32, +pw: U32) -> VJ:
  # the stalling branch edge: the three state arrays cloned once each -
  # each clone's pair crossed in its own def - the copies taking the
  # pick, the originals the ban
  viz.branch.picked(Array.clone(U32, picked), st, parent, comps, k0, d0, pw)

# ---- the completion and the driver ---------------------------------------------

def viz.repair(free: List<&2, R.Fr>, got: Array<U32> & Array<U32>, +pw: U32) -> Array<U32>:
  # every free cell's shape planted into the deduction: the record's
  # forced bit unioned with its picked candidates, read from the edge
  # states (run.bend's own cell def). The edge states ride the pair the
  # cell answers, so neither array is ever read twice
  match free got:
    case Nil{}, (st, a):
      a
    case Con{+r, rest}, (st, a):
      viz.repair(rest, R.p2.done.cell(r, st, a, pw), pw)

def viz.completed(free: List<&2, R.Fr>, st: Array<U32>, +s: String, +pw: U32, one: Bool) -> VJ:
  # the completing leaf: one component is the closed circuit - the masks
  # re-deduced from the text (they never ride the search), the free
  # cells' shapes planted into them. Anything else dead: a cycle closed
  # before the whole board joined can never rejoin
  match one:
    case True{}:
      VFin{Some{viz.repair(free, (st, R.deduce.board(s)), pw)}}
    case False{}:
      VFin{None{}}

def viz.passed(got: Array<U32> & Array<U32> & Array<U32> & U32 & (List<&2, R.Fr>) & U32 & U32 & U32) -> VJ:
  # the pass's answer repacked: the rebuilt free list dropped (the
  # driver's own +free is the same list), the folded verdict bits the new
  # job's mode
  match got:
    case (st, picked, parent, comps, free, acc, k0, d0):
      VRun{st, picked, parent, comps, k0, d0, R.p2.verdict(acc)}

def viz.solve(fuel: Nat, job: VJ, next: VN, +free: List<&2, R.Fr>, +pw: U32, +s: String) -> Maybe<&1, Array<U32>>:
  # the search driver, one job a step - run.bend's own shape, answering
  # the repaired board: a changed state runs another pass, a dead job or
  # a failed answer pops the stack (the ban sides pending there while
  # the pick sides run), a stall branches (the pick searched first, its
  # ban pushed under it), a done job completes into a VFin for
  # inspection. The fuel a ceiling measured over the prototype's own
  # search profile; the pass walk's fuel a ceiling over the free list
  match fuel job next:
    case 0n, _, _:
      None{}
    case 1n+f, VFin{ans}, nx:
      match ans:
        case Some{b}:
          Some{b}
        case None{}:
          match nx:
            case VStop{}:
              None{}
            case VMore{j, rest}:
              viz.solve(f, j, rest, free, pw, s)
    case 1n+f, VRun{st, picked, parent, comps, k0, d0, mode}, nx:
      match mode:
        case 0:
          match nx:
            case VStop{}:
              None{}
            case VMore{j, rest}:
              viz.solve(f, j, rest, free, pw, s)
        case 1:
          viz.solve(f, viz.passed(R.p2.fold.go(32768n, free, (st, picked, parent, comps, 0, 0, 0), pw)), nx, free, pw, s)
        case 2:
          viz.solve(f, viz.branch(st, picked, parent, comps, k0, d0, pw), nx, free, pw, s)
        case _:
          viz.solve(f, viz.completed(free, st, s, pw, U32.is_eq(comps, 1)), nx, free, pw, s)
    case 1n+f, VBoth{pick, ban}, nx:
      viz.solve(f, pick, VMore{ban, nx}, free, pw, s)

def viz.repaired(got: Maybe<&1, Array<U32>>, +s: String) -> Array<U32>:
  # the search's answer: the repaired board - or, never on a solvable
  # board, the deduction it started from
  match got:
    case Some{b}:
      b
    case None{}:
      R.deduce.board(s)

def viz.setup.fx(got: Array<U32> & U32, free: List<&2, R.Fr>, +pw: U32, +depth: Nat, +s: String) -> Maybe<&1, Array<U32>>:
  # the forest and the component count answered: the search begun - the
  # edge states one depth deeper than the board (two per cell), the
  # counts at the board's own depth, the first job a pass to run,
  # nothing pending under it
  match got:
    case (parent2, comps2):
      viz.solve(16384n, VRun{R.p2.blank((1n + depth : Nat)), R.p2.blank(depth), parent2, comps2, 0, 0, 1}, VStop{}, free, pw, s)

def viz.setup.recs(got: Array<U32> & Array<U32> & U32 & (List<&2, R.Fr>), +pw: U32, +pc: U32, +depth: Nat, +s: String) -> Maybe<&1, Array<U32>>:
  # the free records beside the forest: the fixed traces unioned next -
  # every definite edge merged, the records riding out
  match got:
    case (a3, parent, comps1, free):
      viz.setup.fx(R.p2.fx.go(U32.to_nat(pc), (pc - 1 : U32), (a3, parent, comps1), pw), free, pw, depth, s)

def viz.setup.obs(got: Array<U32> & U32, +pw: U32, +pc: U32, +depth: Nat, +s: String) -> Maybe<&1, Array<U32>>:
  # the board beside the component count: the records fold next, the
  # forest riding the state
  match got:
    case (a, comps0):
      viz.setup.recs(R.p2.recs.go(U32.to_nat(pc), (pc - 1 : U32), (a, R.p2.blank(depth), comps0, Nil{}), pw), pw, pc, depth, s)

# ---- the picture -----------------------------------------------------------------
#
# One board per sheet: the page in near-black, a panel of slightly
# lighter page under the grid, the caption over it, then every inner
# cell painted - the traces stroked in mint, the obstructions slate,
# the damaged traces (part 1 only) a small warm dot. Each cell strokes
# its two connections from its own center to the connected neighbor's
# center, so adjacent cells' strokes meet as one continuous pipe, and
# the corner shapes bend at the center exactly as the glyphs read.
# The canvas scales to the board - 48 pixels a cell on the statement's
# samples, 5 on the 140x140 real mainboard - and rounds up to a power
# of two for the quadtree.

type Sheet is Data:
  # one drawn board: the image, its quadtree depth, the half width, and
  # the canvas side - the export's shape
  Sheet{img: Image, depth: Nat, mid: U32, side: U32}

def viz.half.pow(fuel: Nat, +m: U32) -> U32:
  # m doubled once per fuel: 2^fuel * m - the canvas side from its depth
  match fuel:
    case 0n:
      m
    case 1n+p:
      viz.half.pow(p, (m + m : U32))

def viz.cell.draw(img: Image, m: U32, +px0: U32, +py0: U32, +cx: U32, +cy: U32, +scale: U32, +h: U32, +depth: Nat, +mid: U32, +w2: U32, +col: U32, +dim: U32, +hot: U32) -> Image:
  # one cell's mask as picture: the six trace shapes stroked through the
  # cell center - '|' the vertical pipe, '-' the horizontal one, 'F' down
  # then right, '7' down then left, 'L' up then right, 'J' up then left.
  # Each connection is a HALF segment, the center to the cell's own edge
  # midpoint: adjacent cells' halves meet at the shared edge into one
  # continuous pipe, and no stroke ever crosses into a neighbor - a
  # trace pointing at a damaged cell ends at the edge, the dot stays
  # clean. An obstruction is a solid block, a damaged trace a small warm
  # dot
  match m:
    case 15:
      D.Draw.fill(depth, mid, img, px0, py0, (px0 + scale : U32), (py0 + scale : U32), dim)
    case 0:
      D.Draw.fill(depth, mid, img, (cx - h : U32), (cy - h : U32), (cx + h : U32), (cy + h : U32), hot)
    case 3:
      D.Draw.seg(cx, cy, cx, py0, w2, depth, mid,
        D.Draw.seg(cx, cy, cx, (py0 + scale : U32), w2, depth, mid, img, col), col)
    case 12:
      D.Draw.seg(cx, cy, px0, cy, w2, depth, mid,
        D.Draw.seg(cx, cy, (px0 + scale : U32), cy, w2, depth, mid, img, col), col)
    case 10:
      D.Draw.seg(cx, cy, (px0 + scale : U32), cy, w2, depth, mid,
        D.Draw.seg(cx, cy, cx, (py0 + scale : U32), w2, depth, mid, img, col), col)
    case 6:
      D.Draw.seg(cx, cy, px0, cy, w2, depth, mid,
        D.Draw.seg(cx, cy, cx, (py0 + scale : U32), w2, depth, mid, img, col), col)
    case 9:
      D.Draw.seg(cx, cy, (px0 + scale : U32), cy, w2, depth, mid,
        D.Draw.seg(cx, cy, cx, py0, w2, depth, mid, img, col), col)
    case 5:
      D.Draw.seg(cx, cy, px0, cy, w2, depth, mid,
        D.Draw.seg(cx, cy, cx, py0, w2, depth, mid, img, col), col)
    case _:
      img

def viz.cell.paint(img: Image, m: U32, +bx: U32, +by: U32, +x: U32, +y: U32, +scale: U32, +depth: Nat, +mid: U32, +w2: U32, +col: U32, +dim: U32, +hot: U32) -> Image:
  # one cell offered the picture: the cell's corners and center, its
  # block and dot sizes, then the mask drawn
  +px : U32 = (bx + (x * scale : U32) : U32)
  +py : U32 = (by + (y * scale : U32) : U32)
  +cx : U32 = (px + U32.div(scale, 2) : U32)
  +cy : U32 = (py + U32.div(scale, 2) : U32)
  +h : U32 = U32.max(1, U32.div(scale, 5))
  viz.cell.draw(img, m, px, py, cx, cy, scale, h, depth, mid, w2, col, dim, hot)

def viz.board.step(got: Array<U32> & U32, img: Image, +bx: U32, +by: U32, +x: U32, +y: U32, +scale: U32, +depth: Nat, +mid: U32, +w2: U32, +col: U32, +dim: U32, +hot: U32) -> Image & Array<U32>:
  # the mask read beside the array: the cell painted, the fresh array
  # answered beside the picture - the walk's own state pair
  match got:
    case (a2, m):
      (viz.cell.paint(img, m, bx, by, x, y, scale, depth, mid, w2, col, dim, hot), a2)

def viz.board.go(fuel: Nat, +i: U32, +x: U32, +y: U32, +w: U32, +bx: U32, +by: U32, +scale: U32, +depth: Nat, +mid: U32, +w2: U32, +col: U32, +dim: U32, +hot: U32, st: Image & Array<U32>) -> Image:
  # every inner cell of the board painted, row major from the padded
  # corner - the picture and the array riding the state pair, the walk's
  # cursor the parameters, the fuel a ceiling over the cells (w * h).
  # A row's last column steps over the frame pair to the next row's
  # first (two flat steps past the right frame cell)
  match fuel st:
    case 0n, (img, a):
      img
    case 1n+p, (img, a):
      +wrap : Bool = U32.is_eq((x + 1 : U32), w)
      viz.board.go(p,
        (i + Bool.pick(U32, wrap, 3, 1) : U32),
        Bool.pick(U32, wrap, 0, (x + 1 : U32)),
        (y + Bool.to_u32(wrap) : U32), w, bx, by, scale, depth, mid, w2, col, dim, hot,
        viz.board.step(Array.get(U32, a, i), img, bx, by, x, y, scale, depth, mid, w2, col, dim, hot))

def viz.sheet(a: Array<U32>, +cap: String, +w: U32, +h: U32, +pw: U32) -> Sheet:
  # one board as a sheet: the page in near-black, a panel under the
  # grid, the caption over it, the cells painted. The canvas the
  # smallest power of two that holds the board at 3..48 pixels a cell
  # plus its caption strip - never under 512 - the board centered
  +maxdim : U32 = U32.max(w, h)
  +scale : U32 = U32.max(3, U32.min(48, U32.div(768, maxdim)))
  +wide : U32 = (w * scale : U32)
  +tall : U32 = (h * scale : U32)
  +depth : Nat = grid.depth(U32.max((U32.max(wide, tall) + 96 : U32), 512))
  +canvas : U32 = viz.half.pow(depth, 1)
  +mid : U32 = viz.half.pow(Nat.sub(depth, 1n), 1)
  +bx : U32 = U32.div((canvas - wide : U32), 2)
  +by : U32 = (28 + U32.div(((canvas - 28 : U32) - tall : U32), 2) : U32)
  +w2 : U32 = U32.max(1, U32.min(6, U32.div(scale, 8)))
  +page : Image = D.Draw.fill(depth, mid, Pix{D.Draw.rgb(13, 17, 23)}, 0, 0, canvas, canvas, D.Draw.rgb(13, 17, 23))
  +panel : Image = D.Draw.fill(depth, mid, page, (bx - 8 : U32), (by - 8 : U32),
    ((bx + wide : U32) + 8 : U32), ((by + tall : U32) + 8 : U32), D.Draw.rgb(23, 30, 41))
  +capd : Image = D.Draw.text(cap, 2, depth, mid, panel, 12, 8, 2, D.Draw.rgb(235, 238, 245))
  +painted : Image = viz.board.go(U32.to_nat((w * h : U32)), (pw + 1 : U32), 0, 0, w,
    bx, by, scale, depth, mid, w2, D.Draw.rgb(134, 239, 172), D.Draw.rgb(95, 105, 122), D.Draw.rgb(235, 158, 82),
    (capd, a))
  Sheet{painted, depth, mid, canvas}

def viz.board.sheet(got: Array<U32> & R.Score, +label: String, +w: U32, +h: U32, +pw: U32) -> R.Score & Sheet:
  # the board timed (part 1's own walk, the board answered back for the
  # drawing) and drawn, its caption the label plus the score
  match got:
    case (a2, +sc):
      (sc, viz.sheet(a2, (label ++ R.score.show(sc) ++ " US"), w, h, pw))

# ---- the export (draw/ppm.bend's shape) ------------------------------------------

def viz.rows(fuel: Nat, f: File, +img: Image, +y: U32, +depth: Nat, +mid: U32, +wide: Nat) -> IO(Unit):
  # one canvas row per step, read out of the quadtree and written as PPM
  # bytes
  match fuel:
    case 0n:
      do IO<Unit>:
        File.close(f)
    case 1n+p:
      do IO<Unit>:
        path : List<&2, Bool> = D.Draw.path(depth, y, mid)
        colors : List<&2, U32> = D.Draw.row(path, img, wide)
        bytes : List<&2, U32> = D.Draw.row.bytes(colors, Nil{})
        got : File & Unit <- H.htry(File, Unit, File.write_bytes(f, bytes))
        viz.rows(p, H.hgive(File, Unit, got), img, (y + 1 : U32), depth, mid, wide)

def viz.write(+name: String, got: Sheet) -> IO(Unit):
  # one sheet as a P6 PPM, the whole canvas
  match got:
    case Sheet{+img, +depth, +mid, +side}:
      do IO<Unit>:
        f : File <- IO.try(File, File.open(name, "w"))
        written : File & Unit <- H.htry(File, Unit, File.write(f,
          ("P6\n" ++ U32.show(side) ++ " " ++ U32.show(side) ++ "\n255\n")))
        viz.rows(U32.to_nat(side), H.hgive(File, Unit, written), img, 0, depth, mid, U32.to_nat(side))

def viz.done.print(+tag: String, +name: String, got: R.Score & Sheet) -> IO(Unit):
  # the answer pair split: the score printed, the sheet written
  match got:
    case (sc, sheet):
      do IO<Unit>:
        IO.print(tag ++ R.score.show(sc) ++ " us")
        viz.write(name, sheet)

# ---- main ------------------------------------------------------------------------

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d09/sample6x6a.txt"), 1000000)
    +w : U32 = grid.width(text)
    +cs : U32 = grid.cells(text)
    +h : U32 = U32.div(cs, w)
    +pw : U32 = (w + 2 : U32)
    +pc : U32 = U32.mul(pw, (h + 2 : U32))
    +depth : Nat = grid.depth(pc)
    # part 2: the repair search, answering the board it found
    searched : Maybe<&1, Array<U32>> = viz.setup.obs(R.p2.obs(R.deduce.board(text), pc), pw, pc, depth, text)
    repaired : Array<U32> = viz.repaired(searched, text)
    # the two sheets: part 1's deduced board, part 2's repaired one,
    # each timed by part 1's own walk (the board answered back for the
    # drawing, so nothing is deduced twice)
    _ : Unit <- viz.done.print("part 1: ", "d09/viz1.ppm",
      viz.board.sheet(R.score.go(U32.to_nat(pc), (R.deduce.board(text), R.Score{0, 0}), pw, 0), "PART 1: ", w, h, pw))
    viz.done.print("part 2: ", "d09/viz2.ppm",
      viz.board.sheet(R.score.go(U32.to_nat(pc), (repaired, R.Score{0, 0}), pw, 0), "PART 2: ", w, h, pw))