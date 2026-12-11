import Base
import ./LAWS.bend as L

# ===================================================================
# The proofs of the laws in LAWS.bend, and this folder's own gate.
# ===================================================================
# Each law is a closed computation: both sides normalize to the same
# term, so reflexivity ({==}) proves it. `bend d11/PROOF.bend` checks
# the day and what it imports - run it when d11 changes.

# --- the statement's own walkthrough ---

def L.the_sample_locates_2026_at_3545():
  {==}

# --- the statement's own arithmetic ---

def L.the_statements_add_example():
  {==}

def L.the_statements_sub_example():
  {==}

# --- the statement's own gate ---

def L.the_gate_runs_at_90():
  {==}

def L.the_gate_stops_at_100():
  {==}

def L.the_greater_gate_is_strict_at_equality():
  {==}

def L.the_greater_gate_runs_above():
  {==}

# --- the count's own arithmetic ---

def L.the_low_digits_carry_at_2_to_the_32():
  {==}

def L.the_wrap_is_the_negative():
  {==}

def L.negation_round_trips():
  {==}

def L.a_negative_count_is_below_zero():
  {==}

def L.the_signed_compare_reads_the_sign_bit():
  {==}

# --- the count's own spelling ---

def L.a_negative_count_prints_its_minus():
  {==}

def L.zero_prints_zero():
  {==}

def L.a_subtracting_program_can_go_negative():
  {==}

# --- the parse's own shapes ---

def L.the_digit_fold_carries_into_the_high_digit():
  {==}

def L.the_digit_fold_reaches_past_u32():
  {==}

def L.a_negative_word_parses_as_the_wrap():
  {==}

def L.a_plain_add_parses():
  {==}

def L.a_gated_subtract_parses():
  {==}

# --- the statement's second half: the location IDs ---

def L.the_sample_holds_40_location_ids():
  {==}

def L.the_samples_first_location_is_412():
  {==}

def L.the_samples_last_location_is_507():
  {==}

def L.an_isolated_location_of_the_list():
  {==}

def L.the_id_below_the_list_locates_2027():
  {==}

def L.the_id_above_the_list_locates_2027():
  {==}

def L.a_reflecting_software_holds_one_location():
  {==}

def L.both_branches_of_a_gate_hold_their_own():
  {==}

def L.the_low_side_alone_holds_one():
  {==}

def L.an_unreachable_target_holds_none():
  {==}

def L.a_dense_run_of_two():
  {==}
