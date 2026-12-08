import Base
import ./LAWS.bend as L

# ===================================================================
# The proofs of the laws in LAWS.bend, and this folder's gate.
# ===================================================================
# Each law is a closed computation: both sides normalize to the same
# term, so reflexivity ({==}) proves it. `bend d08/PROOF.bend` checks
# the day and what it imports - run it when d08 changes.

# --- the statement's own unfolding ---

def L.the_sample_file_parses():
  {==}

def L.step_1_copies_the_letters_from_the_first():
  {==}

def L.step_2_copies_the_letters_from_the_second():
  {==}

def L.step_3_copies_the_letters_from_the_third():
  {==}

def L.step_4_copies_the_letters_from_the_fourth():
  {==}

def L.step_5_copies_the_letters_from_the_fifth():
  {==}

def L.step_6_copies_the_letters_from_the_sixth():
  {==}

def L.step_7_copies_the_letters_from_the_seventh():
  {==}

def L.step_8_copies_the_letters_from_the_eighth():
  {==}

def L.step_9_copies_the_letters_from_the_ninth():
  {==}

def L.step_10_copies_the_letters_from_the_tenth():
  {==}

def L.step_11_copies_the_letters_from_the_eleventh():
  {==}

def L.the_growth_reaches_the_published_string():
  {==}

def L.the_growth_stops_the_moment_the_boundary_is_reached():
  {==}

def L.one_letter_past_the_boundary_costs_one_step():
  {==}

def L.the_password_is_read_from_the_start_for_len():
  {==}

def L.the_sample_password():
  {==}

# --- order ---

def L.the_line_order_never_matters():
  {==}

# --- the degenerate cases ---

def L.a_seed_already_long_enough_grows_not():
  {==}

def L.the_password_can_start_at_the_first_letter():
  {==}

def L.a_two_letter_seed_grows_to_its_boundary():
  {==}

# --- part 2 ---

def L.p2_the_carry_crosses_the_word_boundary():
  {==}

def L.p2_the_borrow_crosses_back():
  {==}

def L.p2_the_high_limbs_decide_first():
  {==}

def L.p2_the_low_limbs_break_the_tie():
  {==}

def L.p2_the_le_holds_on_equals():
  {==}

def L.p2_the_product_of_the_sixteen_bit_extremes():
  {==}

def L.p2_the_product_crosses_the_word_boundary():
  {==}

def L.p2_the_product_of_the_full_words():
  {==}

def L.p2_a_mid_size_product():
  {==}

def L.p2_the_halving_is_exact():
  {==}

def L.p2_the_shift_is_ten_to_the_fourteen():
  {==}

def L.p2_the_length_after_the_sample_s_ten_steps():
  {==}

def L.p2_the_deep_triangle_lands():
  {==}

def L.p2_the_writing_step_of_the_sample_s_password():
  {==}

def L.p2_the_writing_step_one_past():
  {==}

def L.p2_the_first_step_writes_the_seed_s_next_letter():
  {==}

def L.p2_the_deep_writing_step():
  {==}

def L.p2_the_first_hop_of_the_password_s_first_letter():
  {==}

def L.p2_the_second_hop_lands_in_the_seed():
  {==}

def L.p2_the_deep_hop():
  {==}

def L.p2_the_zero_shift_agrees_with_part_1():
  {==}

def L.p2_the_password_can_live_in_the_seed():
  {==}

def L.p2_the_new_protocol_traces_deep():
  {==}

def L.p2_the_shifted_sample_answers_edebcaac():
  {==}
