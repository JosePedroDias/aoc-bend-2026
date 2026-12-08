import Base
import ./run.bend as D

# ===================================================================
# The laws of d08: the falsifiable claims the pipeline must answer to.
# ===================================================================
# `bend d08/PROOF.bend` is this folder's gate: it checks these claims
# beside the defs that prove them, one def of the same name per law.
#
# The statement's sample is the law surface - its parameters, all
# eleven published step strings, and the password itself - plus
# synthetic probes beyond the statement: the boundary the growth
# stops at, the line order, a seed already long enough, a password at
# the first letter, and a two-letter seed grown to its window's own
# tight boundary. Part 2 adds its own surface: the 64-bit kit, the
# trace's hops, and the protocol's shifted example in full.

def sample() -> String:
  # the statement's sample file, verbatim
  "Seed: abcde\nPassword start: 60\nPassword length: 8"

def shuffled() -> String:
  # the same file, its lines reordered - the parse reads labels, not
  # positions
  "Password length: 8\nSeed: abcde\nPassword start: 60"

# --- the statement's own unfolding ------------------------------------------------
#
# "Seed: abcde / Password start: 60 / Password length: 8": the three
# lines read by their labels, each parameter in its own field.

law the_sample_file_parses:
  {D.par.of(sample()) == D.Par{"abcde", 60n, 8n} : D.Par}

# The eleven steps the statement shows, each fed the published
# intermediate before it: step N takes the N letters that start from
# the Nth letter and copies them reversed to the end - "abcde" first
# doubling its own first letter.

law step_1_copies_the_letters_from_the_first:
  {D.step.of("abcde", 1n) == "abcdea" : String}

law step_2_copies_the_letters_from_the_second:
  {D.step.of("abcdea", 2n) == "abcdeacb" : String}

law step_3_copies_the_letters_from_the_third:
  {D.step.of("abcdeacb", 3n) == "abcdeacbedc" : String}

law step_4_copies_the_letters_from_the_fourth:
  {D.step.of("abcdeacbedc", 4n) == "abcdeacbedccaed" : String}

law step_5_copies_the_letters_from_the_fifth:
  {D.step.of("abcdeacbedccaed", 5n) == "abcdeacbedccaedebcae" : String}

law step_6_copies_the_letters_from_the_sixth:
  {D.step.of("abcdeacbedccaedebcae", 6n) == "abcdeacbedccaedebcaecdebca" : String}

law step_7_copies_the_letters_from_the_seventh:
  {D.step.of("abcdeacbedccaedebcaecdebca", 7n)
    == "abcdeacbedccaedebcaecdebcaaccdebc" : String}

law step_8_copies_the_letters_from_the_eighth:
  {D.step.of("abcdeacbedccaedebcaecdebcaaccdebc", 8n)
    == "abcdeacbedccaedebcaecdebcaaccdebcdeaccdeb" : String}

law step_9_copies_the_letters_from_the_ninth:
  {D.step.of("abcdeacbedccaedebcaecdebcaaccdebcdeaccdeb", 9n)
    == "abcdeacbedccaedebcaecdebcaaccdebcdeaccdebbedeaccde" : String}

law step_10_copies_the_letters_from_the_tenth:
  {D.step.of("abcdeacbedccaedebcaecdebcaaccdebcdeaccdebbedeaccde", 10n)
    == "abcdeacbedccaedebcaecdebcaaccdebcdeaccdebbedeaccdeacbedeaccd" : String}

law step_11_copies_the_letters_from_the_eleventh:
  {D.step.of("abcdeacbedccaedebcaecdebcaaccdebcdeaccdebbedeaccdeacbedeaccd", 11n)
    == "abcdeacbedccaedebcaecdebcaaccdebcdeaccdebbedeaccdeacbedeaccdceacbedeacc" : String}

# The growth run on the sample's own boundary - 60+8-1 = 67, the
# published parameters - stops at the published 71-letter string:
# sixty letters were not enough, seventy-one are.

law the_growth_reaches_the_published_string:
  {D.grow.of("abcde", 67n)
    == "abcdeacbedccaedebcaecdebcaaccdebcdeaccdebbedeaccdeacbedeaccdceacbedeacc" : String}

# "Once the string is long enough to contain the password": the stop
# is the boundary itself, reached exactly (step 10 lands on sixty)
# and by overshoot alike (one letter past still costs the step).

law the_growth_stops_the_moment_the_boundary_is_reached:
  {String.length(D.grow.of("abcde", 60n)) == 60n : Nat}

law one_letter_past_the_boundary_costs_one_step:
  {String.length(D.grow.of("abcde", 61n)) == 71n : Nat}

# The password is read from the start-th letter, 1-indexed, for len
# letters: the third letter of ten, four long.

law the_password_is_read_from_the_start_for_len:
  {D.pass.of("abcdefghij", 3n, 4n) == "cdef" : String}

# "So, in this example, the password is dceacbed."

law the_sample_password:
  {D.part1(sample()) == "dceacbed" : String}

# --- order --------------------------------------------------------------------------

# The parse reads labels: the lines in any order answer the same
# password.

law the_line_order_never_matters:
  {D.part1(shuffled()) == "dceacbed" : String}

# --- the degenerate cases ---------------------------------------------------------

# A seed already long enough grows not at all: the password is the
# seed's own letters.

law a_seed_already_long_enough_grows_not:
  {D.part1("Seed: abcdefgh\nPassword start: 2\nPassword length: 3")
    == "bcd" : String}

# The password can be the seed's own first letter.

law the_password_can_start_at_the_first_letter:
  {D.part1("Seed: abcde\nPassword start: 1\nPassword length: 1")
    == "a" : String}

# A two-letter seed grows to its window's tight boundary: step 2
# reads exactly the letters 2 and 3 of "aba", and the password is
# read from the grown string.

law a_two_letter_seed_grows_to_its_boundary:
  {D.part1("Seed: ab\nPassword start: 3\nPassword length: 2")
    == "aa" : String}

# --- part 2 ------------------------------------------------------------------------------
#
# The warden's protocol adds 10^14 to the start: the grown string is
# past storing - and the positions past a U32 - so the password is
# traced letter by letter, each position hopping back through the
# step that wrote it to the seed. The laws pin the 64-bit kit first,
# then the trace's own hops on the sample's published positions, then
# the deep path - the protocol's own example in full, eight letters
# each traced from 10^14 down to the seed.

# The carry crosses the word boundary; the borrow crosses back.
law p2_the_carry_crosses_the_word_boundary:
  {D.big.add(D.Big{0, 4294967295}, D.big.of(1)) == D.Big{1, 0} : D.Big}

law p2_the_borrow_crosses_back:
  {D.big.sub(D.Big{1, 0}, D.big.of(1)) == D.Big{0, 4294967295} : D.Big}

# The high limbs decide first; the low limbs break the tie; the le
# holds on equals.
law p2_the_high_limbs_decide_first:
  {D.big.is.lt(D.Big{1, 0}, D.Big{0, 4294967295}) == False{} : Bool}

law p2_the_low_limbs_break_the_tie:
  {D.big.is.lt(D.Big{1, 4}, D.Big{1, 5}) == True{} : Bool}

law p2_the_le_holds_on_equals:
  {D.big.is.le(D.Big{7, 9}, D.Big{7, 9}) == True{} : Bool}

# The schoolbook: 65535*65535 stays inside a U32, 65537*65537 crosses
# the word boundary, the extremes' product is 2^64 - 2^33 + 1.
law p2_the_product_of_the_sixteen_bit_extremes:
  {D.big.mul(65535, 65535) == D.Big{0, 4294836225} : D.Big}

law p2_the_product_crosses_the_word_boundary:
  {D.big.mul(65537, 65537) == D.Big{1, 131073} : D.Big}

law p2_the_product_of_the_full_words:
  {D.big.mul(4294967295, 4294967295) == D.Big{4294967294, 1} : D.Big}

law p2_a_mid_size_product:
  {D.big.mul(123456, 654321) == D.Big{18, 3470442048} : D.Big}

# (2^32 + 2)/2 = 2^31 + 1: the halving brings the high limb's last
# bit down.
law p2_the_halving_is_exact:
  {D.big.halve(D.Big{1, 2}) == D.Big{0, 2147483649} : D.Big}

# The protocol's shift: 10^14 spelled as a product, pinned as limbs.
law p2_the_shift_is_ten_to_the_fourteen:
  {D.p2.shift() == D.Big{23283, 276447232} : D.Big}

# The length after the sample's own ten steps is the published sixty;
# past 2^32 the triangle still lands exactly (L_14142136 is the first
# length past 10^14).
law p2_the_length_after_the_sample_s_ten_steps:
  {D.len.at(5, 10) == D.Big{0, 60} : D.Big}

law p2_the_deep_triangle_lands:
  {D.len.at(5, 14142136) == D.Big{23283, 288839553} : D.Big}

# The writing step: position 60 was written by step 10 (L_10 = 60
# exactly), one past by step 11, the seed's next letter by step 1 -
# and the deep position 10^14+60 by step 14142136.
law p2_the_writing_step_of_the_sample_s_password:
  {D.written.by(D.Big{0, 60}, 5) == 10 : U32}

law p2_the_writing_step_one_past:
  {D.written.by(D.Big{0, 61}, 5) == 11 : U32}

law p2_the_first_step_writes_the_seed_s_next_letter:
  {D.written.by(D.Big{0, 6}, 5) == 1 : U32}

law p2_the_deep_writing_step:
  {D.written.by(D.Big{23283, 276447292}, 5) == 14142136 : U32}

# The hops: 60 was step 10's last letter and traces to position 10;
# 10 was step 3's second and traces to 4 - inside the seed; the deep
# position traces to 26534397, one hop down from 10^14.
law p2_the_first_hop_of_the_password_s_first_letter:
  {D.trace.back(D.Big{0, 60}, 5, 10) == D.Big{0, 10} : D.Big}

law p2_the_second_hop_lands_in_the_seed:
  {D.trace.back(D.Big{0, 10}, 5, 3) == D.Big{0, 4} : D.Big}

law p2_the_deep_hop:
  {D.trace.back(D.Big{23283, 276447292}, 5, 14142136) == D.Big{0, 26534397} : D.Big}

# The traced password agrees with part 1's grown string letter for
# letter - the sample's own unshifted password - and a password
# inside the seed never hops at all.
law p2_the_zero_shift_agrees_with_part_1:
  {D.p2.of("abcde", D.Big{0, 60}, 8n) == "dceacbed" : String}

law p2_the_password_can_live_in_the_seed:
  {D.p2.of("abcde", D.Big{0, 2}, 3n) == "bcd" : String}

# The protocol's own example, gated one letter deep first: the file's
# parameters read, the start shifted by 10^14, the letter traced.
law p2_the_new_protocol_traces_deep:
  {D.part2("Seed: abcde\nPassword start: 60\nPassword length: 1")
    == "e" : String}

# The protocol's own example in full: "you can find the correct
# password ... edebcaac". Eight letters, each traced from 10^14 and
# past it down to the seed - the whole deep pipeline, gated.
law p2_the_shifted_sample_answers_edebcaac:
  {D.part2(sample()) == "edebcaac" : String}
