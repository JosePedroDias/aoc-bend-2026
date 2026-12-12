import Base
import ./run.bend as D

# ===================================================================
# The laws of d09: the falsifiable claims the pipeline must answer to.
# ===================================================================
# `bend d09/PROOF.bend` is this folder's gate: it checks these claims
# beside the defs that prove them, one def of the same name per law.
#
# The statement's boards are the law surface: the 6x6 walkthrough and
# its published deduction (sample6x6a/b.txt), the larger 10x10 and its
# published deduction (sample10x10a/b.txt), the tiny 3x3, and the
# statement's own 26x3 position-factor example - plus synthetic probes
# beyond the statement: the degenerate boards, the blocked arm, the
# closed loop, the score's own arithmetic, and - since the port landed -
# the repair itself: part 2's answer pinned over the statement's boards.

def sample.walk() -> String:
  # the statement's first board, verbatim (sample6x6a.txt)
  "...#..\n......\nF...F.\nL..7..\n......\n...#.."

def sample.walk.done() -> String:
  # the same board, deduced as far as the statement shows it
  # (sample6x6b.txt)
  "F-7#F7\nL.....\nF..JF.\nL..7..\nF.....\nL-J#LJ"

def sample.tiny() -> String:
  # the statement's tiny board - no damaged traces at all
  "F-7\n|#|\nL-J"

def sample.large() -> String:
  # the statement's larger board, verbatim (sample10x10a.txt)
  "..........\n.|.F..|...\n..|....-..\n...L.F-..J\nL...#...-.\n.....-...|\n..7#L..|..\n|.........\n..||..-.-.\n.........."

def sample.large.done() -> String:
  # the larger board, deduced as far as the statement shows it
  # (sample10x10b.txt)
  "F7F-.....7\n|||F..|L..\n..||FJL-..\n...LJF-..J\nL..7#L..-7\nF..JF-.F7|\n|F7#L..|||\n|||F...JLJ\n||||..---7\nLJLJL----J"

# --- the statement's own unfolding ------------------------------------------
#
# "This mainboard has many damaged traces, but there are a few damaged
# traces that could only possibly be a single shape. For instance, the
# top left corner must be an `F` shape, since there is no trace above it
# or to its left" - the walkthrough deduces F, 7, then the dash between
# them, "and so on" to the published board.

law the_walkthrough_deduces_the_published_board:
  {D.render.of(sample.walk()) == sample.walk.done() : String}

law the_walkthrough_costs_290521_microseconds:
  {D.part1(sample.walk()) == D.Score{0, 290521} : D.Score}

# The published deduction, fed back in, is its own answer: nothing left
# to deduce, the same traces timed.

law the_walkthroughs_deduction_costs_the_same:
  {D.part1(sample.walk.done()) == D.Score{0, 290521} : D.Score}

# The tiny board: every trace known, deduced to itself.

law the_tiny_board_deduces_to_itself:
  {D.render.of(sample.tiny()) == "F-7\n|#|\nL-J" : String}

law the_tiny_board_costs_50104_microseconds:
  {D.part1(sample.tiny()) == D.Score{0, 50104} : D.Score}

# The larger board: "a lot of damaged traces".

law the_larger_board_deduces_the_published_board:
  {D.render.of(sample.large()) == sample.large.done() : String}

law the_larger_board_costs_1853455_microseconds:
  {D.part1(sample.large()) == D.Score{0, 1853455} : D.Score}

law the_larger_deduction_costs_the_same:
  {D.part1(sample.large.done()) == D.Score{0, 1853455} : D.Score}

# --- the statement's own arithmetic -----------------------------------------
#
# "the print time of a tile in the bottom-right corner of a board which
# is 26 tiles tall and 3 tiles wide would be multiplied by a position
# factor of 2026 (1 + 25 + 2000). (If that bottom-right tile were a `J`
# shape, it would take a total of 26338 microseconds (13 * 2026) to
# print that one trace.)" - the board that is exactly that, nothing else.

def sample.corner() -> String:
  # the statement's position-factor example: a board 26 tiles tall and 3
  # wide, its bottom-right tile a J - factor 2026, thirteen times it
  String.repeat("###\n", 25n) ++ "##J"

law the_corner_j_of_a_26_by_3_costs_26338:
  {D.part1(sample.corner()) == D.Score{0, 26338} : D.Score}

# --- the synthetic probes ----------------------------------------------------
#
# A lone damaged trace: every direction closes on the frame, no shape
# fits, nothing prints.

law a_lone_damaged_trace_stays_damaged:
  {D.render.of(".") == "." : String}

law a_lone_damaged_trace_costs_nothing:
  {D.part1(".") == D.Score{0, 0} : D.Score}

# A known trace pointing at a damaged corner: the direction is forced,
# but no shape fits it - its other arm is blocked by the frame - so the
# trace stays damaged, and the known trace still prints.

law a_forced_trace_no_shape_fits_stays_damaged:
  {D.render.of(".-") == ".-" : String}

law the_forced_trace_scores_only_its_neighbor:
  {D.part1(".-") == D.Score{0, 3003} : D.Score}

# A two-by-two of damaged traces: the corner deduces an F, and the
# cascade closes the whole loop.

law a_two_by_two_deduces_a_closed_loop:
  {D.render.of("..\n..") == "F7\nLJ" : String}

law the_closed_loop_costs_20060:
  {D.part1("..\n..") == D.Score{0, 20060} : D.Score}

# --- the statement's second half: the repair -----------------------------------
#
# Part 2's search gated over the statement's boards. These run the
# whole bank - the free records, the definite unions, the passes, the
# branches, the completion - and pin the repair's print time board by
# board: the walkthrough's 662985, the larger board's 2663193, and the
# degenerate ones (a board with no free cells needs no repair, so its
# answer is its part 1; the two-by-two's loop the sweep itself closes).
# The values came out of the python prototype this port was diffed
# against and its independent repair checker, both retired since.

law the_walkthroughs_repair_costs_662985_microseconds:
  {D.part2(sample.walk()) == D.Score{0, 662985} : D.Score}

law the_larger_boards_repair_costs_2663193_microseconds:
  {D.part2(sample.large()) == D.Score{0, 2663193} : D.Score}

law the_tiny_boards_repair_costs_the_same:
  {D.part2(sample.tiny()) == D.Score{0, 50104} : D.Score}

law the_two_by_two_repair_costs_the_same:
  {D.part2("..\n..") == D.Score{0, 20060} : D.Score}

# --- the score's own arithmetic ----------------------------------------------
#
# The pair carries at a billion: the rest stays below one, every product
# below 1.9e6, so the low limb never wraps.

law the_carry_crosses_at_a_billion:
  {D.score.summed(0, 1000000000) == D.Score{1, 0} : D.Score}

law the_rest_holds_short_of_a_billion:
  {D.score.summed(0, 999999999) == D.Score{0, 999999999} : D.Score}

law a_billions_score_prints_zero_padded:
  {D.score.show(D.Score{7, 42}) == "7000000042" : String}

law a_limbless_score_prints_alone:
  {D.score.show(D.Score{0, 290521}) == "290521" : String}

# --- the tiles ----------------------------------------------------------------
#
# The six shapes' masks round-trip through their base times, the
# statement's table pinned one shape at a time.

law the_pipe_masks_up_down_and_costs_two:
  {D.base.of(D.mask.of('|')) == 2 : U32}

law the_dash_masks_left_right_and_costs_three:
  {D.base.of(D.mask.of('-')) == 3 : U32}

law the_f_masks_down_right_and_costs_five:
  {D.base.of(D.mask.of('F')) == 5 : U32}

law the_seven_masks_down_left_and_costs_seven:
  {D.base.of(D.mask.of('7')) == 7 : U32}

law the_ell_masks_up_right_and_costs_eleven:
  {D.base.of(D.mask.of('L')) == 11 : U32}

law the_jay_masks_up_left_and_costs_thirteen:
  {D.base.of(D.mask.of('J')) == 13 : U32}

law the_obstruction_masks_every_direction:
  {D.mask.of('#') == 15 : U32}

law the_damaged_trace_masks_none:
  {D.mask.of('.') == 0 : U32}

law the_obstruction_prints_no_time:
  {D.base.of(15) == 0 : U32}