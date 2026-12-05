import Base
import ./run.bend as D

# ===================================================================
# The laws of d05: the falsifiable claims the pipeline must answer to.
# ===================================================================
# `bend d05/PROOF.bend` is this folder's gate: it checks these claims
# beside the defs that prove them, one def of the same name per law.
#
# The statement's button examples are the laws - each kind's presses,
# the sequences its reachable list spells, and the sample row itself -
# plus the string-model witnesses beyond the statement: the display is
# digits, leading zeros included, and [A] keys on the value.

# --- the parse ---------------------------------------------------------------

# The sample row holds the statement's six buttons, one per word.
law the_sample_row_holds_six_buttons:
  {D.btns.count("[9] [*9] [/2] [1->9] [oct] [bksp]") == 6 : U32}

# An unknown word is no button; a known one beside it still parses.
law an_unknown_word_is_no_button:
  {D.btns.count("[x] [9]") == 1 : U32}

# The row's ends never matter: files end with newlines.
law trimmed_ends_never_matter:
  {D.btns.count("[9] [*9]\n") == 2 : U32}

# An empty text holds no buttons at all.
law an_empty_text_holds_no_buttons:
  {D.btns.count("") == 0 : U32}

# --- [A] ----------------------------------------------------------------------

# The statement: pushing [3] on 0 changes the value to 3.
law a_digit_replaces_the_zero_display:
  {D.press.all(D.btns.of("[3]"), "0") == "3" : String}

# The statement: a second [3] changes the value to 33.
law a_digit_appends_to_a_nonzero_display:
  {D.press.all(D.btns.of("[3]"), "3") == "33" : String}

# --- [*A] ----------------------------------------------------------------------

# The statement: [*11] on 0 leaves the value 0.
law mul_keeps_the_zero_display:
  {D.press.all(D.btns.of("[*11]"), "0") == "0" : String}

# The statement: [*11] on 123 changes the value to 1353.
law mul_multiplies_the_display:
  {D.press.all(D.btns.of("[*11]"), "123") == "1353" : String}

# --- [/A] -----------------------------------------------------------------------

# The statement: [/7] on 118 changes the value to 16.
law div_floors_the_display:
  {D.press.all(D.btns.of("[/7]"), "118") == "16" : String}

# The statement: [/7] again changes the value to 2.
law div_floors_again:
  {D.press.all(D.btns.of("[/7]"), "16") == "2" : String}

# --- [A->B] ----------------------------------------------------------------------

# The statement: [1->8] on 101 changes the value to 808.
law swap_rewrites_every_instance:
  {D.press.all(D.btns.of("[1->8]"), "101") == "808" : String}

# The statement: [0->8] on 0 changes the value to 8 - the 0 display
# holds one 0.
law swap_sees_the_zero_display:
  {D.press.all(D.btns.of("[0->8]"), "0") == "8" : String}

# --- [oct] ------------------------------------------------------------------------

# The statement: [oct] on 123 changes the value to 173.
law oct_shows_the_octal_digits:
  {D.press.all(D.btns.of("[oct]"), "123") == "173" : String}

# The statement: [oct] again changes the value to 255.
law oct_reads_the_reading_again:
  {D.press.all(D.btns.of("[oct]"), "173") == "255" : String}

# --- [bksp] -------------------------------------------------------------------------

# The statement: [bksp] on 26 changes the value to 2.
law bksp_drops_the_rightmost_digit:
  {D.press.all(D.btns.of("[bksp]"), "26") == "2" : String}

# The statement: [bksp] again changes the value to 0.
law bksp_takes_a_lone_digit_to_zero:
  {D.press.all(D.btns.of("[bksp]"), "2") == "0" : String}

# The statement: [bksp] again still leaves the value 0.
law bksp_keeps_the_zero_display:
  {D.press.all(D.btns.of("[bksp]"), "0") == "0" : String}

# --- the statement's sequences ------------------------------------------------------

# 1: [9][oct][bksp].
law nine_oct_bksp_reaches_one:
  {D.press.all(D.btns.of("[9] [oct] [bksp]"), "0") == "1" : String}

# 2: [9][/2][/2].
law nine_over_two_over_two_reaches_two:
  {D.press.all(D.btns.of("[9] [/2] [/2]"), "0") == "2" : String}

# 8: [9][*9][bksp].
law nine_times_nine_bksp_reaches_eight:
  {D.press.all(D.btns.of("[9] [*9] [bksp]"), "0") == "8" : String}

# 89: [9][*9][1->9].
law nine_times_nine_swapped_reaches_eighty_nine:
  {D.press.all(D.btns.of("[9] [*9] [1->9]"), "0") == "89" : String}

# 13: [9][oct][oct].
law oct_oct_reaches_thirteen:
  {D.press.all(D.btns.of("[9] [oct] [oct]"), "0") == "13" : String}

# The whole sample row, pressed in order: 9, 81, 40, 40 (no 1 to
# swap), octal 50, then the backspace - 5, a value the statement's own
# list reaches another way.
law the_sample_row_pressed_in_order_reaches_five:
  {D.press.all(D.btns.of("[9] [*9] [/2] [1->9] [oct] [bksp]"), "0") == "5" : String}

# --- beyond the statement: the display is digits -------------------------------------

# A swap mints leading zeros: [1->0] on 10 shows "00", not "0".
law swap_can_show_leading_zeros:
  {D.press.all(D.btns.of("[1->0]"), "10") == "00" : String}

# The [A] rule keys on the VALUE 0: [3] on "00" answers "3", not
# "003".
law a_zero_valued_display_is_replaced:
  {D.press.all(D.btns.of("[3]"), "00") == "3" : String}

# And the swap counts the digits it sees: two 0s in "00", so [0->8]
# answers 88 - the string model's whole point.
law swap_counts_the_leading_zeros:
  {D.press.all(D.btns.of("[0->8]"), "00") == "88" : String}

# --- part 1 ---------------------------------------------------------------------------

# The statement's whole example: the sample row's twenty-two distinct
# values, 4268 in all.
law the_sample_sums_four_thousand_two_hundred_sixty_eight:
  {D.part1("[9] [*9] [/2] [1->9] [oct] [bksp]") == 4268 : U32}

# --- part 1, beyond the statement ------------------------------------------------------

# One digit button: 0, 9, 99 and 999 - three presses append thrice.
law one_digit_button_sums_one_thousand_one_hundred_seven:
  {D.part1("[9]") == 1107 : U32}

# A button that never moves the display: 0 alone.
law a_dead_button_sums_zero:
  {D.part1("[bksp]") == 0 : U32}

# An empty row: nothing to press, 0 alone.
law an_empty_row_sums_zero:
  {D.part1("") == 0 : U32}

# Two digit buttons, every append reachable: 3, 4, 33..44, 333..444.
law two_digit_buttons_sum_every_append:
  {D.part1("[3] [4]") == 3269 : U32}

# A row that mints the leading-zero display "00" on its third press:
# its value is 0, already counted, and no fourth press ever acts on
# the display - "00" adds nothing.
law a_leading_zero_display_adds_nothing:
  {D.part1("[1] [0] [1->0]") == 444 : U32}

# --- part 2 --------------------------------------------------------------------------
#
# The statement's whole example - the sample row under the cap, any
# number of presses - answers 35332647, and that law is the one this
# gate does not carry: the closure it runs costs the proof checker
# minutes, and a gate must stay fast enough to actually run (the
# pipeline's rule: about a minute at most). `bend d05/run.bend`
# answers 35332647 on the sample row in under a second - the run is
# that check - while the closures below pin the cap's every edge at a
# size the gate can afford.

# --- part 2, beyond the statement ------------------------------------------------------

# One digit button: the appends cap at four digits - 0, 9, 99, 999,
# 9999, never a fifth 9.
law p2_one_digit_button_caps_its_appends:
  {D.part2("[9]") == 11106 : U32}

# The backspace never escapes: the same five displays, appended and
# walked back, the same sum.
law p2_the_backspace_walks_the_same_row:
  {D.part2("[9] [bksp]") == 11106 : U32}

# A row that must swap its way off zero: [0->6] mints 6, the doubles
# run 12, 24, ... 6144 - and 6144 doubled is the five-digit 12288 the
# screen refuses - while the swap keeps meeting the 0 inside 3072
# (3672). Fourteen displays, 23298.
law p2_a_swapped_seed_doubles_to_the_cap:
  {D.part2("[0->6] [*2]") == 23298 : U32}

# Multiplication alone never leaves zero: the seed, and nothing.
law p2_mul_alone_never_leaves_zero:
  {D.part2("[*2]") == 0 : U32}

# No buttons at all: the seed alone.
law p2_no_buttons_sum_the_seed:
  {D.part2("") == 0 : U32}
