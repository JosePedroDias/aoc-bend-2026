import Base
import ./LAWS.bend as L

# ===================================================================
# The proofs of the laws in LAWS.bend, and this folder's gate.
# ===================================================================
# Each law is a closed computation: both sides normalize to the same
# term, so reflexivity ({==}) proves it. `bend d07/PROOF.bend` checks
# the day and what it imports - run it when d07 changes.

# --- the statement's own unfolding ---

def L.the_sample_pins_a_where_the_statement_says():
  {==}

def L.the_sample_pins_a_column_where_the_statement_says():
  {==}

def L.the_sample_unfolds_b():
  {==}

def L.the_sample_unfolds_b_column():
  {==}

def L.the_sample_unfolds_d():
  {==}

def L.the_sample_unfolds_d_column():
  {==}

def L.the_sample_unfolds_c():
  {==}

def L.the_sample_unfolds_c_column():
  {==}

# --- the answer ---

def L.the_sample_shovel_row():
  {==}

def L.the_sample_shovel_column():
  {==}

def L.the_sample_shovel_is_whole_row():
  {==}

def L.the_sample_shovel_is_whole_column():
  {==}

# --- the reverse firings ---

def L.a_relative_instruction_pins_its_reference():
  {==}

def L.a_relative_instruction_pins_its_reference_column():
  {==}

def L.a_midpoint_pins_its_far_end():
  {==}

def L.a_midpoint_pins_its_far_end_column():
  {==}

# --- the exact half ---

def L.the_half_lands_between_whole_coordinates():
  {==}

def L.the_half_keeps_its_remainder():
  {==}

def L.the_half_keeps_its_column_remainder():
  {==}

def L.the_half_flows_through_an_offset():
  {==}

def L.the_half_offset_keeps_its_remainder():
  {==}

# --- the tripwires ---

def L.contradictory_instructions_conflict_once():
  {==}

def L.the_first_instruction_wins_the_point():
  {==}

def L.the_first_instruction_wins_the_column():
  {==}

def L.duplicated_instructions_never_conflict():
  {==}

def L.duplicated_instructions_pin_once():
  {==}

def L.the_sample_verifies_clean():
  {==}

def L.the_sample_resolves_seven():
  {==}

# --- the boundary ---

def L.the_sixteenth_halving_stays_exact():
  {==}

def L.the_seventeenth_halving_is_refused():
  {==}

def L.a_refusal_is_counted_once():
  {==}

def L.a_refusal_is_no_conflict():
  {==}

# --- the dead cases ---

def L.the_decoy_never_resolves():
  {==}

def L.an_empty_document_answers_unknown():
  {==}

# --- order ---

def L.the_line_order_never_matters():
  {==}

def L.the_line_order_never_matters_column():
  {==}

# --- part 2 ---

def L.p2_the_cycle_solves_a():
  {==}

def L.p2_the_cycle_solves_a_column():
  {==}

def L.p2_the_cycle_solves_b():
  {==}

def L.p2_the_cycle_solves_b_column():
  {==}

def L.p2_the_cycle_stalls_propagation():
  {==}

def L.p2_the_cycle_verifies_clean():
  {==}

def L.p2_a_negative_offset_solves_a():
  {==}

def L.p2_a_negative_offset_solves_a_column():
  {==}

def L.p2_a_negative_offset_solves_b():
  {==}

def L.p2_a_negative_offset_solves_b_column():
  {==}

def L.p2_a_negative_offset_stalls_propagation():
  {==}

def L.p2_the_coincidence_solves_a():
  {==}

def L.p2_the_coincidence_solves_a_column():
  {==}

def L.p2_the_coincidence_solves_b():
  {==}

def L.p2_the_coincidence_stalls_propagation():
  {==}

def L.p2_the_coincidence_verifies_clean():
  {==}

def L.p2_the_half_survives_the_snap():
  {==}

def L.p2_the_half_keeps_its_remainder():
  {==}

def L.p2_the_half_verifies_clean():
  {==}

def L.p2_the_sample_shovel_row():
  {==}

def L.p2_the_sample_shovel_column():
  {==}

def L.p2_the_sample_has_no_x():
  {==}

def L.p2_an_empty_document_answers_unknown():
  {==}

def L.p2_the_decoy_stays_unknown():
  {==}

def L.p2_one_at_the_scale_is_sixteen():
  {==}

def L.p2_the_wrap_is_the_sign():
  {==}

def L.p2_the_product_comes_back_to_the_scale():
  {==}

def L.p2_a_negative_product_shifts_truly():
  {==}

def L.p2_the_halving_respects_the_wrap():
  {==}

def L.p2_the_division_walks_the_exponent():
  {==}

def L.p2_the_division_applies_the_head_s_sign():
  {==}

def L.p2_the_snap_lifts_a_half():
  {==}
