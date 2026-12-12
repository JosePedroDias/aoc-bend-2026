import Base
import ../helpers.bend as H

# The P3 animation shell - the ASCII corner of the export, kept beside
# ppm.bend's binary one. A frame is text: the P3 header, then pixel-rows
# spelled as color runs ("R G B " once per pixel), so a frame builder
# needs just one string op - pre, a prepend in order, linear, no
# appends - and the writer that hammers the same row out n times.
#
# The frames land one file per image: ffmpeg's %04d pattern, so the
# frame number is spelled as exactly four digits, under the input's
# own basename - folder.of walks a path apart into its directory plus
# its extension-less name - in a folder mkdir -p carries.
#
#   anim.writen(8n, f, line)                 # a cell-row's 8 pixel-rows
#   anim.runs(U32.to_nat(k), "36 41 47 ", "")  # a color run k pixels long
#   +folder : String = anim.folder.of(path)
#   anim.mkdir(folder ++ "/phase")
#
# Distilled from d10's and d12's viz, which each carried this whole
# kit. The pure walks are law-gated in LAWS.bend; the two effectful
# corners (writen, mkdir) only typecheck, like ppm.save.

def pre(s: String, acc: String) -> String:
  # s's chars consed onto acc's front: s prepended, in order (the frame
  # builder's only string op - linear, no appends)
  match s:
    case SNil{}:
      acc
    case SCon{h, t}:
      SCon{h, pre(t, acc)}

def runs(fuel: Nat, +color: String, acc: String) -> String:
  # the color prepended once per pixel of the block's side
  match fuel:
    case 0n:
      acc
    case 1n+q:
      runs(q, color, pre(color, acc))

def writen(fuel: Nat, f: File, +line: String) -> IO(File):
  # the same pixel-row written fuel times, the handle handed back
  match fuel:
    case 0n:
      IO.pure(File, f)
    case 1n+q:
      do IO<File>:
        got : File & Unit <- H.htry(File, Unit, File.write(f, line))
        writen(q, H.hgive(File, Unit, got), line)

def rev.go(s: String, acc: List<&2, Char>) -> List<&2, Char>:
  # the string's chars consed onto the bag, reversed
  match s:
    case SNil{}:
      acc
    case SCon{h, t}:
      rev.go(t, Con{h, acc})

def rev(s: String) -> String:
  # the string turned around
  String.from_list(rev.go(s, Nil{}))

def folder.end(name: String, ext: String) -> String:
  # the walk's verdict: the segment before the last dot when there was
  # one, the whole segment when there was none (both collected
  # reversed: they turn around here)
  match ext:
    case SNil{}:
      rev(name)
    case SCon{c, t}:
      rev(ext)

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
      folder.dir.go(t, SNil{}, (acc ++ rev(seg) ++ "/"))
    case SCon{h, t}:
      folder.dir.go(t, SCon{h, seg}, acc)

def folder.dir(path: String) -> String:
  # the input's directory, through the last slash ("" when none)
  folder.dir.go(path, SNil{}, "")

def folder.of(+path: String) -> String:
  # the frames' folder: the input's own directory, the basename without
  # its extension - the frames sit beside their input
  (folder.dir(path) ++ folder.go(path, (SNil{}, SNil{})))

def digit(+k: U32, +pow: U32) -> Char:
  # one decimal digit of k / pow, as a char
  Chr{(48 + U32.mod(U32.div(k, pow), 10) : U32)}

def d4(+k: U32) -> String:
  # the frame number as exactly four digits - ffmpeg's %04d pattern
  SCon{digit(k, 1000), SCon{digit(k, 100), SCon{digit(k, 10), SCon{digit(k, 1), SNil{}}}}}

def mkdir(+dir: String) -> IO(Unit):
  # the frames' folder created (mkdir -p carries the parent)
  do IO<Unit>:
    mk : Result<&1, &1, U32 & String, U32 & (String & String)> <- Process.run("/bin/mkdir", ["-p", dir], "", 4096, 5000)
    IO.pure(Unit, Unit{})