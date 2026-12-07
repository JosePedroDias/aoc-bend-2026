import Base
import ./run.bend as D

# ===================================================================
# The laws of d07: the falsifiable claims the pipeline must answer to.
# ===================================================================
# `bend d07/PROOF.bend` is this folder's gate: it checks these claims
# beside the defs that prove them, one def of the same name per law.
#
# The statement's sample document is the law surface - its A, its B,
# its D, its C, its SHOVEL, its dead decoys - plus synthetic documents
# beyond the statement: the reverse firings, the exact half, the
# refused seventeenth halving.

def sample() -> String:
  # the statement's sample document, verbatim
  "A is at 10606,13707\nB is +17,-161 from A\nC is -91,+60 from D\nE is at 10379,13888\nG is +0,-0 from H\nSHOVEL is between F and C\nF is at 9960,13817\nD is between E and B"

def shuffled() -> String:
  # the same document, its lines reversed - the fixpoint cannot care
  "D is between E and B\nF is at 9960,13817\nSHOVEL is between F and C\nG is +0,-0 from H\nE is at 10379,13888\nC is -91,+60 from D\nB is +17,-161 from A\nA is at 10606,13707"

def chain() -> String:
  # a halving chain: X at 1, Y at 0, then sixteen midpoints each
  # between its predecessor and Y - the sixteenth is 1/65536, the
  # seventeenth would need a 2^17th the scale cannot hold
  "X is at 1,0\nY is at 0,0\nB is between X and Y\nC is between B and Y\nD is between C and Y\nE is between D and Y\nF is between E and Y\nG is between F and Y\nH is between G and Y\nI is between H and Y\nJ is between I and Y\nK is between J and Y\nL is between K and Y\nM is between L and Y\nN is between M and Y\nO is between N and Y\nP is between O and Y\nQ is between P and Y\nR is between Q and Y"

# --- the statement's own unfolding ------------------------------------------------
#
# The statement walks the sample to the SHOVEL one instruction at a
# time; every intermediate it names is pinned here.

# A is given outright: the absolute parse.
law the_sample_pins_a_where_the_statement_says:
  {D.p1.x.of(D.p1.of(sample(), "A")) == 10606 : U32}

law the_sample_pins_a_column_where_the_statement_says:
  {D.p1.y.of(D.p1.of(sample(), "A")) == 13707 : U32}

# "B must be at 10623,13546" - the relative instruction, forward.
law the_sample_unfolds_b:
  {D.p1.x.of(D.p1.of(sample(), "B")) == 10623 : U32}

law the_sample_unfolds_b_column:
  {D.p1.y.of(D.p1.of(sample(), "B")) == 13546 : U32}

# "D must be exactly halfway between them at 10501,13717".
law the_sample_unfolds_d:
  {D.p1.x.of(D.p1.of(sample(), "D")) == 10501 : U32}

law the_sample_unfolds_d_column:
  {D.p1.y.of(D.p1.of(sample(), "D")) == 13717 : U32}

# "That means C must be at 10410,13777".
law the_sample_unfolds_c:
  {D.p1.x.of(D.p1.of(sample(), "C")) == 10410 : U32}

law the_sample_unfolds_c_column:
  {D.p1.y.of(D.p1.of(sample(), "C")) == 13777 : U32}

# --- the answer --------------------------------------------------------------------

# "So, in this example, the SHOVEL is at 10185,13797".
law the_sample_shovel_row:
  {D.p1.x.of(D.part1(sample())) == 10185 : U32}

law the_sample_shovel_column:
  {D.p1.y.of(D.part1(sample())) == 13797 : U32}

# The answer is whole: no remainder survives the scale.
law the_sample_shovel_is_whole_row:
  {D.p1.xr.of(D.part1(sample())) == 0 : U32}

law the_sample_shovel_is_whole_column:
  {D.p1.yr.of(D.part1(sample())) == 0 : U32}

# --- the reverse firings ------------------------------------------------------------
#
# An instruction is not a one-way definition: the known name pins the
# unknown one, whichever side of the line it sits on.

# B known, A not: the relative instruction pins its reference.
law a_relative_instruction_pins_its_reference:
  {D.p1.x.of(D.p1.of("B is at 105,95\nB is +5,-5 from A", "A")) == 100 : U32}

law a_relative_instruction_pins_its_reference_column:
  {D.p1.y.of(D.p1.of("B is at 105,95\nB is +5,-5 from A", "A")) == 100 : U32}

# Z and X known, Y not: the midpoint instruction pins its far end.
law a_midpoint_pins_its_far_end:
  {D.p1.x.of(D.p1.of("X is at 0,0\nZ is at 10,10\nZ is between X and Y", "Y")) == 20 : U32}

law a_midpoint_pins_its_far_end_column:
  {D.p1.y.of(D.p1.of("X is at 0,0\nZ is at 10,10\nZ is between X and Y", "Y")) == 20 : U32}

# --- the exact half ------------------------------------------------------------------
#
# "Exactly halfway" is exact in the fixed point: an odd sum halves to
# a half, and the half flows through offsets without losing anything.

# C is halfway between (1,0) and (2,1): three halves, one half.
law the_half_lands_between_whole_coordinates:
  {D.p1.x.of(D.p1.of("A is at 1,0\nB is at 2,1\nC is between A and B", "C")) == 1 : U32}

law the_half_keeps_its_remainder:
  {D.p1.xr.of(D.p1.of("A is at 1,0\nB is at 2,1\nC is between A and B", "C")) == 32768 : U32}

law the_half_keeps_its_column_remainder:
  {D.p1.yr.of(D.p1.of("A is at 1,0\nB is at 2,1\nC is between A and B", "C")) == 32768 : U32}

# D is +1,+1 from the half: five halves, three halves.
law the_half_flows_through_an_offset:
  {D.p1.x.of(D.p1.of("A is at 1,0\nB is at 2,1\nC is between A and B\nD is +1,+1 from C", "D")) == 2 : U32}

law the_half_offset_keeps_its_remainder:
  {D.p1.xr.of(D.p1.of("A is at 1,0\nB is at 2,1\nC is between A and B\nD is +1,+1 from C", "D")) == 32768 : U32}

# --- the tripwires --------------------------------------------------------------------

# Two contradictory absolute instructions: the second disagrees with
# the first's point, once.
law contradictory_instructions_conflict_once:
  {D.p1.conflict.of(D.p1.of("A is at 1,2\nA is at 3,4", "A")) == 1 : U32}

# The first instruction wins the point; the parse keeps the text's
# own order.
law the_first_instruction_wins_the_point:
  {D.p1.x.of(D.p1.of("A is at 1,2\nA is at 3,4", "A")) == 1 : U32}

law the_first_instruction_wins_the_column:
  {D.p1.y.of(D.p1.of("A is at 1,2\nA is at 3,4", "A")) == 2 : U32}

# A duplicated instruction agrees with itself: no conflict, one point.
law duplicated_instructions_never_conflict:
  {D.p1.conflict.of(D.p1.of("A is at 5,5\nA is at 5,5", "A")) == 0 : U32}

law duplicated_instructions_pin_once:
  {D.p1.resolved.of(D.p1.of("A is at 5,5\nA is at 5,5", "A")) == 1 : U32}

# The sample document is consistent and pins seven names - A, B, C, D,
# E, F and the SHOVEL - leaving the two decoys alone.
law the_sample_verifies_clean:
  {D.p1.conflict.of(D.part1(sample())) == 0 : U32}

law the_sample_resolves_seven:
  {D.p1.resolved.of(D.part1(sample())) == 7 : U32}

# --- the boundary -----------------------------------------------------------------------
#
# The scale holds sixteen halvings: the sixteenth lands on scaled 1
# exactly, the seventeenth is refused, counted once, and is no
# conflict - the refusal says the scale is too small, not that the
# document lies.

law the_sixteenth_halving_stays_exact:
  {D.p1.xr.of(D.p1.of(chain(), "Q")) == 1 : U32}

law the_seventeenth_halving_is_refused:
  {D.p1.known.of(D.p1.of(chain(), "R")) == False{} : Bool}

law a_refusal_is_counted_once:
  {D.p1.deep.of(D.p1.of(chain(), "R")) == 1 : U32}

law a_refusal_is_no_conflict:
  {D.p1.conflict.of(D.p1.of(chain(), "R")) == 0 : U32}

# --- the dead cases -------------------------------------------------------------------------

# The sample's decoy pair never resolves: nothing pins G or H.
law the_decoy_never_resolves:
  {D.p1.known.of(D.p1.of(sample(), "G")) == False{} : Bool}

# An empty document pins nothing at all.
law an_empty_document_answers_unknown:
  {D.p1.known.of(D.part1("")) == False{} : Bool}

# --- order -----------------------------------------------------------------------------------

# The document's line order never matters: reversed, the same SHOVEL.
law the_line_order_never_matters:
  {D.p1.x.of(D.part1(shuffled())) == 10185 : U32}

law the_line_order_never_matters_column:
  {D.p1.y.of(D.part1(shuffled())) == 13797 : U32}
