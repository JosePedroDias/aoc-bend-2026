import Base
import ./draw.bend as D
import ../helpers.bend as H

# The PPM shell - the one effectful corner of the export, kept in its
# own file so the library itself stays pure Image -> Image. A screen is
# a square quadtree (2^depth pixels wide), but the picture on it need
# not be square: the header spells the picture's own pixels (wpx wide,
# hpx tall), every row read out of the tree at the canvas width and
# cropped to wpx - a picture no smaller than its canvas is the canvas
# itself, so the square save is the crop one with three equal sides.
#
# A finished picture beside its shape travels as a Sheet.
#
#   P.ppm.save("circle.ppm", 8n, 128, 256n, img)          # the whole canvas
#   P.ppm.save.crop("x.ppm", 8n, 128, 256n, 200n, 100n, img)
#   P.ppm.save.sheet("x.ppm", P.Sheet{...})               # the sheet's own crop

type Sheet is Data:
  # a finished picture beside its shape: the depth/mid of its canvas,
  # its own pixels - never wider than the canvas
  Sheet{img: Image, depth: Nat, mid: U32, wpx: U32, hpx: U32}

def ppm.rows(fuel: Nat, f: File, +img: Image, +y: U32, +depth: Nat, +mid: U32, +wide: Nat, +wpx: Nat) -> IO(Unit):
  # one picture row per step: the canvas row read out of the quadtree,
  # cropped to wpx pixels, written as PPM bytes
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
        ppm.rows(p, H.hgive(File, Unit, got), img, (y + 1 : U32), depth, mid, wide, wpx)

def ppm.save.crop(+name: String, +depth: Nat, +mid: U32, +wide: Nat, +wpx: Nat, +hpx: Nat, img: Image) -> IO(Unit):
  # the picture as a P6 PPM, wpx x hpx and nothing else
  do IO<Unit>:
    f : File <- IO.try(File, File.open(name, "w"))
    got : File & Unit <- H.htry(File, Unit, File.write(f,
      "P6\n" ++ Nat.show(wpx) ++ " " ++ Nat.show(hpx) ++ "\n255\n"))
    ppm.rows(hpx, H.hgive(File, Unit, got), img, 0, depth, mid, wide, wpx)
    IO.print("wrote " ++ name ++ " (" ++ Nat.show(wpx) ++ "x" ++ Nat.show(hpx) ++ ")")

def ppm.save(+name: String, +depth: Nat, +mid: U32, +side: Nat, img: Image) -> IO(Unit):
  # the whole square canvas as a P6 PPM
  ppm.save.crop(name, depth, mid, side, side, side, img)

def ppm.save.sheet(+name: String, got: Sheet) -> IO(Unit):
  # the sheet as a P6 PPM, cropped to its own pixels - the canvas the
  # quadtree spells (mid doubled), the picture its own wpx x hpx of it
  match got:
    case Sheet{+img, +depth, +mid, +wpx, +hpx}:
      +wide : Nat = U32.to_nat((mid + mid : U32))
      ppm.save.crop(name, depth, mid, wide, U32.to_nat(wpx), U32.to_nat(hpx), img)