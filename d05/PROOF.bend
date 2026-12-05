import Base
import ./LAWS.bend as L

# ===================================================================
# The proofs of the laws in LAWS.bend, and this folder's gate.
# ===================================================================
# Each law is a closed computation: both sides normalize to the same
# term, so reflexivity ({==}) proves it. `bend d05/PROOF.bend` checks
# the day and what it imports - run it when d05 changes.

# --- the parse ---

def L.the_sample_row_holds_six_buttons():
  {==}

def L.an_unknown_word_is_no_button():
  {==}

def L.trimmed_ends_never_matter():
  {==}

def L.an_empty_text_holds_no_buttons():
  {==}

# --- [A] ---

def L.a_digit_replaces_the_zero_display():
  {==}

def L.a_digit_appends_to_a_nonzero_display():
  {==}

# --- [*A] ---

def L.mul_keeps_the_zero_display():
  {==}

def L.mul_multiplies_the_display():
  {==}

# --- [/A] ---

def L.div_floors_the_display():
  {==}

def L.div_floors_again():
  {==}

# --- [A->B] ---

def L.swap_rewrites_every_instance():
  {==}

def L.swap_sees_the_zero_display():
  {==}

# --- [oct] ---

def L.oct_shows_the_octal_digits():
  {==}

def L.oct_reads_the_reading_again():
  {==}

# --- [bksp] ---

def L.bksp_drops_the_rightmost_digit():
  {==}

def L.bksp_takes_a_lone_digit_to_zero():
  {==}

def L.bksp_keeps_the_zero_display():
  {==}

# --- the statement's sequences ---

def L.nine_oct_bksp_reaches_one():
  {==}

def L.nine_over_two_over_two_reaches_two():
  {==}

def L.nine_times_nine_bksp_reaches_eight():
  {==}

def L.nine_times_nine_swapped_reaches_eighty_nine():
  {==}

def L.oct_oct_reaches_thirteen():
  {==}

def L.the_sample_row_pressed_in_order_reaches_five():
  {==}

# --- beyond the statement ---

def L.swap_can_show_leading_zeros():
  {==}

def L.a_zero_valued_display_is_replaced():
  {==}

def L.swap_counts_the_leading_zeros():
  {==}

# --- part 1 ---

def L.the_sample_sums_four_thousand_two_hundred_sixty_eight():
  {==}

# --- part 1, beyond the statement ---

def L.one_digit_button_sums_one_thousand_one_hundred_seven():
  {==}

def L.a_dead_button_sums_zero():
  {==}

def L.an_empty_row_sums_zero():
  {==}

def L.two_digit_buttons_sum_every_append():
  {==}

def L.a_leading_zero_display_adds_nothing():
  {==}

# --- part 2 ---

def L.the_sample_sums_thirty_five_million_three_hundred_thirty_two_thousand_six_hundred_forty_seven():
  {==}

# --- part 2, beyond the statement ---

def L.p2_one_digit_button_caps_its_appends():
  {==}

def L.p2_the_backspace_walks_the_same_row():
  {==}

def L.p2_a_swapped_seed_doubles_to_the_cap():
  {==}

def L.p2_mul_alone_never_leaves_zero():
  {==}

def L.p2_no_buttons_sum_the_seed():
  {==}
