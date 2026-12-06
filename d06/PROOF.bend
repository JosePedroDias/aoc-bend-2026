import Base
import ./LAWS.bend as L

# ===================================================================
# The proofs of the laws in LAWS.bend, and this folder's gate.
# ===================================================================
# Each law is a closed computation: both sides normalize to the same
# term, so reflexivity ({==}) proves it. `bend d06/PROOF.bend` checks
# the day and what it imports - run it when d06 changes.

# --- the parse ---

def L.the_sample_manual_holds_twelve_wires():
  {==}

def L.a_line_without_two_words_holds_no_wires():
  {==}

def L.a_word_that_is_no_number_holds_no_wires():
  {==}

def L.every_wire_counts_at_both_ends():
  {==}

def L.the_middle_light_holds_four_wires():
  {==}

def L.a_target_only_light_keeps_its_wires():
  {==}

# --- the corners ---

def L.the_grid_holds_four_corners():
  {==}

def L.a_corner_sits_on_the_frontier_at_zero():
  {==}

def L.an_edge_light_sits_one_wire_away():
  {==}

def L.the_middle_sits_two_wires_from_a_corner():
  {==}

# --- part 1 ---

def L.the_sample_grids_middle_is_six():
  {==}

# --- part 2 ---

def L.p2_the_statements_example_rows_to_twelve():
  {==}

def L.p2_the_statements_example_columns_to_twenty_two():
  {==}

def L.p2_the_statements_example_is_unique():
  {==}

def L.p2_an_anchor_lands_on_itself():
  {==}

def L.p2_an_anchor_lands_on_itself_column():
  {==}

# --- part 1, beyond the statement ---

def L.the_lines_order_never_matters():
  {==}

def L.a_relabelled_grid_still_finds_its_middle():
  {==}

def L.an_empty_manual_answers_zero():
  {==}
