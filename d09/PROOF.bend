import Base
import ./LAWS.bend as L

# ===================================================================
# The proofs of the laws in LAWS.bend, and this folder's own gate.
# ===================================================================
# Each law is a closed computation: both sides normalize to the same
# term, so reflexivity ({==}) proves it. `bend d09/PROOF.bend` checks
# the day and what it imports - run it when d09 changes.

# --- the statement's own unfolding ---

def L.the_walkthrough_deduces_the_published_board():
  {==}

def L.the_walkthrough_costs_290521_microseconds():
  {==}

def L.the_walkthroughs_deduction_costs_the_same():
  {==}

def L.the_tiny_board_deduces_to_itself():
  {==}

def L.the_tiny_board_costs_50104_microseconds():
  {==}

def L.the_larger_board_deduces_the_published_board():
  {==}

def L.the_larger_board_costs_1853455_microseconds():
  {==}

def L.the_larger_deduction_costs_the_same():
  {==}

# --- the statement's own arithmetic ---

def L.the_corner_j_of_a_26_by_3_costs_26338():
  {==}

# --- the synthetic probes ---

def L.a_lone_damaged_trace_stays_damaged():
  {==}

def L.a_lone_damaged_trace_costs_nothing():
  {==}

def L.a_forced_trace_no_shape_fits_stays_damaged():
  {==}

def L.the_forced_trace_scores_only_its_neighbor():
  {==}

def L.a_two_by_two_deduces_a_closed_loop():
  {==}

def L.the_closed_loop_costs_20060():
  {==}

# --- the statement's second half: the repair ---

def L.the_walkthroughs_repair_costs_662985_microseconds():
  {==}

def L.the_larger_boards_repair_costs_2663193_microseconds():
  {==}

def L.the_tiny_boards_repair_costs_the_same():
  {==}

def L.the_two_by_two_repair_costs_the_same():
  {==}

# --- the score's own arithmetic ---

def L.the_carry_crosses_at_a_billion():
  {==}

def L.the_rest_holds_short_of_a_billion():
  {==}

def L.a_billions_score_prints_zero_padded():
  {==}

def L.a_limbless_score_prints_alone():
  {==}

# --- the tiles ---

def L.the_pipe_masks_up_down_and_costs_two():
  {==}

def L.the_dash_masks_left_right_and_costs_three():
  {==}

def L.the_f_masks_down_right_and_costs_five():
  {==}

def L.the_seven_masks_down_left_and_costs_seven():
  {==}

def L.the_ell_masks_up_right_and_costs_eleven():
  {==}

def L.the_jay_masks_up_left_and_costs_thirteen():
  {==}

def L.the_obstruction_masks_every_direction():
  {==}

def L.the_damaged_trace_masks_none():
  {==}

def L.the_obstruction_prints_no_time():
  {==}