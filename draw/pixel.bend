import Base
import ./draw.bend as D

# The pixel demo, and nothing else: three pixels set, then read back
# with Draw.get and printed - the read is the demo, no PPM involved.
#
#   cd draw && bend pixel.bend

def white() -> U32:
  D.Draw.rgb(255, 255, 255)

def amber() -> U32:
  D.Draw.rgb(255, 176, 32)

def scene() -> Image:
  sky : Image = Pix{D.Draw.rgb(0, 0, 0)}
  p1 : Image = D.Draw.pixel(8n, 128, sky, 20, 21, white())
  p2 : Image = D.Draw.pixel(8n, 128, p1, 60, 90, amber())
  D.Draw.pixel(8n, 128, p2, 200, 200, white())

def main() -> IO(Unit):
  do IO<Unit>:
    +img : Image = scene()
    IO.print("set three, read four:")
    IO.print("get (20, 21)   -> " ++ U32.show(D.Draw.get(8n, 128, img, 20, 21)))
    IO.print("get (60, 90)   -> " ++ U32.show(D.Draw.get(8n, 128, img, 60, 90)))
    IO.print("get (200, 200) -> " ++ U32.show(D.Draw.get(8n, 128, img, 200, 200)))
    IO.print("get (19, 21)   -> " ++ U32.show(D.Draw.get(8n, 128, img, 19, 21)))
