import Base

# Audio (a silent device on the JS lane) and App.play (drive an App
# headlessly on a list of event frames, no window needed).
# Run: bend audio_and_app.bend
# For the windowed twin, see window_demo.bend and App.run in the cheat sheet.

def wrote(got: Audio & U32) -> IO(Unit):
  match got:
    case (a, n):
      do IO<Unit>:
        IO.print("audio took " ++ U32.show(n) ++ " samples")
        Audio.close(a)

def show_maybe_u32(got: Maybe<&1, U32>) -> IO(Unit):
  match got:
    case Some{value}:
      IO.print("app ended with state " ++ U32.show(value))
    case None{}:
      IO.print("app quit")

# tick: every event brightens the state; Close quits
def tick(events: List<Event>, color: U32) -> IO(Maybe<U32>):
  match events:
    case Nil{}:
      IO.pure(Maybe<U32>, Some{color})
    case Con{Close{}, rest}:
      IO.pure(Maybe<U32>, None{})
    case Con{e, rest}:
      tick(rest, (color + 1 : U32))

def main() -> IO(Unit):
  do IO<Unit>:
    # Audio.open + Audio.write + Audio.close
    a : Audio <- IO.try(Audio, Audio.open(48000))
    got : Audio & U32 <- Audio.write(a, [0.0, 0.25, 0.5, 0.75])
    wrote(got)
    # App.play: constructor literals are positional (Key{code, down})
    frames : List<List<Event>> = [[Key{65, True{}}], [Close{}]]
    got : Maybe<&1, U32> <- App.play(~U32, ~App{+s => (s, Pix{s}), tick}, frames, 0)
    show_maybe_u32(got)
