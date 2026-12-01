import Base
import ./draw.bend as D
import ./ppm.bend as P

# The text demo, and nothing else: the stroke-segment font at a few
# scales and weights - every glyph is a few open point paths, so the
# width parameter weighs the letters. Writes text.ppm.
#
#   cd draw && bend text.bend
#   sips -s format png text.ppm --out text.png

def scene() -> Image:
  bg : Image = Pix{D.Draw.rgb(16, 20, 28)}
  l1 : Image = D.Draw.text("AOC 2026", 1, 8n, 128, bg, 64, 30, 3, D.Draw.rgb(255, 176, 32))
  l2 : Image = D.Draw.text("STROKE SEGMENT FONT", 1, 8n, 128, l1, 26, 80, 1, D.Draw.rgb(120, 132, 150))
  l3 : Image = D.Draw.text("WIDTH 2", 2, 8n, 128, l2, 26, 110, 2, D.Draw.rgb(120, 200, 120))
  l4 : Image = D.Draw.text("SCALE 1 2 3", 1, 8n, 128, l3, 26, 150, 2, D.Draw.rgb(230, 120, 90))
  D.Draw.text("!?.,+-/:=()", 1, 8n, 128, l4, 26, 190, 2, D.Draw.rgb(150, 160, 180))

def main() -> IO(Unit):
  P.ppm.save("text.ppm", 8n, 128, 256n, scene())
