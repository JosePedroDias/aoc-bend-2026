import Base
import ./LAWS.bend as L

# ===================================================================
# The proofs of the laws in LAWS.bend, and this folder's own gate.
# ===================================================================
# Each law is a closed computation: both sides normalize to the same
# term, so reflexivity ({==}) proves it. `bend d01/PROOF.bend` checks
# the day and what it imports - run it when d01 changes.

def L.the_trailing_newline_is_not_an_id():
  {==}

def L.the_histogram_counts_every_id():
  {==}

def L.tallies_keep_only_what_appears():
  {==}

def L.the_sort_puts_least_common_first():
  {==}

def L.the_sample_answers():
  {==}
