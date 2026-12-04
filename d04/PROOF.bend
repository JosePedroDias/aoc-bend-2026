import Base
import ./LAWS.bend as L

# ===================================================================
# The proofs of the laws in LAWS.bend, and this folder's own gate.
# ===================================================================
# Each law is a closed computation: both sides normalize to the same
# term, so reflexivity ({==}) proves it. `bend d04/PROOF.bend` checks
# the day and what it imports - run it when d04 changes.

def L.the_full_period_is_rgb():
  {==}

def L.a_wildcard_head_takes_two():
  {==}

def L.wildcards_never_absorb_a_conflict():
  {==}

def L.two_knowns_pin_four():
  {==}

def L.one_known_color_is_one_instruction():
  {==}

def L.fully_illegible_is_one_instruction():
  {==}

def L.the_statement_sums_sixteen():
  {==}

# --- beyond the statement ------------------------------------------------

def L.a_wildcard_between_knowns_still_clashes():
  {==}

def L.the_line_itself_is_a_period():
  {==}

def L.alternating_colors_need_two():
  {==}

def L.empty_lines_are_not_barcodes():
  {==}

def L.an_empty_input_costs_nothing():
  {==}

# --- part 2 -----------------------------------------------------------------

def L.p2_newlines_never_mattered():
  {==}

def L.p2_three_lines_one_rgb():
  {==}

def L.p2_the_statement_answers_sixteen():
  {==}

def L.p2_the_forked_walker_agrees():
  {==}

def L.p2_the_dearest_line_costs_six():
  {==}

def L.p2_the_lines_floor_the_scan():
  {==}

def L.p2_the_floor_may_be_the_answer():
  {==}
