import Base
import ./LAWS.bend as L

# ===================================================================
# The proofs of the laws in LAWS.bend, and this folder's own gate.
# ===================================================================
# Each law is a closed computation: both sides normalize to the same
# term, so reflexivity ({==}) proves it. `bend d01/PROOF.bend` checks
# the day and what it imports - run it when d01 changes.

#def L.the_trailing_newline_is_not_an_id():
#  {==}
