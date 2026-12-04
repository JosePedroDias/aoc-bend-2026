import Base
import ./run.bend as D

# ===================================================================
# The laws of d04: the falsifiable claims the pipeline must answer to.
# ===================================================================
# `bend d04/PROOF.bend` is this folder's gate: it checks these claims
# beside the defs that prove them, one def of the same name per law.
#
# The statement's six barcodes are the laws, one per line plus the
# sum - and the traps beside them: a period that does not divide the
# length (?rv keeps 2), a class whose knowns sit apart with wildcards
# between (o??v???y refuses 1), and the line itself as the only
# period.

# rgb repeated: one triple of instructions is the shortest.
law the_full_period_is_rgb:
  {D.part1("rgbrgbrgbr\n") == 3 : U32}

# The list need not divide the length: vr, cut off mid-repeat, lands v
# on the leading wildcard - two instructions.
law a_wildcard_head_takes_two:
  {D.part1("?rv\n") == 2 : U32}

# o and v share one class at k=1 though three wildcards sit between:
# wildcards never absorb a conflict, so five is the least.
law wildcards_never_absorb_a_conflict:
  {D.part1("o??v???y\n") == 5 : U32}

# b and v clash inside one class at k=3; four is the least.
law two_knowns_pin_four:
  {D.part1("??bg?v??\n") == 4 : U32}

# One known color among seven wildcards: a single instruction.
law one_known_color_is_one_instruction:
  {D.part1("??b?????\n") == 1 : U32}

# Nothing legible at all: any single instruction does.
law fully_illegible_is_one_instruction:
  {D.part1("???\n") == 1 : U32}

# The statement's example, end to end: 3 + 2 + 5 + 4 + 1 + 1.
law the_statement_sums_sixteen:
  {D.part1("rgbrgbrgbr\n?rv\no??v???y\n??bg?v??\n??b?????\n???\n") == 16 : U32}

# --- beyond the statement ------------------------------------------------

# o and v with one wildcard between: k=1 still fails - the wildcard
# takes o's state forward, so v meets it - and k=2 fails through the
# class {o, v}; the line itself is the period.
law a_wildcard_between_knowns_still_clashes:
  {D.part1("o?v\n") == 3 : U32}

# Three distinct knowns: no list shorter than the line repeats them.
law the_line_itself_is_a_period:
  {D.part1("rov\n") == 3 : U32}

# Alternating colors compress to two, though the length is odd.
law alternating_colors_need_two:
  {D.part1("roror\n") == 2 : U32}

# Empty lines are not barcodes: the wildcards' 1 plus ?rv's 2.
law empty_lines_are_not_barcodes:
  {D.part1("\n???\n\n?rv\n") == 3 : U32}

# No barcodes at all: nothing to print, nothing to pay.
law an_empty_input_costs_nothing:
  {D.part1("\n") == 0 : U32}

# --- part 2 -----------------------------------------------------------------
#
# The document is one barcode: the newlines were never really there.
# The same class rule over the whole concatenation, and the statement's
# 14-line document (70 cells) answers 16, its witness rrovbrgogryybvro.

# A barcode split across lines keeps its part 1 price.
law p2_newlines_never_mattered:
  {D.part2("?r\nv\n") == 2 : U32}

# Three lines, one rgb period underneath.
law p2_three_lines_one_rgb:
  {D.part2("rg\nb\nrgbr\n") == 3 : U32}

# The statement's document, end to end: 70 cells, 16 instructions.
law p2_the_statement_answers_sixteen:
  {D.part2("rro??\n?g\n?g???\n??r?????\n??g?\n??\nyy?v?o\n???v\nb?g??\n?y??v?or\n????r?o\n??\n?????\n?r??v?r\n") == 16 : U32}

# The forked twin answers the same - 16 windows over 70 candidates, so
# this law also hits the over-forked empty ones wrapping to none.
law p2_the_forked_walker_agrees:
  {D.part2.parallel("rro??\n?g\n?g???\n??r?????\n??g?\n??\nyy?v?o\n???v\nb?g??\n?y??v?or\n????r?o\n??\n?????\n?r??v?r\n") == 16 : U32}

# --- the floor: the lines' costs bound the document's -------------------------
#
# A period that reproduces the document reproduces every line - a
# line is a contiguous chunk of it, its residue classes mod k inside
# the document's - so cost(line) <= cost(document), and the greatest
# per-line cost is a floor no candidate can pass below. The floored
# twin (part2.floored) scans from there; measured on the input the
# floor skips only cheap deaths, so the shipped part 2 keeps scanning
# from k = 1 (d04/README.md), and the twin stays as the floor's
# witness.

# The statement's dearest line: yy?v?o, whose k=3, 4 and 5 each
# clash (y against v, then y against o twice) - six.
law p2_the_dearest_line_costs_six:
  {D.lines.max("rro??\n?g\n?g???\n??r?????\n??g?\n??\nyy?v?o\n???v\nb?g??\n?y??v?or\n????r?o\n??\n?????\n?r??v?r\n") == 6 : U32}

# The floor is sound end to end: the scan started at the lines'
# maximum still answers the statement's 16.
law p2_the_lines_floor_the_scan:
  {D.part2.floored("rro??\n?g\n?g???\n??r?????\n??g?\n??\nyy?v?o\n???v\nb?g??\n?y??v?or\n????r?o\n??\n?????\n?r??v?r\n") == 16 : U32}

# The floor may sit exactly on the answer: one line, three distinct
# colors - the floor is 3, the answer is 3, and the scan from 3 still
# finds it. A floor above the answer would skip past it; this is the
# tight edge of the claim that it cannot.
law p2_the_floor_may_be_the_answer:
  {D.part2.floored("rov\n") == 3 : U32}
