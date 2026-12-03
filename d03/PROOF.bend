import Base
import ./LAWS.bend as L

# ===================================================================
# The proofs of the laws in LAWS.bend, and this folder's own gate.
# ===================================================================
# Each law is a closed computation: both sides normalize to the same
# term, so reflexivity ({==}) proves it. `bend d03/PROOF.bend` checks
# the day and what it imports - run it when d03 changes.

def L.the_edges_hold_one_square():
  {==}

def L.the_offset_square_still_counts():
  {==}

def L.a_full_block_is_one_square():
  {==}

def L.the_noise_hides_one_square():
  {==}

def L.two_sizes_at_once():
  {==}

def L.overlapping_sizes_count_both():
  {==}

def L.far_apart_squares_both_count():
  {==}

def L.adjacent_blocks_are_two():
  {==}

def L.corners_shared_by_four_squares():
  {==}

def L.every_position_of_a_full_map_counts():
  {==}

# --- part 2 -----------------------------------------------------------------

def L.p2_the_edges_still_hold_one_square():
  {==}

def L.p2_a_lone_rotated_square_counts():
  {==}

def L.p2_a_lone_diamond_counts():
  {==}

def L.p2_a_wide_rotation_fits_the_board():
  {==}

def L.p2_aligned_and_rotated_share_corners():
  {==}

def L.p2_a_lattice_of_rotations():
  {==}

def L.p2_the_noise_hides_five_squares():
  {==}

def L.p2_every_orientation_of_a_full_map_counts():
  {==}

def L.p2_the_corner_lattice_gains_a_diamond():
  {==}

def L.p2_the_full_block_gains_twenty_rotations():
  {==}
