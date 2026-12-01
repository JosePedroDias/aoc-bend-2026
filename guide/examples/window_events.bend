import Base

# Window event IO: every Event constructor, one branch each, in one
# native window. The window shows the state as its color, and each kind
# of event does its own visible thing:
#
#   Key{code, down}     a key, pressed or let go - presses nudge blue
#   Text{text}          what the keys typed, after Shift, the layout
#                       and any input method: never a control key
#   Press{...}          a pointer button, pressed or let go - presses
#                       nudge green (id, Tool, x, y, time, button too)
#   Move{...}           pointer motion - far too frequent to act on
#   Leave{id}/Lost{id}  the pointer left the window, or vanished
#   Look{dx, dy}        motion deltas while the cursor is grabbed
#   Scroll{...}         a wheel or trackpad scroll - nudges red
#   Focus{on}           the window gained or lost the keyboard focus
#   Close{}             the window should close - answer None
#
# Build and run natively (the JS lane has no windows):
#   bend window_events.bend -o window_events && ./window_events

# Presses bump the state, holds leave it: a tiny pure def, because
# App's tick hands the state over affinely - exactly one use per event
# - so a pick over the state (both branches spending it) is illegal.
def bump(down: Bool) -> U32:
  match down:
    case True{}:
      1
    case False{}:
      0

# The drain: one branch per constructor and no catch-all, so the
# checker lists any Event this misses.
def tick(events: List<Event>, s: U32) -> IO(Maybe<U32>):
  match events:
    case Nil{}:
      IO.pure(Maybe<U32>, Some{s})
    case Con{Key{code, down}, rest}:
      tick(rest, (s + bump(down) : U32))
    case Con{Text{text}, rest}:
      tick(rest, s)
    case Con{Press{id, tool, x, y, time, button, down}, rest}:
      tick(rest, (s + (bump(down) * 256 : U32) : U32))
    case Con{Move{id, tool, x, y, time}, rest}:
      tick(rest, s)
    case Con{Leave{id}, rest}:
      tick(rest, s)
    case Con{Lost{id}, rest}:
      tick(rest, s)
    case Con{Look{dx, dy}, rest}:
      tick(rest, s)
    case Con{Scroll{x, y, dx, dy}, rest}:
      tick(rest, (s + 65536 : U32))
    case Con{Focus{on}, rest}:
      tick(rest, s)
    case Con{Close{}, rest}:
      IO.pure(Maybe<U32>, None{})

def main() -> IO(Unit):
  do IO<Unit>:
    App.run(~U32, ~App{+s => (s, Pix{s}), tick}, "events demo", 256, 256, 0)
