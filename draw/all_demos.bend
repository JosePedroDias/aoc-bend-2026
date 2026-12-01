import Base
import ./pixel.bend as PX
import ./poly.bend as PO
import ./stroke.bend as ST
import ./text.bend as TE
import ./circle.bend as CI

# Every demo in one native window: each scene holds until a key press
# advances to the next, and the last press closes the window. Matches
# choose the scene - never picks, which would eagerly build all five
# scenes every frame. Native lane only:
#
#   bend draw/all_demos.bend -o draw/all_demos && ./draw/all_demos

type Slot is Data:
  S0{}
  S1{}
  S2{}
  S3{}
  S4{}

def scene.at(s: Slot) -> Image:
  match s:
    case S0{}:
      PX.scene()
    case S1{}:
      PO.scene()
    case S2{}:
      ST.scene()
    case S3{}:
      TE.scene()
    case S4{}:
      CI.scene()

def advance(s: Slot) -> Maybe<Slot>:
  match s:
    case S0{}:
      Some{S1{}}
    case S1{}:
      Some{S2{}}
    case S2{}:
      Some{S3{}}
    case S3{}:
      Some{S4{}}
    case S4{}:
      None{}

def on.press(down: Bool, s: Slot) -> IO(Maybe<Slot>):
  match down:
    case True{}:
      IO.pure(Maybe<Slot>, advance(s))
    case False{}:
      IO.pure(Maybe<Slot>, Some{s})

def tick(events: List<Event>, s: Slot) -> IO(Maybe<Slot>):
  match events:
    case Nil{}:
      IO.pure(Maybe<Slot>, Some{s})
    case Con{Close{}, rest}:
      IO.pure(Maybe<Slot>, None{})
    case Con{Key{code, down}, rest}:
      on.press(down, s)
    case Con{e, rest}:
      tick(rest, s)

def main() -> IO(Unit):
  do IO<Unit>:
    App.run(~Slot, ~App{+s => (s, scene.at(s)), tick}, "all demos", 256, 256, S0{})
