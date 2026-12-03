import Base
import ./run.bend as D

# ===================================================================
# The laws of d03: the falsifiable claims the pipeline must answer to.
# ===================================================================
# `bend d03/PROOF.bend` is this folder's gate: it checks these claims
# beside the defs that prove them, one def of the same name per law.
#
# The sample maps are the laws: sample1a..sample1d each hold exactly one
# square, sample2a..sample2d each hold exactly two, sample5 holds five
# (four of delta 2 sharing the middle cell, one of delta 4), and the
# saturated sample30 holds thirty - 16 of delta 1, 9 of delta 2, 4 of
# delta 3 and 1 of delta 4: every position of every size.

# Part 2: rotations count too. The statement's own maps first - four
# lone squares of which only the first is grid-aligned, two sixes, five
# hiding in part 1's noise map, and a saturated 7x7 - then two of part
# 1's own maps, re-read with rotations allowed: the lattice gains a
# diamond, the full block gains twenty rotated orientations.

# The four corners of one square, nothing else in between.
law the_edges_hold_one_square:
  {D.part1("#...#\n.....\n.....\n.....\n#...#\n") == 1 : U32}

# The square need not start at column 0 or row 0: delta 3 from (1, 0).
law the_offset_square_still_counts:
  {D.part1(".#..#\n.....\n.....\n.#..#\n.....\n") == 1 : U32}

# A solid 2x2 block is one square of delta 1, not more.
law a_full_block_is_one_square:
  {D.part1(".....\n.....\n.##..\n.##..\n.....\n") == 1 : U32}

# Many hashes, still one square: only the aligned corners count.
law the_noise_hides_one_square:
  {D.part1("#.###\n.##.#\n##.##\n.#.#.\n.##.#\n") == 1 : U32}

# Two sizes in one map: delta 1 inside, delta 3 around it.
law two_sizes_at_once:
  {D.part1("#..#\n.##.\n.##.\n#..#\n") == 2 : U32}

# Squares may share corners: delta 2 and delta 4 both sit on (0, 0).
law overlapping_sizes_count_both:
  {D.part1("#...#\n.....\n..#.#\n.....\n#.#.#\n") == 2 : U32}

# Two squares far apart in a 7-wide map, at different offsets.
law far_apart_squares_both_count:
  {D.part1("#...#..\n.......\n..#...#\n.......\n#...#..\n.......\n..#...#\n") == 2 : U32}

# Two solid blocks in one map, each one square of delta 1.
law adjacent_blocks_are_two:
  {D.part1(".##..\n.##.#\n.....\n#.##.\n..##.\n") == 2 : U32}

# The lattice: each inner hash is the corner of four delta-2 squares,
# and the border holds one delta-4 square - five in all.
law corners_shared_by_four_squares:
  {D.part1("#.#.#\n.....\n#.#.#\n.....\n#.#.#\n") == 5 : U32}

# A full 5x5 map: every square of every size, 16 + 9 + 4 + 1.
law every_position_of_a_full_map_counts:
  {D.part1("#####\n#####\n#####\n#####\n#####\n") == 30 : U32}

# --- part 2 -----------------------------------------------------------------

law p2_the_edges_still_hold_one_square:
  {D.part2("#...#\n.....\n.....\n.....\n#...#\n") == 1 : U32}

law p2_a_lone_rotated_square_counts:
  {D.part2(".#...\n....#\n.....\n#....\n...#.\n") == 1 : U32}

law p2_a_lone_diamond_counts:
  {D.part2("..#..\n.....\n#...#\n.....\n..#..\n") == 1 : U32}

law p2_a_wide_rotation_fits_the_board:
  {D.part2("....#..\n.......\n#......\n.......\n......#\n.......\n..#....\n") == 1 : U32}

law p2_aligned_and_rotated_share_corners:
  {D.part2("#..#..#\n.......\n.......\n#..#..#\n.......\n.......\n#..#..#\n") == 6 : U32}

law p2_a_lattice_of_rotations:
  {D.part2("..#....\n....#..\n.#....#\n...#...\n#....#.\n..#....\n....#..\n") == 6 : U32}

law p2_the_noise_hides_five_squares:
  {D.part2("#.###\n.##.#\n##.##\n.#.#.\n.##.#\n") == 5 : U32}

law p2_every_orientation_of_a_full_map_counts:
  {D.part2("#######\n#######\n#######\n#######\n#######\n#######\n#######\n") == 196 : U32}

law p2_the_corner_lattice_gains_a_diamond:
  {D.part2("#.#.#\n.....\n#.#.#\n.....\n#.#.#\n") == 6 : U32}

law p2_the_full_block_gains_twenty_rotations:
  {D.part2("#####\n#####\n#####\n#####\n#####\n") == 50 : U32}
