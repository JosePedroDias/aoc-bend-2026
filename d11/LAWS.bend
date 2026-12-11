import Base
import ./run.bend as D

# ===================================================================
# The laws of d11: the falsifiable claims the pipeline must answer to.
# ===================================================================
# `bend d11/PROOF.bend` is this folder's gate: it checks these claims
# beside the defs that prove them, one def of the same name per law.
#
# The statement's own examples are the law surface: the 12-instruction
# logistics software (sample.txt) locating item 2026, the add and the
# subtract walked from an 11, the gated add run at 90 and again at 100
# - plus synthetic probes beyond the statement: the count's own
# arithmetic (the carry across the seam, negation, the signed compare,
# the digit fold) and the parse's own shapes.

def sample.program() -> String:
  # the statement's logistics software, verbatim (sample.txt)
  "acc = acc + 48 if acc < 460\nacc = 1538 - acc\nacc = 2109 - acc if acc > 1055\nacc = acc + 513\nacc = acc + -8 if acc > 1554\nacc = 3937 - acc\nacc = 4773 - acc if acc > 2385\nacc = acc + 1 if acc > 2380\nacc = 4765 - acc if acc < 2382\nacc = acc + -1 if acc < 2384\nacc = 4769 - acc if acc < 2385\nacc = acc + -359"

# --- the statement's own walkthrough -------------------------------------------
#
# "running the logistics software on item number 2026 produces a
# location ID of 3545" - the whole pipeline over the statement's
# program: the parse, the gates, the arithmetic, the run.

law the_sample_locates_2026_at_3545:
  {D.part1(sample.program()) == D.Big{0, 3545} : D.Big}

# --- the statement's own arithmetic ---------------------------------------------
#
# "if the accumulator contains 11, the instruction `acc = acc + -3`
# would change the accumulator to 8. After that, the instruction
# `acc = 93 - acc` would change the accumulator to 85" - both forms
# walked from the statement's own start, the second law pinning the
# program's order too (reversed they would answer 79).

law the_statements_add_example:
  {D.locate("acc = acc + -3", D.Big{0, 11}) == D.Big{0, 8} : D.Big}

law the_statements_sub_example:
  {D.locate("acc = acc + -3\nacc = 93 - acc", D.Big{0, 11}) == D.Big{0, 85} : D.Big}

# --- the statement's own gate ----------------------------------------------------
#
# "if the accumulator starts with the value 90, running the instruction
# `acc = acc + 10 if acc < 100` would change the accumulator to 100. If
# the same instruction were run a second time, it would do nothing,
# leaving 100 in the accumulator" - the gate taken, then skipped at the
# boundary. The comparisons are strict: at equality neither holds.

law the_gate_runs_at_90:
  {D.locate("acc = acc + 10 if acc < 100", D.Big{0, 90}) == D.Big{0, 100} : D.Big}

law the_gate_stops_at_100:
  {D.locate("acc = acc + 10 if acc < 100", D.Big{0, 100}) == D.Big{0, 100} : D.Big}

law the_greater_gate_is_strict_at_equality:
  {D.locate("acc = acc + 1 if acc > 100", D.Big{0, 100}) == D.Big{0, 100} : D.Big}

law the_greater_gate_runs_above:
  {D.locate("acc = acc + 1 if acc > 5", D.Big{0, 6}) == D.Big{0, 7} : D.Big}

# --- the count's own arithmetic ----------------------------------------------------
#
# The two digits carry at 2^32, the wrap IS the negative (two's
# complement), negation round-trips, and the signed compare reads the
# sign bit: -2^32 sits below +4294967295 even though the high digit
# alone says otherwise unsigned.

law the_low_digits_carry_at_2_to_the_32:
  {D.big.add(D.Big{0, 4294967295}, D.Big{0, 1}) == D.Big{1, 0} : D.Big}

law the_wrap_is_the_negative:
  {D.big.add(D.Big{0, 0}, D.big.neg(D.Big{0, 5})) == D.Big{4294967295, 4294967291} : D.Big}

law negation_round_trips:
  {D.big.neg(D.big.neg(D.Big{12, 345})) == D.Big{12, 345} : D.Big}

law a_negative_count_is_below_zero:
  {D.big.is.lt(D.big.neg(D.Big{0, 1}), D.Big{0, 0}) == True{} : Bool}

law the_signed_compare_reads_the_sign_bit:
  {D.big.is.lt(D.Big{4294967295, 0}, D.Big{0, 4294967295}) == True{} : Bool}

# --- the count's own spelling -------------------------------------------------------

law a_negative_count_prints_its_minus:
  {D.big.show(D.big.neg(D.Big{0, 3545})) == "-3545" : String}

law zero_prints_zero:
  {D.big.show(D.Big{0, 0}) == "0" : String}

law a_subtracting_program_can_go_negative:
  {D.big.show(D.part1("acc = acc + -4000")) == "-1974" : String}

# --- the parse's own shapes ---------------------------------------------------------
#
# The digit fold carries into the high digit (2^32 spelled whole) and
# past U32's reach; a leading '-' negates; and one line of either shape
# parses into its instruction, gate and all.

law the_digit_fold_carries_into_the_high_digit:
  {D.big.word("4294967296") == D.Big{1, 0} : D.Big}

law the_digit_fold_reaches_past_u32:
  {D.big.word("987654321098765") == D.Big{229956, 821579789} : D.Big}

law a_negative_word_parses_as_the_wrap:
  {D.big.word("-359") == D.Big{4294967295, 4294966937} : D.Big}

law a_plain_add_parses:
  {D.ins.of("acc = acc + -359") == D.Ins{False{}, D.Big{4294967295, 4294966937}, None{}} : D.Ins}

law a_gated_subtract_parses:
  {D.ins.of("acc = 2109 - acc if acc > 1055") == D.Ins{True{}, D.Big{0, 2109}, Some{D.Cond{False{}, D.Big{0, 1055}}}} : D.Ins}

# --- the statement's second half: the location IDs --------------------------------
#
# "there are exactly 40 location IDs which produce item number 2026:
# 412, 415, 416, 421, 422, 423, 424, 429, ..." - the sample's whole
# preimage counted, and its edges pinned: the first ID 412 and the last
# 507 locate pi, an isolated one 415 too, while 411 and 508 - one step
# outside the list on either side - locate 2027. Beyond the statement,
# the walk's own branches: both branches of a gate holding at once, one
# branch alone, an unreachable target holding none, and a dense run of
# two consecutive IDs - the seam the two branches hand each other.

law the_sample_holds_40_location_ids:
  {D.part2(sample.program()) == D.Big{0, 40} : D.Big}

law the_samples_first_location_is_412:
  {D.locate(sample.program(), D.Big{0, 412}) == D.Big{0, 2026} : D.Big}

law the_samples_last_location_is_507:
  {D.locate(sample.program(), D.Big{0, 507}) == D.Big{0, 2026} : D.Big}

law an_isolated_location_of_the_list:
  {D.locate(sample.program(), D.Big{0, 415}) == D.Big{0, 2026} : D.Big}

law the_id_below_the_list_locates_2027:
  {D.locate(sample.program(), D.Big{0, 411}) == D.Big{0, 2027} : D.Big}

law the_id_above_the_list_locates_2027:
  {D.locate(sample.program(), D.Big{0, 508}) == D.Big{0, 2027} : D.Big}

law a_reflecting_software_holds_one_location:
  {D.part2("acc = 10 - acc") == D.Big{0, 1} : D.Big}

law both_branches_of_a_gate_hold_their_own:
  {D.locate2("acc = acc + 100 if acc < 50", D.Big{0, 51}) == D.Big{0, 2} : D.Big}

law the_low_side_alone_holds_one:
  {D.locate2("acc = acc + 100 if acc < 50", D.Big{0, 49}) == D.Big{0, 1} : D.Big}

law an_unreachable_target_holds_none:
  {D.locate2("acc = 100 - acc if acc > 50", D.Big{0, 2026}) == D.Big{0, 0} : D.Big}

law a_dense_run_of_two:
  {D.locate2("acc = acc + -1 if acc > 49", D.Big{0, 49}) == D.Big{0, 2} : D.Big}
