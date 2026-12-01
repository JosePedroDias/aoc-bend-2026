import Base
import ./draw.bend as D
import ./ppm.bend as P

# The circle demo, and nothing else - and the point of it: a circle IS
# a polygon here. The filled disc is Draw.poly over the generated
# points; the rings are Draw.stroke over the same generator, at two
# widths. Writes circle.ppm.
#
#   cd draw && bend circle.bend
#   sips -s format png circle.ppm --out circle.png

def scene() -> Image:
  bg : Image = Pix{D.Draw.rgb(16, 20, 28)}
  disc : Image = D.Draw.poly(D.Draw.circle.points(64, 128, 40),
    8n, 128, bg, D.Draw.rgb(220, 80, 80))
  ring2 : Image = D.Draw.stroke(D.Draw.circle.points(170, 128, 44),
    2, 8n, 128, disc, D.Draw.rgb(120, 220, 220))
  dot : Image = D.Draw.poly(D.Draw.circle.points(120, 50, 14),
    8n, 128, ring2, D.Draw.rgb(90, 200, 110))
  D.Draw.stroke(D.Draw.circle.points(210, 60, 20),
    1, 8n, 128, dot, D.Draw.rgb(230, 140, 200))

def main() -> IO(Unit):
  P.ppm.save("circle.ppm", 8n, 128, 256n, scene())
