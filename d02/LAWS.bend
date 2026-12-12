import Base
import ./run.bend as D

# ===================================================================
# The laws of d02: the falsifiable claims the pipeline must answer to.
# ===================================================================
# `bend d02/PROOF.bend` is this folder's gate: it checks these claims
# beside the defs that prove them, one def of the same name per law.
# The prose rules live in the bend repo's pitfalls note (`bend guide pitfalls`); this file holds only what
# a proof can decide.

# Each new waypoint goes on the front while collecting, and the whole
# list is turned around at the end (Base's List.reverse): "roy" reads
# r, o, y - the string's order, which the day's answer will walk.
law the_waypoints_keep_the_strings_order:
  {D.String.wps("roy", Nil{})
   == Con{D.Red{}, Con{D.Orange{}, Con{D.Yellow{}, Nil{}}}} : List<&2, D.WP>}

# Newlines are not waypoints: nothing in them collects.
law nothing_else_is_a_waypoint:
  {D.String.wps("\n\n", Nil{}) == Nil{} : List<&2, D.WP>}

# The sequence repeats: six steps from any waypoint come back to it,
# red and violet wrapping around the ends.
def six_steps(wp: D.WP) -> D.WP:
  D.wp.next(D.wp.next(D.wp.next(
    D.wp.next(D.wp.next(D.wp.next(wp))))))

law the_cycle_repeats:
  {(six_steps(D.Red{}), six_steps(D.Violet{}))
   == (D.Red{}, D.Violet{}) : D.WP & D.WP}

# The distance walks forward around the cycle, wrapping the ends:
# red to violet is the long way (5), violet to red is one wrap (1) -
# not the other way around.
law the_distance_walks_forward_around_the_cycle:
  {(D.distance_to_waypoint(D.Red{}, D.Violet{}), D.distance_to_waypoint(D.Violet{}, D.Red{}))
   == ((5 : U32), (1 : U32)) : U32 & U32}

# A goal already reached is still a goal: reaching for the next r from
# red travels the full round, 6 - not 0.
law a_reached_goal_still_travels_a_full_round:
  {D.distance_to_waypoint(D.Red{}, D.Red{}) == (6 : U32) : U32}

# The sample the puzzle publishes, end to end: starting in red, the
# program obbvb travels 16 - o is one ahead (1), the first b three (3),
# the second b a full round (6), v one back (1), and the last b five (5).
def sample() -> String:
  "obbvb"

def sample_distance() -> U32:
  D.distance_to_goal(D.String.wps(sample(), Nil{}), D.Red{}, 0)

law the_sample_answers:
  {sample_distance() == (16 : U32) : U32}

# ---- part 2: the Elves' trick ----

# The pick is the furthest color from where the robot stands: from red,
# r travels a full round (6), b four, y two - so r wins.
law pick_takes_the_furthest:
  {D.pick(D.Red{}, [D.Red{}, D.Yellow{}, D.Blue{}]) == D.Red{} : D.WP}

# Remove drops exactly the first copy of the pick and keeps the rest.
law remove_drops_the_pick:
  {D.wps.remove([D.Red{}, D.Green{}, D.Red{}], D.Red{})
   == Con{D.Green{}, Con{D.Red{}, Nil{}}} : List<&2, D.WP>}

# The four programs the puzzle works through by hand, end to end: the
# bag is spent on the furthest color each step, starting in red.
law part2_rybryb_travels:
  {D.part2("rybryb") == (32 : U32) : U32}

law part2_vrvbvg_travels:
  {D.part2("vrvbvg") == (33 : U32) : U32}

law part2_groovyyoyo_travels:
  {D.part2("groovyyoyo") == (55 : U32) : U32}

law part2_three_cycles_travel:
  {D.part2("roygbvroygbvroygbv") == (103 : U32) : U32}
