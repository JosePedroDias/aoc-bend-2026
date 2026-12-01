import Base

# How a window's CONTENTS are affected in Bend: they aren't.
# There are no draw calls; Window.frame's image argument IS the contents.
# Each frame you build a fresh Image quadtree (a pure value) and hand it
# over. Pix{color} paints its whole square; Qua{tl, tr, bl, br} splits it.
# "Drawing" is recursion over that tree, in parallel if you like.
#
# Build and run natively (the JS lane has no windows):
#   bend window_animate.bend -o window_animate && ./window_animate

# a 2^depth x 2^depth checkerboard (depth 3 in a 256px window: 32px cells);
# +depth and +on: the tree reads each more than once, and Nat/Bool are Data
def checker(+depth: Nat, +on: Bool) -> Image:
  match depth:
    case 0n:
      Pix{Bool.pick(U32, on, 1052688, 15263976)}
    case 1n+p:
      Qua{checker(p, on), checker(p, Bool.not(on)),
          checker(p, Bool.not(on)), checker(p, on)}

# frame hands back the window, the image it showed, and the frame's events;
# split the triple in one helper, as always
def step_frame(got: Window & Image & List<Event>) -> IO(Window):
  match got:
    case (w, img, events):
      IO.pure(Window, w)

# one frame per fuel step: build the image, swap it in, then IO.sleep holds
# it on screen (Window.frame alone paces to vsync, far too fast to see),
# then flip the parity and repeat. Every "change to the window" here is a
# new Image value.
def animate(fuel: Nat, got: Window & Bool) -> IO(Unit):
  match fuel got:
    case 0n, (w, on):
      Window.close(w)
    case 1n+p, (w, +on):
      do IO<Unit>:
        img : Image = checker(3n, on)
        got2 : Window & Image & List<Event> <- Window.frame(w, img)
        w2 : Window <- step_frame(got2)
        IO.sleep(250)
        animate(p, (w2, Bool.not(on)))

def main() -> IO(Unit):
  do IO<Unit>:
    w : Window <- IO.try(Window, Window.open("contents demo", 256, 256))
    animate(10n, (w, False{}))
    IO.print("done: 10 frames of pure images")
