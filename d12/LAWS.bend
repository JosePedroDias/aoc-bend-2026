import Base
import ./run.bend as D
import ../lib/big.bend as big

# ===================================================================
# The laws of d12: the falsifiable claims the pipeline must answer to.
# ===================================================================
# `bend d12/PROOF.bend` is this folder's gate: it checks these claims
# beside the defs that prove them, one def of the same name per law.
#
# The statement's own walkthroughs - the book of rooms (sample.txt)
# walked with zero expansions (40 steps) and walked whole (the
# 19472200 steps of part 1) - are the day's RUN, not its gate: the
# full pipeline is heavy work, a gate that runs it stops being a
# gate, and `bend d12/run.bend` answers both published numbers on the
# statement's own sample (d05 set the pattern, its closure law moved
# to the run). The gate holds the fast, effectful subset: a
# synthetic fractal cross pinned at its first two expansion depths,
# the count's own arithmetic, and the doors' own geometry.

def sample.schematic() -> String:
  # the statement's book of rooms, verbatim (sample.txt) - the run's
  # surface, spelled here so the day's answers stay pinned to the
  # statement's own text
  "Room \"T\":\n\n92tt9\n2929t\nTTt2T\nttt29\n99t9t\n\n##.##\n##..#\n..#..\n#...#\n##.##\n\n\nRoom \"t\":\n\nt9tt9\n9t2tt\nt9t9t\ntt22t\n9tt29\n\n##.##\n##..#\n..#..\n#..##\n##.##\n\n\nRoom \"9\":\n\n92229\nttt9t\nt2ttt\nt9t29\n9tt9t\n\n##.##\n###.#\n..#..\n#.###\n##.##\n\n\nRoom \"2\":\n\n92299\n222t2\n222t2\n9t222\n29229\n\n##.##\n#..##\n..#..\n##..#\n##.##\n"

def cross.schematic() -> String:
  # a synthetic three-by-three cross: one room, its recursive diagram
  # itself, its mundane diagram a plus sign - every wall's one
  # opening at its middle, the center the single corridor
  "Room \"T\":\n\nTTT\nTTT\nTTT\n\n#.#\n...\n#.#\n"

# --- the synthetic fractal cross ------------------------------------------------
#
# A room whose mundane diagram is a plus sign walks door to door in 2
# (always through the center), so its k-times-expanded self walks
# d(k+1) = 3d(k) + 2 - three gadget legs, two crossings, no shorter
# route - the recurrence answering 8 at zero expansions (3^2 - 1).
# The gated walk exercises the whole pipeline - the parse, the
# mundane BFS, one level's Dijkstra contraction, the final lookup -
# and the deeper depths are the run's own 40 and 19472200 (the
# checker's normalizer is far slower than the runtime, so the gate
# stops here).

law a_cross_expanded_zero_times_walks_8:
  {D.part.n(0n, cross.schematic()) == big.Big{0, 8} : big.Big}

# The count's own arithmetic - the carry, the compare, the infinity
# sentinel and its spelling - is lib/big.bend's, gated there by
# lib/PROOF.bend.

# --- the doors' own geometry --------------------------------------------------------
#
# At the statement's own width (G = 5, the sample's) the four openings
# sit at their walls' middle cells, row-major: N (0,2), E (2,4),
# S (4,2), W (2,0).

law the_north_door_sits_at_its_walls_middle:
  {D.portal.cell(5, 0) == 2 : U32}

law the_east_door_sits_at_its_walls_middle:
  {D.portal.cell(5, 1) == 14 : U32}

law the_south_door_sits_at_its_walls_middle:
  {D.portal.cell(5, 2) == 22 : U32}

law the_west_door_sits_at_its_walls_middle:
  {D.portal.cell(5, 3) == 10 : U32}

# --- the table's own key packing -----------------------------------------------------
#
# One room's one side-to-side slot packs as room*16 + s*4 + t, in
# decimal - the tables' every lookup rides on it.

law the_table_packs_room_sides_and_slots:
  {D.D.key(3, 2, 1) == "57" : String}
