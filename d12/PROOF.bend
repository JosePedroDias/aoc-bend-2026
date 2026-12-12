import Base
import ./LAWS.bend as L

# ===================================================================
# The proofs of the laws in LAWS.bend, and this folder's own gate.
# ===================================================================
# Each law is a closed computation: both sides normalize to the same
# term, so reflexivity ({==}) proves it. `bend d12/PROOF.bend` checks
# the day and what it imports - run it when d12 changes. The
# statement's own walkthroughs live in the day's run
# (`bend d12/run.bend` answers the published 40 and 19472200 on the
# statement's sample) - the gate holds the fast subset only.

# --- the synthetic fractal cross ---

def L.a_cross_expanded_zero_times_walks_8():
  {==}

# --- the count's own arithmetic ---

# --- the doors' own geometry ---

def L.the_north_door_sits_at_its_walls_middle():
  {==}

def L.the_east_door_sits_at_its_walls_middle():
  {==}

def L.the_south_door_sits_at_its_walls_middle():
  {==}

def L.the_west_door_sits_at_its_walls_middle():
  {==}

# --- the table's own key packing ---

def L.the_table_packs_room_sides_and_slots():
  {==}
