import Base
import ./LAWS.bend as L
import ./draw.bend as D
import ./all_demos.bend as AD

# ===================================================================
# The proofs of the laws in LAWS.bend, and this folder's own gate.
# ===================================================================
# Each law is a closed computation: both sides normalize to the same
# term, so reflexivity ({==}) proves it. `bend draw/PROOF.bend` checks
# the laws and everything this folder imports - run it when draw/
# changes.

def L.pixel_lands_where_asked():
  {==}

def L.pixel_spares_its_neighbor():
  {==}

def L.get_reads_a_solid_screen():
  {==}

def L.fill_paints_the_whole_screen_one_node():
  {==}

def L.count_sums_a_solid_screen():
  {==}

def L.fill_covers_exactly_its_half_open_box():
  {==}

def L.fill_paints_the_box_corner():
  {==}

def L.fill_excludes_the_far_edge():
  {==}

def L.stroke_outlines_its_square():
  {==}

def L.stroke_width_is_honest_on_axes():
  {==}

def L.segment_walks_straight_across():
  {==}

def L.poly_agrees_with_the_quadtree_fill():
  {==}

def L.circle_points_lie_on_the_circle():
  {==}

def L.circle_points_walk_four_sides():
  {==}

def L.text_stays_in_its_box():
  {==}

def L.pow2_of_zero_is_one():
  {==}

def L.pow2_spells_the_screen_convention():
  {==}

def L.pow2_squares_by_doubling():
  {==}

def L.pre_prepends_in_order():
  {==}

def L.runs_repeats_the_color():
  {==}

def L.rev_turns_the_string_around():
  {==}

def L.d4_spells_four_digits():
  {==}

def L.folder_of_answers_dir_and_bare_name():
  {==}

def L.folder_of_a_relative_path():
  {==}

def L.folder_of_a_bare_name_without_extension():
  {==}
