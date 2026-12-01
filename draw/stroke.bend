import Base
import ./draw.bend as D
import ./ppm.bend as P

# The stroke demo, and nothing else: the same triangle at width 1 and
# width 3, a square at width 2, a thin hexagon, one thick diagonal.
# Writes stroke.ppm.
#
#   cd draw && bend stroke.bend
#   sips -s format png stroke.ppm --out stroke.png

def scene() -> Image:
  bg : Image = Pix{D.Draw.rgb(16, 20, 28)}
  tri1 : Image = D.Draw.stroke(
    [D.P{30, 40}, D.P{70, 40}, D.P{50, 75}],
    1, 8n, 128, bg, D.Draw.rgb(235, 235, 235))
  tri3 : Image = D.Draw.stroke(
    [D.P{110, 40}, D.P{150, 40}, D.P{130, 75}],
    3, 8n, 128, tri1, D.Draw.rgb(90, 200, 110))
  squ2 : Image = D.Draw.stroke(
    [D.P{180, 40}, D.P{230, 40}, D.P{230, 90}, D.P{180, 90}],
    2, 8n, 128, tri3, D.Draw.rgb(90, 130, 230))
  hex1 : Image = D.Draw.stroke(
    [D.P{40, 140}, D.P{65, 128}, D.P{90, 140}, D.P{90, 168}, D.P{65, 180}, D.P{40, 168}],
    1, 8n, 128, squ2, D.Draw.rgb(230, 140, 200))
  D.Draw.stroke(
    [D.P{130, 130}, D.P{210, 210}],
    4, 8n, 128, hex1, D.Draw.rgb(255, 176, 32))

def main() -> IO(Unit):
  P.ppm.save("stroke.ppm", 8n, 128, 256n, scene())
