import Base

import ../helpers.bend as H
import ./run.bend as D

# d10/viz.bend — the broadcast, animated.
#
# Given an expanse (default the statement's sample), for every region:
# solve part 2 (run.bend's A*), take the region's instruction word, and
# write one PPM frame per step - frame 0 the start, one frame per
# instruction, a final frame every robot seated. The frames land under
# the input's basename, one subfolder per region:
#
#   bend d10/viz.bend                     # the sample -> d10/sample/rN/0000.ppm...
#   bend d10/viz.bend d10/input.txt       # the real input -> d10/input/rN/...
#
# Then let ffmpeg read the PPMs straight (it parses P3 natively) - the
# png step is optional, ffmpeg never needs it:
#
#   ffmpeg -framerate 3 -i d10/sample/r1/%04d.ppm -vf "split[a][b];[a]palettegen[p];[b][p]paletteuse" -loop 0 r1.gif
#   ffmpeg -framerate 3 -i d10/sample/r1/%04d.ppm -pix_fmt yuv420p r1.mp4
#   ffmpeg -i d10/sample/r1/%04d.ppm png/%04d.png   # pngs, if wanted
#
# All regions at once - every region frozen at its seated final frame
# while the deep ones dance on (xstack tiles them, tpad pads the short
# ones to the longest: 470 frames at 3 fps):
#
#   ffmpeg -framerate 3 -i d10/input/r1/%04d.ppm -i d10/input/r2/%04d.ppm -i d10/input/r3/%04d.ppm \
#            -i d10/input/r4/%04d.ppm -i d10/input/r5/%04d.ppm -filter_complex \
#     "[0:v]tpad=stop_mode=clone:stop_duration=146[a0];[1:v]tpad=stop_mode=clone:stop_duration=148[a1];\
#      [2:v]tpad=stop_mode=clone:stop_duration=147.334[a2];[3:v]tpad=stop_mode=clone:stop_duration=130.334[a3];\
#      [a0][a1][a2][a3][4:v]xstack=inputs=5:layout=0_0|w0_0|w0+w1_0|0_h0|w3_h0[v]" \
#     -map "[v]" -pix_fmt yuv420p d10/input/all.mp4
#
# The frame scale is 8 pixels per cell (icy blue paths, dark crystals,
# warm shelters, red robots); an instruction per frame at 3 fps shows
# the broadcast's dance - robots waiting behind crystals, a robot
# pacing off its shelter and back. A letter strip runs along each
# tile's bottom: the movement that produced this frame, spelled as a
# pixel glyph (U/D/L/R, a solid block for the start frame).

# ---- the small kit -----------------------------------------------------------------

def viz.dir(lc: Char) -> U32:
  # the letter's number for the move
  match lc:
    case 'U':
      0
    case 'D':
      1
    case 'L':
      2
    case _:
      3

def viz.digit(+k: U32, +pow: U32) -> Char:
  # one decimal digit of k / pow, as a char
  Chr{(48 + U32.mod(U32.div(k, pow), 10) : U32)}

def viz.d4(+k: U32) -> String:
  # the frame number as exactly four digits - ffmpeg's %04d pattern
  SCon{viz.digit(k, 1000), SCon{viz.digit(k, 100), SCon{viz.digit(k, 10), SCon{viz.digit(k, 1), SNil{}}}}}

def folder.end(name: String, ext: String) -> String:
  # the walk's verdict: the segment before the last dot when there was
  # one, the whole segment when there was none (both collected
  # reversed: they turn around here)
  match ext:
    case SNil{}:
      D.bc.rev(name, SNil{})
    case SCon{c, t}:
      D.bc.rev(ext, SNil{})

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
      folder.dir.go(t, SNil{}, (acc ++ D.bc.rev(seg, SNil{}) ++ "/"))
    case SCon{h, t}:
      folder.dir.go(t, SCon{h, seg}, acc)

def folder.dir(path: String) -> String:
  # the input's directory, through the last slash ("" when none)
  folder.dir.go(path, SNil{}, "")

def folder.of(+path: String) -> String:
  # the frames' folder: the input's own directory, the basename without
  # its extension - the frames sit beside their input, inside d10
  (folder.dir(path) ++ folder.go(path, (SNil{}, SNil{})))

def viz.robset(key: String, acc: Set()) -> Set():
  # the robots' cells as a set - the key IS their positions, one Char
  # each, the sets' own single-Char keys
  match key:
    case SNil{}:
      acc
    case SCon{Chr{c}, t}:
      viz.robset(t, Set.add(acc, D.key.of(c)))

def viz.len(s: String, acc: U32) -> U32:
  # the string's length
  match s:
    case SNil{}:
      acc
    case SCon{h, t}:
      viz.len(t, (acc + 1 : U32))

def viz.chars(robots: List<&2, U32>, acc: List<&2, Char>) -> List<&2, Char>:
  # the robots' positions as a char bag (reversed: the key turns it
  # around)
  match robots:
    case Nil{}:
      acc
    case Con{r, t}:
      viz.chars(t, Con{Chr{r}, acc})

# ---- the frame: one P3 pixmap of the region ----------------------------------------

def viz.cell.shelter(got: Set() & Bool) -> String:
  # the shelter verdict: a shelter cell warm against the ice
  match got:
    case (_, True{}):
      "255 150 40 "
    case (_, False{}):
      "170 200 218 "

def viz.cell.rob(shelters: Set(), +i: U32, got: Set() & Bool) -> String:
  # the robot verdict: a robot drawn over its cell
  match got:
    case (_, True{}):
      "178 24 24 "
    case (_, False{}):
      viz.cell.shelter(Set.has(shelters, D.key.of(i)))

def viz.cell.wall(shelters: Set(), robset: Set(), +i: U32, got: Set() & Bool) -> String:
  # the crystal verdict: a crystal dark
  match got:
    case (_, True{}):
      "34 40 52 "
    case (_, False{}):
      viz.cell.rob(shelters, i, Set.has(robset, D.key.of(i)))

def viz.cell(walls: Set(), shelters: Set(), robset: Set(), +i: U32) -> String:
  # the cell's color: crystal, robot, shelter or path
  viz.cell.wall(shelters, robset, i, Set.has(walls, D.key.of(i)))

def viz.pre(s: String, acc: String) -> String:
  # s's chars consed onto acc's front: s prepended, in order (the frame
  # builder's only string op - linear, no appends)
  match s:
    case SNil{}:
      acc
    case SCon{h, t}:
      SCon{h, viz.pre(t, acc)}

def viz.pixel(fuel: Nat, +color: String, acc: String) -> String:
  # the cell's color prepended once per pixel of its square (scale 8):
  # eight runs in order
  match fuel:
    case 0n:
      acc
    case 1n+q:
      viz.pixel(q, color, viz.pre(color, acc))

def viz.cell.run(walls: Set(), shelters: Set(), robset: Set(), +i: U32) -> String:
  # the cell's 8-pixel color run
  viz.pixel(8n, viz.cell(walls, shelters, robset, i), "")

def viz.cells(fuel: Nat, +walls: Set(), +shelters: Set(), +robset: Set(), +i: U32, acc: String) -> String:
  # one cell-row's pixels: each cell's run prepended, the cells walked
  # backwards so the row comes out forward
  match fuel:
    case 0n:
      acc
    case 1n+q:
      viz.cells(q, walls, shelters, robset, (i - 1 : U32), viz.pre(viz.cell.run(walls, shelters, robset, i), acc))

def viz.writen(fuel: Nat, f: File, +line: String) -> IO(File):
  # the same pixel-row written fuel times (the cell-row's 8), the
  # handle handed back
  match fuel:
    case 0n:
      IO.pure(File, f)
    case 1n+q:
      do IO<File>:
        got : File & Unit <- H.htry(File, Unit, File.write(f, line))
        viz.writen(q, H.hgive(File, Unit, got), line)

def viz.rows(fuel: Nat, f: File, +walls: Set(), +shelters: Set(), +robset: Set(), +w: U32, +i: U32) -> IO(File):
  # the region's cell-rows (i the row's LAST cell index): one
  # pixel-row built per cell-row - its cells' runs prepended, walked
  # backwards so the row comes out forward - written 8 times, the
  # handle handed back
  match fuel:
    case 0n:
      IO.pure(File, f)
    case 1n+q:
      do IO<File>:
        line : String = viz.pre("\n", viz.cells(U32.to_nat(w), walls, shelters, robset, i, ""))
        f2 : File <- viz.writen(8n, f, line)
        viz.rows(q, f2, walls, shelters, robset, w, (i + w : U32))

# ---- the letter strip: the last movement, spelled -------------------------------

def viz.glyph(lc: Char) -> String:
  # the letter's 5x7 stroke map, 35 chars, '1' a stroke; the default
  # case the solid start block (frame zero has no movement yet)
  match lc:
    case 'U':
      ("10001" ++ "10001" ++ "10001" ++ "10001" ++ "10001" ++ "10001" ++ "01110")
    case 'D':
      ("11110" ++ "10001" ++ "10001" ++ "10001" ++ "10001" ++ "10001" ++ "11110")
    case 'L':
      ("11100" ++ "10000" ++ "10000" ++ "10000" ++ "10000" ++ "10000" ++ "11111")
    case 'R':
      ("11110" ++ "10001" ++ "10001" ++ "11110" ++ "10100" ++ "10010" ++ "10001")
    case _:
      ("11111" ++ "11111" ++ "11111" ++ "11111" ++ "11111" ++ "11111" ++ "11111")

def viz.glyph.five(s: String) -> String & String:
  # five chars off the glyph's front, the rest beside
  match s:
    case SCon{a, SCon{b, SCon{c, SCon{d, SCon{e, r}}}}}:
      (SCon{a, SCon{b, SCon{c, SCon{d, SCon{e, SNil{}}}}}}, r)
    case _:
      ("", SNil{})    # dead: the glyph is whole

def viz.bit(c: Char, bg: String) -> String:
  # the glyph bit's color: a stroke or the background
  match c:
    case '1':
      "235 240 245 "
    case _:
      bg

def viz.bits(row: String, +bg: String, acc: String) -> String:
  # the glyph row's five bits, each a 2px run, the row walked backwards
  # (already reversed) so the strip comes out forward
  match row:
    case SNil{}:
      acc
    case SCon{c, t}:
      viz.bits(t, bg, viz.pixel(2n, viz.bit(c, bg), acc))

def viz.strip.line(row: String, +w: U32) -> String:
  # one glyph row drawn: each bit 2px, the ten pixels centered in the
  # tile's width, a run of background on either side
  +wid : U32 = (w * 8 : U32)
  +ox : U32 = U32.div((wid - 10 : U32), 2)
  +tx : U32 = ((wid - 10 : U32) - ox : U32)
  viz.pixel(U32.to_nat(ox), "16 20 26 ", viz.bits(D.bc.rev(row, SNil{}), "16 20 26 ", viz.pixel(U32.to_nat(tx), "16 20 26 ", "")))

def viz.strip.rows(fuel: Nat, f: File, g: String, +w: U32) -> IO(File):
  # the glyph's seven rows, each a pixel-row drawn and written twice
  # (the strip is two cell-rows tall)
  match fuel g:
    case 0n, _:
      IO.pure(File, f)
    case 1n+q, SCon{a, SCon{b, SCon{c, SCon{d, SCon{e, r}}}}}:
      do IO<File>:
        f2 : File <- viz.writen(2n, f, viz.strip.line(SCon{a, SCon{b, SCon{c, SCon{d, SCon{e, SNil{}}}}}}, w))
        viz.strip.rows(q, f2, r, w)
    case 1n+q, _:
      IO.pure(File, f)          # dead: the glyph is seven rows

def viz.strip(f: File, g: String, +w: U32) -> IO(File):
  # the letter strip under the tile: a background line, the seven glyph
  # rows doubled, a background line - sixteen pixel-rows in all
  do IO<File>:
    f1 : File <- viz.writen(1n, f, viz.pre("\n", viz.pixel(U32.to_nat((w * 8 : U32)), "16 20 26 ", "")))
    f2 : File <- viz.strip.rows(7n, f1, g, w)
    viz.writen(1n, f2, viz.pre("\n", viz.pixel(U32.to_nat((w * 8 : U32)), "16 20 26 ", "")))

# ---- the writer ---------------------------------------------------------------------

def viz.path(+folder: String, +r: U32, +k: U32) -> String:
  # the frame's file name: folder/rN/DDDD.ppm, the region and frame
  # numbers 1-based and 4-digit
  (folder ++ "/r" ++ U32.show((r + 1 : U32)) ++ "/" ++ viz.d4(k) ++ ".ppm")

def viz.write(path: String, walls: Set(), shelters: Set(), robset: Set(), +w: U32, +rows: U32, last: Char) -> IO(Unit):
  # the frame file: the P3 header (8 pixels per cell, the letter strip
  # two cells tall), then the pixel-rows, then the strip, the handle
  # closed
  do IO<Unit>:
    f : File <- IO.try(File, File.open(path, "w"))
    head : File & Unit <- H.htry(File, Unit, File.write(f, ("P3\n" ++ U32.show((w * 8 : U32)) ++ " " ++ U32.show(((rows + 2 : U32) * 8 : U32)) ++ "\n255\n")))
    f2 : File <- viz.rows(U32.to_nat(rows), H.hgive(File, Unit, head), walls, shelters, robset, w, (w - 1 : U32))
    f3 : File <- viz.strip(f2, viz.glyph(last), w)
    File.close(f3)

def viz.frame.write(+folder: String, +r: U32, +k: U32, +walls: Set(), +shelters: Set(), +w: U32, +rows: U32, +key: String, last: Char) -> IO(Unit):
  # the frame written (the robots' cells a set, the last movement spelled)
  viz.write(viz.path(folder, r, k), walls, shelters, viz.robset(key, Set.new()), w, rows, last)

# ---- the replay ----------------------------------------------------------------------

def viz.frames(fuel: Nat, +folder: String, +r: U32, +k: U32, +shelters: Set(), +w: U32, +rows: U32, word: String, last: Char, got: Set() & String) -> IO(Unit):
  # the word replayed: frame k from the state (the walls beside the
  # key, handed back by every move) with the last movement spelled
  # under it, the state moved under the word's next letter, the walk
  # going on - the SNil case writes the final frame (every robot
  # seated) and stops
  match fuel word got:
    case 0n, _, _:
      IO.pure(Unit, Unit{})                  # dead: the fuel bounds the frames
    case 1n+q, SNil{}, (walls, key):
      viz.frame.write(folder, r, k, walls, shelters, w, rows, key, last)
    case 1n+q, SCon{+lc, +t}, (+walls, +key):
      do IO<Unit>:
        viz.frame.write(folder, r, k, walls, shelters, w, rows, key, last)
        viz.frames(q, folder, r, (k + 1 : U32), shelters, w, rows, t, lc, D.bc.move(walls, w, key, viz.dir(lc)))

def viz.mkdir(+folder: String, +r: U32) -> IO(Unit):
  # the region's frame folder created (mkdir -p carries the parent)
  do IO<Unit>:
    mk : Result<&1, &1, U32 & String, U32 & (String & String)> <- Process.run("/bin/mkdir", ["-p", (folder ++ "/r" ++ U32.show((r + 1 : U32)))], "", 4096, 5000)
    IO.pure(Unit, Unit{})

# ---- the regions ----------------------------------------------------------------------

def viz.region.launch(+walls: Set(), +shelters: Set(), robots: List<&2, U32>, +w: U32, +folder: String, +r: U32, +word: String) -> IO(Unit):
  # the region's rows counted off the walls' largest index, the start
  # key spelled from the robots, the folder made, the frames written
  do IO<Unit>:
    rows : U32 = ((U32.div(D.bc.cap(Set.to_list(walls), 0), w) + 1 : U32))
    bag : List<&2, Char> = viz.chars(robots, Nil{})
    key : String = D.bc.key.of(bag, SNil{})
    viz.mkdir(folder, r)
    viz.frames(U32.to_nat((viz.len(word, 0) + 1 : U32)), folder, r, 0, shelters, w, rows, word, Chr{0}, (walls, key))

def viz.region.robots(+walls: Set(), +shelters: Set(), rest: List<&2, U32> & U32, +folder: String, +r: U32, +word: String) -> IO(Unit):
  # the robots beside the width: the launch
  match rest:
    case (robots, w):
      viz.region.launch(walls, shelters, robots, w, folder, r, word)

def viz.region.built(+walls: Set(), rest: Set() & List<&2, U32> & U32, +folder: String, +r: U32, +word: String) -> IO(Unit):
  # the shelters beside the rest: staged, one plain pair per def
  match rest:
    case (shelters, rest2):
      viz.region.robots(walls, shelters, rest2, folder, r, word)

def viz.region.setup(got: Set() & Set() & List<&2, U32> & U32, +folder: String, +r: U32, +word: String) -> IO(Unit):
  # the built region: its walls beside the rest
  match got:
    case (walls, rest):
      viz.region.built(walls, rest, folder, r, word)

def viz.region(fuel: Nat, +folder: String, +text: String, +r: U32) -> IO(Unit):
  # every region: its word spelled, its frames written, the summary
  # printed, the walk going on
  match fuel:
    case 0n:
      IO.pure(Unit, Unit{})
    case 1n+q:
      do IO<Unit>:
        +word : String = D.region.word.at(text, r)
        IO.print("region " ++ U32.show((r + 1 : U32)) ++ ": " ++ U32.show(viz.len(word, 0)) ++ " instructions, " ++ U32.show((viz.len(word, 0) + 1 : U32)) ++ " frames\n")
        viz.region.setup(D.region.build(D.region.at(text, r)), folder, r, word)
        viz.region(q, folder, text, (r + 1 : U32))

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +path : String = H.input_path(args, "d10/sample.txt")
    +text : String <- H.read_file(path, 100000)
    +folder : String = folder.of(path)
    IO.print("frames under " ++ folder ++ "/rN/\n")
    viz.region(U32.to_nat(D.regions.count(text)), folder, text, 0)
