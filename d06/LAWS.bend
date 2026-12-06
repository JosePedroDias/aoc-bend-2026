import Base
import ./run.bend as D

# ===================================================================
# The laws of d06: the falsifiable claims the pipeline must answer to.
# ===================================================================
# `bend d06/PROOF.bend` is this folder's gate: it checks these claims
# beside the defs that prove them, one def of the same name per law.
#
# The statement's sample manual is the law surface - its wires, its
# corners, its middle - plus synthetic grids beyond the statement.

# --- the parse -----------------------------------------------------------------

# The statement's sample manual: seven lines, twelve wires.
law the_sample_manual_holds_twelve_wires:
  {D.edges.count("7-8\n6-9,8\n1-4,6\n5-7,6,2\n9-2,4\n3-1\n8-3") == 12 : U32}

# A line without two words holds no wires at all.
law a_line_without_two_words_holds_no_wires:
  {D.edges.count("7-8\n9") == 1 : U32}

# A word that is no number - the empty word a trailing dash leaves - is
# no target.
law a_word_that_is_no_number_holds_no_wires:
  {D.edges.count("7-8\n3-") == 1 : U32}

# Wires are undirectional: light 8 is wired to 7 (its own line), 6 (a
# target of 6's line) and 3 (its own line's target).
law every_wire_counts_at_both_ends:
  {D.nbrs.count("7-8\n6-9,8\n1-4,6\n5-7,6,2\n9-2,4\n3-1\n8-3", 8) == 3 : U32}

# The statement's unfolding: the middle light holds four wires.
law the_middle_light_holds_four_wires:
  {D.nbrs.count("7-8\n6-9,8\n1-4,6\n5-7,6,2\n9-2,4\n3-1\n8-3", 6) == 4 : U32}

# A light that appears only as a target keeps its wires: 2 never keys a
# line, yet 5 and 1 are its neighbors.
law a_target_only_light_keeps_its_wires:
  {D.nbrs.count("5-1,2\n1-2", 2) == 2 : U32}

# --- the corners ------------------------------------------------------------------

# The sample grid holds exactly four degree-two lights: 2, 3, 4, 7.
law the_grid_holds_four_corners:
  {D.corners.count("7-8\n6-9,8\n1-4,6\n5-7,6,2\n9-2,4\n3-1\n8-3") == 4 : U32}

# A corner is its own seed: zero wires away from itself.
law a_corner_sits_on_the_frontier_at_zero:
  {D.dist.of("7-8\n6-9,8\n1-4,6\n5-7,6,2\n9-2,4\n3-1\n8-3", 7) == 0 : U32}

# An edge light sits one wire from its nearest corner (3).
law an_edge_light_sits_one_wire_away:
  {D.dist.of("7-8\n6-9,8\n1-4,6\n5-7,6,2\n9-2,4\n3-1\n8-3", 1) == 1 : U32}

# The middle sits two wires from its nearest corner.
law the_middle_sits_two_wires_from_a_corner:
  {D.dist.of("7-8\n6-9,8\n1-4,6\n5-7,6,2\n9-2,4\n3-1\n8-3", 6) == 2 : U32}

# --- part 1 -----------------------------------------------------------------------

# The statement's own example: the light in the middle is 6.
law the_sample_grids_middle_is_six:
  {D.part1("7-8\n6-9,8\n1-4,6\n5-7,6,2\n9-2,4\n3-1\n8-3") == 6 : U32}

# --- part 2 -----------------------------------------------------------------------

# The statement's own orientation example: anchors at (11,20), (10,22)
# and (12,20), target light 7 - its coordinates are 12,22.
law p2_the_statements_example_rows_to_twelve:
  {D.p2.r.of(D.p2.of("7-8\n6-9,8\n1-4,6\n5-7,6,2\n9-2,4\n3-1\n8-3", 11, 20, 10, 22, 12, 20, 7)) == 12 : U32}

law p2_the_statements_example_columns_to_twenty_two:
  {D.p2.c.of(D.p2.of("7-8\n6-9,8\n1-4,6\n5-7,6,2\n9-2,4\n3-1\n8-3", 11, 20, 10, 22, 12, 20, 7)) == 22 : U32}

# The statement's example has exactly one answer - the degenerate
# diamond intersections do not survive the corner checks.
law p2_the_statements_example_is_unique:
  {D.p2.n.of(D.p2.of("7-8\n6-9,8\n1-4,6\n5-7,6,2\n9-2,4\n3-1\n8-3", 11, 20, 10, 22, 12, 20, 7)) == 1 : U32}

# An anchor oriented onto itself: target light 1 lands at its own
# anchor coordinates.
law p2_an_anchor_lands_on_itself:
  {D.p2.r.of(D.p2.of("7-8\n6-9,8\n1-4,6\n5-7,6,2\n9-2,4\n3-1\n8-3", 11, 20, 10, 22, 12, 20, 1)) == 11 : U32}

law p2_an_anchor_lands_on_itself_column:
  {D.p2.c.of(D.p2.of("7-8\n6-9,8\n1-4,6\n5-7,6,2\n9-2,4\n3-1\n8-3", 11, 20, 10, 22, 12, 20, 1)) == 20 : U32}

# --- part 1, beyond the statement ---------------------------------------------------

# The manual's line order never matters: a shuffled sample answers the
# same.
law the_lines_order_never_matters:
  {D.part1("3-1\n8-3\n5-7,6,2\n6-9,8\n9-2,4\n7-8\n1-4,6") == 6 : U32}

# Beyond the statement: a relabelled 3x3 grid (id 100+10r+c) has its
# middle at 111 - the model keys on the wires, not the labels.
law a_relabelled_grid_still_finds_its_middle:
  {D.part1("100-101,110\n101-102,111\n102-112\n110-111,120\n111-121,112\n112-122\n120-121\n121-122") == 111 : U32}

# An empty manual answers 0.
law an_empty_manual_answers_zero:
  {D.part1("") == 0 : U32}
