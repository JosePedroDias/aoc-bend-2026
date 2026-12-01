import Base
import ./draw.bend as D
import ../helpers.bend as H

# The PPM shell - the one effectful corner of the export, kept in its
# own file so the library itself stays pure Image -> Image. A square
# screen of 2^depth pixels writes as a binary P6: the header, then
# every row's bytes through the library's readouts.
#
#   P.ppm.save("circle.ppm", 8n, 128, 256n, img)

def ppm.rows(fuel: Nat, f: File, name: String, +img: Image, +y: U32, +depth: Nat, +mid: U32, +width: Nat) -> IO(Unit):
  match fuel:
    case 0n:
      do IO<Unit>:
        File.close(f)
        IO.print("wrote " ++ name ++ " (" ++ Nat.show(width) ++ "x" ++ Nat.show(width) ++ ")")
    case 1n+p:
      do IO<Unit>:
        path : List<&2, Bool> = D.Draw.path(depth, y, mid)
        colors : List<&2, U32> = D.Draw.row(path, img, width)
        bytes : List<&2, U32> = D.Draw.row.bytes(colors, Nil{})
        got : File & Unit <- H.htry(File, Unit, File.write_bytes(f, bytes))
        ppm.rows(p, H.hgive(File, Unit, got), name, img, (y + 1 : U32), depth, mid, width)

def ppm.save(+name: String, +depth: Nat, +mid: U32, +width: Nat, img: Image) -> IO(Unit):
  do IO<Unit>:
    f : File <- IO.try(File, File.open(name, "w"))
    got : File & Unit <- H.htry(File, Unit, File.write(f,
      "P6\n" ++ Nat.show(width) ++ " " ++ Nat.show(width) ++ "\n255\n"))
    ppm.rows(width, H.hgive(File, Unit, got), name, img, 0, depth, mid, width)
