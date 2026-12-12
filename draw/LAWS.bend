import Base
import ./draw.bend as D
import ./anim.bend as anim

# ===================================================================
# The laws of the drawing library: the falsifiable claims its
# primitives must answer to.
# ===================================================================
# `bend draw/PROOF.bend` is this folder's gate: it checks these claims
# beside the defs that prove them, one def of the same name per law.
# The prose rules that cannot be checked - pick strictness per lane,
# `+` reuse, scrutinee order - live in the bend repo's pitfalls note (`bend guide pitfalls`); this file
# holds only what a proof can decide.
#
# A 256x256 screen is depth 8, mid 128, area 65536. White and black
# are its extreme colors.

def white() -> U32:
  D.Draw.rgb(255, 255, 255)

def black() -> U32:
  D.Draw.rgb(0, 0, 0)

# Draw.pixel paints exactly the pixel it is asked for, and Draw.get
# reads it back: (20, 21) answers white. The mirror bug this law pins
# once painted 234 for 20 - a pick with its branches listed in the
# wrong order (bend guide pitfalls, runtime rule 1).
law pixel_lands_where_asked:
  {D.Draw.get(8n, 128,
     D.Draw.pixel(8n, 128, Pix{black()}, 20, 21, white()),
     20, 21) == white() : U32}

# And it paints nothing else: the pixel next door stays black.
law pixel_spares_its_neighbor:
  {D.Draw.get(8n, 128,
     D.Draw.pixel(8n, 128, Pix{black()}, 20, 21, white()),
     19, 21) == black() : U32}

# get answers for a solid screen without descending.
law get_reads_a_solid_screen:
  {D.Draw.get(8n, 128, Pix{white()}, 200, 200) == white() : U32}

# A fill that covers the whole screen is one node: the covered node
# becomes a single Pix.
law fill_paints_the_whole_screen_one_node:
  {D.Draw.fill(8n, 128, Pix{black()}, 0, 0, 256, 256, white())
   == Pix{white()} : Image}

law count_sums_a_solid_screen:
  {D.Draw.count(8n, 65536, Pix{white()}, white()) == 65536 : U32}

# Fill [10, 20) x [10, 20) paints exactly 100 pixels - every pixel in
# the box, not one outside it - the half-open interval as one number.
law fill_covers_exactly_its_half_open_box:
  {D.Draw.count(8n, 65536,
     D.Draw.fill(8n, 128, Pix{black()}, 10, 10, 20, 20, white()),
     white()) == 100 : U32}

law fill_paints_the_box_corner:
  {D.Draw.get(8n, 128,
     D.Draw.fill(8n, 128, Pix{black()}, 10, 10, 20, 20, white()),
     10, 10) == white() : U32}

# The far edge stays black: x = 20 is outside [10, 20).
law fill_excludes_the_far_edge:
  {D.Draw.get(8n, 128,
     D.Draw.fill(8n, 128, Pix{black()}, 10, 10, 20, 20, white()),
     20, 10) == black() : U32}

# The 1px stroke of the square [10, 19]^2 is its perimeter:
# 10 top + 10 bottom + 8 left + 8 right, each corner once.
law stroke_outlines_its_square:
  {D.Draw.count(8n, 65536,
     D.Draw.stroke([D.P{10, 10}, D.P{19, 10}, D.P{19, 19}, D.P{10, 19}],
       1, 8n, 128, Pix{black()}, white()),
     white()) == 36 : U32}

# Stroke width is honest on the axes: a 4-pixel segment at width 3
# paints its full band - (4 + 3 - 1) * 3 pixels.
law stroke_width_is_honest_on_axes:
  {D.Draw.count(8n, 65536,
     D.Draw.stroke([D.P{10, 10}, D.P{13, 10}], 3, 8n, 128, Pix{black()}, white()),
     white()) == 18 : U32}

# At width 1 a stroked segment is the plain 1px line: every pixel of
# the span, once each.
law segment_walks_straight_across:
  {D.Draw.count(8n, 65536,
     D.Draw.seg(10, 10, 13, 10, 1, 8n, 128, Pix{black()}, white()),
     white()) == 4 : U32}

# The scanline fill of a square agrees with the quadtree fill of its
# box: the same 100 pixels either way.
law poly_agrees_with_the_quadtree_fill:
  {D.Draw.count(8n, 65536,
     D.Draw.poly([D.P{10, 10}, D.P{19, 10}, D.P{19, 19}, D.P{10, 19}],
       8n, 128, Pix{black()}, white()),
     white())
   == D.Draw.count(8n, 65536,
     D.Draw.fill(8n, 128, Pix{black()}, 10, 10, 20, 20, white()),
     white()) : U32}

# Every point of the circle walk stays on the circle: its squared
# distance lands between r*r - 2r and r*r.
def on_circle(points: List<&2, D.Point>, +cx: U32, +cy: U32, +r: U32) -> Bool:
  match points:
    case Nil{}:
      True{}
    case Con{p, t}:
      match p:
        case D.P{+x, +y}:
          +dx = Bool.pick(U32, U32.is_ge(x, cx), (x - cx : U32), (cx - x : U32))
          +dy = Bool.pick(U32, U32.is_ge(y, cy), (y - cy : U32), (cy - y : U32))
          +s = ((dx * dx : U32) + (dy * dy : U32) : U32)
          +r2 = (r * r : U32)
          rest : Bool = on_circle(t, cx, cy, r)
          Bool.pick(Bool,
            (U32.is_ge(r2, s) && U32.is_ge((s + (r + r : U32) : U32), r2)),
            rest, False{})

law circle_points_lie_on_the_circle:
  {on_circle(D.Draw.circle.points(128, 128, 5), 128, 128, 5)
   == True{} : Bool}

# The walk emits 4r points: r + 1 around the first octant, then r, r
# and r - 1 more.
def points_len(points: List<&2, D.Point>, +acc: U32) -> U32:
  match points:
    case Nil{}:
      acc
    case Con{p, t}:
      points_len(t, (acc + 1 : U32))

law circle_points_walk_four_sides:
  {points_len(D.Draw.circle.points(128, 128, 2), 0) == 8 : U32}

# Text paints only inside its advance boxes - blacking out everything
# outside the string's box leaves the white count unchanged - and it
# paints at all: a font that drew nothing would agree trivially.
def text_scene() -> Image:
  D.Draw.text("AOC", 1, 8n, 128, Pix{black()}, 10, 10, 1, white())

def text_boxed(img: Image) -> Image:
  D.Draw.fill(8n, 128,
  D.Draw.fill(8n, 128,
  D.Draw.fill(8n, 128,
  D.Draw.fill(8n, 128, img,
    0, 0, 10, 256, black()),
    28, 0, 256, 256, black()),
    10, 0, 28, 10, black()),
    10, 17, 28, 256, black())

def text_agrees() -> Bool:
  +img : Image = text_scene()
  (U32.is_eq(D.Draw.count(8n, 65536, img, white()),
     D.Draw.count(8n, 65536, text_boxed(img), white()))
   && U32.is_gt(D.Draw.count(8n, 65536, img, white()), 0))

law text_stays_in_its_box:
  {text_agrees() == True{} : Bool}

# ===================================================================
# Screen sizes: the pow2 words for the header's own convention - a
# screen is 2^depth pixels wide, its mid half of that.

law pow2_of_zero_is_one:
  {D.Draw.pow2(0n) == 1 : U32}

# The header's own example: depth 8 is a 256-wide screen, mid 128.
law pow2_spells_the_screen_convention:
  {D.Draw.pow2(8n) == 256 : U32}

law pow2_squares_by_doubling:
  {(D.Draw.pow2(4n) * D.Draw.pow2(4n) : U32) == D.Draw.pow2(8n) : U32}

# ===================================================================
# Anim: the P3 frame kit's pure walks - the string ops a frame is
# built from, and the path walk that names its folder.

# Pre prepends in order: the only string op a frame builder needs.
law pre_prepends_in_order:
  {anim.pre("ab", "cd") == "abcd" : String}

# Runs repeats a color once per fuel: two pixels of one color.
law runs_repeats_the_color:
  {anim.runs(2n, "1 2 3 ", "") == "1 2 3 1 2 3 " : String}

# Rev turns a string around.
law rev_turns_the_string_around:
  {anim.rev("abc") == "cba" : String}

# The frame number spells as exactly four digits.
law d4_spells_four_digits:
  {anim.d4(7) == "0007" : String}

# Folder.of answers the input's directory plus its extension-less
# basename - the frames sit beside their input.
law folder_of_answers_dir_and_bare_name:
  {anim.folder.of("/a/b.txt") == "/a/b" : String}

law folder_of_a_relative_path:
  {anim.folder.of("b.txt") == "b" : String}

law folder_of_a_bare_name_without_extension:
  {anim.folder.of("/a/b") == "/a/b" : String}
