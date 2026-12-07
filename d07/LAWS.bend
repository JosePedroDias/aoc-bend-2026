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

# --- part 2 ---------------------------------------------------------------------------------------------
#
# The statement offers no part-2 sample; the laws are synthetic, each
# a document propagation cannot finish but elimination solves. The
# X itself only exists in the real input - on the sample document
# part 2 answers unknown, which is itself the law.

def cycle() -> String:
  # an offset and a midpoint over the same three names - a cycle no
  # single instruction can fire, anchored at the far end
  "C is at 5,5\nB is +3,+3 from A\nA is between B and C"

def coincidence() -> String:
  # the same offset claimed from two references: the references
  # coincide, and only the coincidence pins the chain
  "A is +5,+5 from B\nA is +5,+5 from C\nC is between B and D\nD is at 8,8"

def halved() -> String:
  # a half through the elimination: D between A and C, A itself solved
  "C is at 4,4\nB is +1,+1 from A\nA is between B and C\nD is between A and C"

def negative() -> String:
  # the same cycle, the offset negative: the row's right-hand side is
  # the offset's true value, signs and all, and the solved negatives
  # come back as the wrap
  "C is at 5,5\nB is -3,-7 from A\nA is between B and C"

# 2A = B + C and B = A + (3,3) give A = C + (3,3) = (8,8).
law p2_the_cycle_solves_a:
  {D.p2.x.of(D.p2.of(cycle(), "A")) == 8 : U32}

law p2_the_cycle_solves_a_column:
  {D.p2.y.of(D.p2.of(cycle(), "A")) == 8 : U32}

# B = A + (3,3) = (11,11).
law p2_the_cycle_solves_b:
  {D.p2.x.of(D.p2.of(cycle(), "B")) == 11 : U32}

law p2_the_cycle_solves_b_column:
  {D.p2.y.of(D.p2.of(cycle(), "B")) == 11 : U32}

# Part 1 cannot crack it: only C pins, A and B stay unknown.
law p2_the_cycle_stalls_propagation:
  {D.p1.known.of(D.p1.of(cycle(), "A")) == False{} : Bool}

law p2_the_cycle_verifies_clean:
  {D.p2.conflict.of(D.p2.of(cycle(), "A")) == 0 : U32}

# 2A = B + C and B = A + (-3,-7) give A = (2,-2), B = (-1,-9): the
# solved negatives are the wrap (65534 is -2 in 2^16ths, 65527 is -9).
law p2_a_negative_offset_solves_a:
  {D.p2.x.of(D.p2.of(negative(), "A")) == 2 : U32}

law p2_a_negative_offset_solves_a_column:
  {D.p2.y.of(D.p2.of(negative(), "A")) == 65534 : U32}

law p2_a_negative_offset_solves_b:
  {D.p2.x.of(D.p2.of(negative(), "B")) == 65535 : U32}

law p2_a_negative_offset_solves_b_column:
  {D.p2.y.of(D.p2.of(negative(), "B")) == 65527 : U32}

law p2_a_negative_offset_stalls_propagation:
  {D.p1.known.of(D.p1.of(negative(), "A")) == False{} : Bool}

# B = A - (5,5) and C = A - (5,5) make B = C; then C = mid(B, D) =
# mid(C, D) pins C = D = (8,8), and A = (13,13).
law p2_the_coincidence_solves_a:
  {D.p2.x.of(D.p2.of(coincidence(), "A")) == 13 : U32}

law p2_the_coincidence_solves_a_column:
  {D.p2.y.of(D.p2.of(coincidence(), "A")) == 13 : U32}

law p2_the_coincidence_solves_b:
  {D.p2.x.of(D.p2.of(coincidence(), "B")) == 8 : U32}

law p2_the_coincidence_stalls_propagation:
  {D.p1.known.of(D.p1.of(coincidence(), "A")) == False{} : Bool}

law p2_the_coincidence_verifies_clean:
  {D.p2.conflict.of(D.p2.of(coincidence(), "A")) == 0 : U32}

# A = (5,5), so D = mid(A, C) = (4.5, 4.5): the half survives the
# snap and the verify whole.
law p2_the_half_survives_the_snap:
  {D.p2.x.of(D.p2.of(halved(), "D")) == 4 : U32}

law p2_the_half_keeps_its_remainder:
  {D.p2.xr.of(D.p2.of(halved(), "D")) == 32768 : U32}

law p2_the_half_verifies_clean:
  {D.p2.conflict.of(D.p2.of(halved(), "D")) == 0 : U32}

# The elimination subsumes propagation: the sample's SHOVEL, again.
law p2_the_sample_shovel_row:
  {D.p2.x.of(D.p2.of(sample(), "SHOVEL")) == 10185 : U32}

law p2_the_sample_shovel_column:
  {D.p2.y.of(D.p2.of(sample(), "SHOVEL")) == 13797 : U32}

# The sample document holds no X at all.
law p2_the_sample_has_no_x:
  {D.p2.known.of(D.part2(sample())) == False{} : Bool}

# The empty document pins nothing, propagation or not.
law p2_an_empty_document_answers_unknown:
  {D.p2.known.of(D.part2("")) == False{} : Bool}

# The decoy stays unknown through the elimination too.
law p2_the_decoy_stays_unknown:
  {D.p2.known.of(D.p2.of(sample(), "G")) == False{} : Bool}

# --- the fixed point -----------------------------------------------------------------------------------
#
# The elimination's arithmetic in its own right: exact 2^4 fixed point
# over U32, the wrap the sign. The subtle rule is the shift: a
# high-bit value is a negative one, and its true half keeps the
# weight the wrap carried - the arithmetic shift, not the floor.

# One at the scale is 16; negated, the wrap.
law p2_one_at_the_scale_is_sixteen:
  {D.p2.signed(1, False{}) == 16 : U32}

law p2_the_wrap_is_the_sign:
  {D.p2.signed(1, True{}) == 4294967280 : U32}

# 2 * 3 = 6: the scale-256 product comes back to the scale.
law p2_the_product_comes_back_to_the_scale:
  {D.p2.mul(32, 48) == 96 : U32}

# -2 * 3 = -6: a high-bit product shifts truly (4294967200 is -96).
law p2_a_negative_product_shifts_truly:
  {D.p2.mul(4294967264, 48) == 4294967200 : U32}

# -96 halved is -48, not the floor's 2147483600: the halving respects
# the wrap.
law p2_the_halving_respects_the_wrap:
  {D.p2.halve(4294967200) == 4294967248 : U32}

# 3 / (1/4) = 12: the division walks the head's own exponent.
law p2_the_division_walks_the_exponent:
  {D.p2.div(48, 4) == 192 : U32}

# 1 / (-1/8) = -8: the head's sign applied on the way in.
law p2_the_division_applies_the_head_s_sign:
  {D.p2.div(16, 4294967294) == 4294967168 : U32}

# A half lifts to part 1's scale whole: 32768 is the half there.
law p2_the_snap_lifts_a_half:
  {D.p2.snap(8) == 32768 : U32}
