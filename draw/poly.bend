import Base
import ./draw.bend as D
import ./ppm.bend as P

# The polygon fill demo, and nothing else: three polygons through the
# even-odd scanline - convex, concave, self-crossing. Writes poly.ppm.
#
#   cd draw && bend poly.bend
#   sips -s format png poly.ppm --out poly.png

def scene() -> Image:
  bg : Image = Pix{D.Draw.rgb(16, 20, 28)}
  penta : Image = D.Draw.poly(
    [D.P{50, 40}, D.P{25, 58}, D.P{35, 87}, D.P{65, 87}, D.P{75, 58}],
    8n, 128, bg, D.Draw.rgb(180, 120, 230))
  chev : Image = D.Draw.poly(
    [D.P{110, 42}, D.P{150, 42}, D.P{130, 64}, D.P{150, 86}, D.P{110, 86}, D.P{130, 64}],
    8n, 128, penta, D.Draw.rgb(255, 140, 60))
  D.Draw.poly(
    [D.P{204, 43}, D.P{196, 62}, D.P{176, 64}, D.P{192, 77}, D.P{186, 97},
     D.P{204, 86}, D.P{222, 97}, D.P{216, 77}, D.P{232, 64}, D.P{212, 63}],
    8n, 128, chev, D.Draw.rgb(230, 120, 90))

def main() -> IO(Unit):
  P.ppm.save("poly.ppm", 8n, 128, 256n, scene())
