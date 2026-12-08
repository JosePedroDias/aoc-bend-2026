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
# tight boundary.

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
