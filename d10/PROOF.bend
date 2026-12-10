import Base
import ./LAWS.bend as L

# ===================================================================
# The proofs of the laws in LAWS.bend, and this folder's gate.
# ===================================================================
# Each law is a closed computation: both sides normalize to the same
# term, so reflexivity ({==}) proves it. `bend d10/PROOF.bend` checks
# the day and what it imports - run it when d10 changes.

# --- the parse ---

def L.the_sample_holds_three_regions():
  {==}

def L.a_blank_line_splits_two_regions():
  {==}

def L.one_region_sums_its_robots():
  {==}

def L.the_third_region_of_three_answers_two():
  {==}

def L.a_region_without_robots_never_joins():
  {==}

# --- the regions' instruction counts ---

def L.the_first_region_answers_28():
  {==}

def L.the_second_region_answers_36():
  {==}

def L.the_third_region_answers_48():
  {==}

# --- the statement's own robot walks ---

def L.the_leftmost_robot_walks_eight():
  {==}

def L.the_middle_robot_walks_eight():
  {==}

def L.the_last_robot_walks_twelve():
  {==}

# --- beyond the statement ---

def L.a_wall_detour_doubles_the_manhattan_distance():
  {==}

def L.two_regions_spell_ten():
  {==}

def L.the_sample_answers_48384():
  {==}

def L.an_empty_expanse_answers_one():
  {==}

# --- part 2: the statement's own broadcast answers -------------------
#
# Deliberately not gated here - the region searches are minutes under
# the normalizer; the run checks them (bend d10/run.bend: 11424).

# --- part 2, beyond the statement ---

def L.one_instruction_moves_two_robots():
  {==}

def L.their_separate_walks_answer_two():
  {==}

def L.a_waiting_robot_never_counts():
  {==}

def L.a_lone_robot_broadcasts_its_walk():
  {==}

def L.an_empty_expanse_broadcasts_one():
  {==}

# --- part 2, the words ---

def L.the_lockstep_word_is_one_R():
  {==}

def L.the_lone_robots_word_is_its_walk():
  {==}
