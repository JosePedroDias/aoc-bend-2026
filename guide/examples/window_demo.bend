import Base

# Window effects. The JS lane (plain `bend window_demo.bend`) always fails:
#   Window.open: no display (build a native binary with bend <file> -o <out> ...)
# Build and run natively from a desktop session:
#   bend window_demo.bend -o window_demo && ./window_demo

def after_frame(got: Window & Image & List<Event>) -> IO(Window):
  match got:
    case (w, img, events):
      do IO<Window>:
        IO.print("frame done")
        return w

def main() -> IO(Unit):
  do IO<Unit>:
    w : Window <- IO.try(Window, Window.open("cheat sheet test", 256, 256))
    w : Window <- Window.set_title(w, "renamed")
    # draw one frame; parks until the next frame's events arrive
    got : Window & Image & List<Event> <- Window.frame(w, Pix{3368703})
    w : Window <- after_frame(got)
    IO.sleep(1000)
    Window.close(w)
    IO.print("window done")
