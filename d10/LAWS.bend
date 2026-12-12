import Base
import ./run.bend as D

# ===================================================================
# The laws of d10: the falsifiable claims the pipeline must answer to.
# ===================================================================
# `bend d10/PROOF.bend` is this folder's gate: it checks these claims
# beside the defs that prove them, one def of the same name per law.
#
# The statement's sample expanse is the law surface - its three
# regions (each shown alone in the statement, so each is its own
# literal), their instruction counts, the statement's own robot walks
# and the product itself - plus synthetic expanses beyond the
# statement: the split regions, the summed robots, the wall detour,
# the digit order, and the empty text.

def sample() -> String:
  # the statement's sample expanse, verbatim - three regions of walls,
  # robots and shelters
  "###################\n#@#...#@....#@....#\n#.#.#.#.###.#.#####\n#...#.#.#.#.#.#...#\n#.#####.#.#.#.#.#.#\n#....S#...#S#...#S#\n###################\n\n#########################\n#@..#.#@....#@..#.#@....#\n#.###.#.#####.#.#.#####.#\n#.....#.#...#.#.#.#.#...#\n#####.#.#.###.###.#.#.###\n#....S#....S#....S#....S#\n#########################\n\n#########################\n#@..#...#@....#.#@......#\n#.#.#.#.#.#####.#.#.#####\n#.#...#.#.#.....#.#.....#\n#.#######.#.###.#.#####.#\n#...#...#.#...#.#.#...#.#\n#.#.#.###.###.#.#.###.#.#\n#.#....S#.....#S#...#..S#\n#########################"

def region.one() -> String:
  # the statement's first region, shown alone in the statement
  "###################\n#@#...#@....#@....#\n#.#.#.#.###.#.#####\n#...#.#.#.#.#.#...#\n#.#####.#.#.#.#.#.#\n#....S#...#S#...#S#\n###################"

def region.two() -> String:
  # the statement's second region
  "#########################\n#@..#.#@....#@..#.#@....#\n#.###.#.#####.#.#.#####.#\n#.....#.#...#.#.#.#.#...#\n#####.#.#.###.###.#.#.###\n#....S#....S#....S#....S#\n#########################"

def region.three() -> String:
  # the statement's third region
  "#########################\n#@..#...#@....#.#@......#\n#.#.#.#.#.#####.#.#.#####\n#.#...#.#.#.....#.#.....#\n#.#######.#.###.#.#####.#\n#...#...#.#...#.#.#...#.#\n#.#.#.###.###.#.#.###.#.#\n#.#....S#.....#S#...#..S#\n#########################"

# --- the parse ---

# The sample expanse holds three regions, no more.
law the_sample_holds_three_regions:
  {D.regions.count(sample()) == 3 : U32}

# A region ends at a blank line: two corridors split by one answer as
# two regions, their instruction counts multiplied (1 * 3).
law a_blank_line_splits_two_regions:
  {D.part1("####\n#@S#\n####\n\n######\n#@..S#\n######") == "3" : String}

# Without the blank line the same corridors are one region, its two
# robots' walks summed (1 + 3).
law one_region_sums_its_robots:
  {D.part1("##########\n#@S##@..S#\n##########") == "4" : String}

# Region indices follow scan order: the third of three tiny regions is
# the two-instruction one, not the first (a reversed region bag would
# answer the first's 1).
law the_third_region_of_three_answers_two:
  {D.region.sum.at("####\n#@S#\n####\n\n######\n#@..S#\n######\n\n#####\n#@.S#\n#####", 2) == 2 : U32}

# A region that holds no robot needs no instructions and never joins
# the product: a walls-only expanse beside a one-instruction region
# answers one, not zero.
law a_region_without_robots_never_joins:
  {D.part1("###\n###\n\n####\n#@S#\n####") == "1" : String}

# --- the regions' instruction counts ---

# The statement's first region: three robots, twenty-eight
# instructions.
law the_first_region_answers_28:
  {D.region.sum.at(region.one(), 0) == 28 : U32}

# The statement's second region: four robots, thirty-six
# instructions.
law the_second_region_answers_36:
  {D.region.sum.at(region.two(), 0) == 36 : U32}

# The statement's third region: three robots, forty-eight
# instructions.
law the_third_region_answers_48:
  {D.region.sum.at(region.three(), 0) == 48 : U32}

# --- the statement's own robot walks ---

# The statement's leftmost robot of the first region: DDDDRRRR,
# eight instructions.
law the_leftmost_robot_walks_eight:
  {D.robot.dist.at(region.one(), 0) == 8 : U32}

# The statement's middle robot: RRRRDDDD, eight instructions.
law the_middle_robot_walks_eight:
  {D.robot.dist.at(region.one(), 1) == 8 : U32}

# The statement's last robot: DDDDRRUURRDD, twelve instructions.
law the_last_robot_walks_twelve:
  {D.robot.dist.at(region.one(), 2) == 12 : U32}

# --- beyond the statement ---

# The walk respects walls: the robot two cells under its shelter with
# a wall between walks around it - four instructions, not the
# Manhattan two.
law a_wall_detour_doubles_the_manhattan_distance:
  {D.part1("#####\n#S..#\n##.##\n#@..#\n#####") == "4" : String}

# A two-instruction region times a five-instruction region spells 10
# - both digits and their order count. The statement's own sample
# product, 48384, is a palindrome: it would hide a reversed-digits
# bug from every other law here (bend guide pitfalls, runtime rule 9's spirit).
law two_regions_spell_ten:
  {D.part1("#####\n#@.S#\n#####\n\n########\n#@....S#\n########") == "10" : String}

# The whole sample's product: 28 * 36 * 48, the statement's own
# answer.
law the_sample_answers_48384:
  {D.part1(sample()) == "48384" : String}

# An empty expanse holds no region: the empty product answers one.
law an_empty_expanse_answers_one:
  {D.part1("") == "1" : String}

# --- part 2: the statement's own broadcast answers -------------------
#
# The statement's own broadcast claims - the three regions' 21, 16 and
# 34 instructions, and the product 11424 - are deliberately NOT laws
# here: a region's A* still pops hundreds to thousands of states, and
# the proof normalizer pays every reduction (~30K/s measured) - a
# single region law would run the gate minutes. They are checked by
# the day's own run instead - `bend d10/run.bend` prints part 2:
# 11424 on the statement's sample (d05 set the pattern: its part-2
# closure law moved to the run). The laws below keep the gate's fast,
# falsifiable subset: the broadcast's own semantics on tiny expanses.

# --- part 2, beyond the statement ---

# The broadcast is one instruction for every robot at once: two
# robots, each one step from its shelter, answer ONE - not the two of
# their separate walks.
law one_instruction_moves_two_robots:
  {D.part2("#######\n#@S#@S#\n#######") == "1" : String}

# Their separate walks answer two - the broadcast halves it.
law their_separate_walks_answer_two:
  {D.part1("#######\n#@S#@S#\n#######") == "2" : String}

# A robot blocked by a crystal waits - and a robot on a shelter with
# a crystal behind it stays put under the letters that move the
# other: four instructions, the far robot's own walk.
law a_waiting_robot_never_counts:
  {D.part2("##########\n#@...S#@S##\n##########") == "4" : String}

# A lone robot's broadcast is just its walk.
law a_lone_robot_broadcasts_its_walk:
  {D.part2("######\n#@..S#\n######") == "3" : String}

# An empty expanse holds no region: the empty product answers one.
law an_empty_expanse_broadcasts_one:
  {D.part2("") == "1" : String}

# --- part 2, the words ---

# The word is spelled and exact: the lockstep pair's single
# instruction is one R - both robots step right into their shelters.
law the_lockstep_word_is_one_R:
  {D.region.word.at("#######\n#@S#@S#\n#######", 0) == "R" : String}

# A lone robot's word is its own walk, spelled: three steps right.
law the_lone_robots_word_is_its_walk:
  {D.region.word.at("######\n#@..S#\n######", 0) == "RRR" : String}

