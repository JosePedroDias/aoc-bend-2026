import Base

# ===================================================================
# The breadth-first closure as one skeleton.
# ===================================================================
# Six walks across the days (d05's displays, d06's lights, d10's cells,
# d12's two boards) are the same loop: the frontier expanded one level
# a step, the fresh finds kept one deeper, an empty frontier the
# fixpoint, and the answer read out of the state there. What differs is
# the state the walk threads (each day's own tuple or record), the
# ladder that offers one find (each day's own algebra), and the answer
# itself - so those two travel as ~ templates, inlined per call (bend
# guide pitfalls, runtime rule 3), and the loop is written once.
#
# The state travels beside its own frontier's verdict, as one pair:
# a reusable binding over a ~ type is refused (+ is Data only), so the
# verdict cannot be let apart from the state it is about - ~step
# answers them together, the next level's pair in one call. ~step
# expands one level at the depth fresh finds land (the day seeds it:
# d06's seeds answer 0, so its levels start one deeper at 1; d10's own
# robot starts the walk, so its levels start at 0), the verdict
# computed on the state it just built; a ladder's static data - d10's
# region width, d05's button list - rides inside the state itself,
# read by the ladder, because a ~ template cannot close over the
# caller's runtime values. ~done answers the state; both exits answer
# it, and the fuel need only outlast the levels that admit, so the 0n
# branch is dead. The caller seeds the first verdict on its own seed
# state (it built the frontier; it knows it admits).
#
# The state never comes apart inside the loop - only ~step looks at it
# - so the days' affine tuple surgery stays in their own adapters.
# Import as `search` (d06 and d10 own the bfs name already).
#
# Distilled from d06's bfs.round (which now runs on it), d05's p2.round
# and d10's bfs.round - the last two are the same shape and follow once
# their ladders' static data (d05's button list, d10's region width)
# moves into the state a ~step reads, for a ~ template cannot close over
# the caller's runtime values; d12's two record-shaped rounds may follow.
# The laws live in lib/LAWS.bend, gated by `bend lib/PROOF.bend`.

def round(~S: Type, ~R: Type,
  ~step: U32 -> S -> (Bool & S), ~done: S -> R,
  fuel: Nat, +depth: U32, got: Bool & S) -> R:
  # the closure, one level per fuel: each level expands its frontier
  # through ~step at the depth fresh finds land, the depth one deeper
  # each level; an empty frontier is the fixpoint, ~done its answer
  match fuel got:
    case 0n, (_, s):
      done(s)          # dead: the fuel always outlasts the walk
    case 1n+k, (True{}, s):
      done(s)          # the level before admitted nothing: the fixpoint
    case 1n+k, (False{}, s):
      round(~S, ~R, ~step, ~done, k, (depth + 1 : U32), step(depth, s))