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

def L.the_low_digits_carry_at_2_to_the_32():
  {==}

def L.the_high_digits_sum_with_the_carry():
  {==}

def L.the_compare_reads_the_high_digit_first():
  {==}

def L.the_low_digit_breaks_high_digit_ties():
  {==}

def L.an_equal_count_is_not_below():
  {==}

def L.the_seam_is_the_infinity():
  {==}

def L.a_real_distance_is_not_the_infinity():
  {==}

def L.the_seam_spells_whole():
  {==}

def L.zero_prints_zero():
  {==}

def L.a_count_past_u32_prints_whole():
  {==}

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
