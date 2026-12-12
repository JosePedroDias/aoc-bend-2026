import Base
import ./LAWS.bend as L
import ./big.bend as big
import ./text.bend as lines
import ./grid.bend as grid
import ./bfs.bend as search

# ===================================================================
# The proofs of the laws in LAWS.bend, and this folder's own gate.
# ===================================================================
# Each law is a closed computation: both sides normalize to the same
# term, so reflexivity ({==}) proves it. `bend lib/PROOF.bend`
# checks the laws and everything this folder imports - run it when
# lib/ changes. helpers.bend stays checked through any day's gate.

def L.the_carry_crosses_the_word_boundary():
  {==}

def L.the_borrow_crosses_back():
  {==}

def L.a_mid_size_sum():
  {==}

def L.the_high_words_decide_first():
  {==}

def L.the_low_words_break_the_tie():
  {==}

def L.the_le_holds_on_equals():
  {==}

def L.the_product_of_the_sixteen_bit_extremes():
  {==}

def L.the_product_crosses_the_word_boundary():
  {==}

def L.the_product_of_the_full_words():
  {==}

def L.a_mid_size_product():
  {==}

def L.the_scaled_product_is_the_full_one():
  {==}

def L.the_scaled_carry_crosses():
  {==}

def L.the_halving_is_exact():
  {==}

def L.negation_round_trips():
  {==}

def L.the_wrap_spells_negation():
  {==}

def L.a_negative_count_is_below_zero():
  {==}

def L.the_folded_sign_bit_decides():
  {==}

def L.signed_min_picks_the_negative():
  {==}

def L.signed_max_picks_the_positive():
  {==}

def L.inc_wraps_the_word():
  {==}

def L.dec_wraps_to_negation():
  {==}

def L.the_division_by_ten():
  {==}

def L.show_spells_zero():
  {==}

def L.show_spells_the_full_width():
  {==}

def L.show_spells_a_huge_product():
  {==}

def L.show_spells_a_crossing():
  {==}

def L.show_spells_a_negative():
  {==}

def L.the_signed_reading_spells_infinity_as_minus_one():
  {==}

def L.read_round_trips():
  {==}

def L.read_parses_the_sign():
  {==}

def L.the_digit_fold_carries_into_the_high_digit():
  {==}

def L.the_digit_fold_reaches_past_u32():
  {==}

def L.a_negative_word_parses_as_the_wrap():
  {==}

def L.infinity_is_its_own():
  {==}

def L.a_finite_count_is_not_infinite():
  {==}

def L.equality_is_wordwise():
  {==}

def L.the_empty_text_has_no_lines():
  {==}

def L.one_line_without_a_newline():
  {==}

def L.the_trailing_newline_adds_no_line():
  {==}

def L.of_answers_in_the_text_s_own_order():
  {==}

def L.bag_answers_back_to_front():
  {==}

def L.empty_lines_never_join():
  {==}

def L.lines_of_join_round_trips():
  {==}

def L.width_reads_the_first_line():
  {==}

def L.width_of_a_bare_text_is_its_length():
  {==}

def L.width_of_the_empty_text_is_zero():
  {==}

def L.cells_count_the_non_newlines():
  {==}

def L.a_trailing_newline_counts_no_cell():
  {==}

def L.cells_of_the_empty_text_is_zero():
  {==}

def L.depth_of_zero_needs_no_doubling():
  {==}

def L.depth_of_one_needs_no_doubling():
  {==}

def L.depth_doubles_once_for_two():
  {==}

def L.depth_counts_the_doublings():
  {==}

def L.depth_is_lg_of_the_next_power_of_two():
  {==}

def L.thirty_two_doublings_bound_every_u32():
  {==}

def L.the_seed_answers_zero():
  {==}

def L.the_first_step_answers_one_deeper():
  {==}

def L.the_second_answers_two_deeper():
  {==}

def L.the_unwalked_answers_the_sentinel():
  {==}

def L.two_seeds_the_head_answers_zero():
  {==}

def L.two_seeds_the_tail_answers_zero():
  {==}

def L.the_empty_frontier_is_the_fixpoint():
  {==}
