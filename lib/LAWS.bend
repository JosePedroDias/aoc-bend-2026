import Base
import ./big.bend as big
import ./text.bend as lines
import ./grid.bend as grid
import ./bfs.bend as search

# ===================================================================
# The laws of Big: the falsifiable claims its arithmetic must
# answer to. `bend lib/PROOF.bend` is this folder's gate.
# ===================================================================
# Every claim is a closed computation over literal limbs, so both
# sides normalize and reflexivity proves each one. The carry and
# schoolbook claims port from d08, the signed and wrap claims from
# d11, the infinity and spelling claims from d12; the scaled
# product, the signed min/max and the parse round trips are new with
# the unified surface.

# The carry crosses the word boundary; the borrow crosses back.
law the_carry_crosses_the_word_boundary:
  {big.add(big.Big{0, 4294967295}, big.of(1)) == big.Big{1, 0} : big.Big}

law the_borrow_crosses_back:
  {big.sub(big.Big{1, 0}, big.of(1)) == big.Big{0, 4294967295} : big.Big}

law a_mid_size_sum:
  {big.add(big.Big{2, 7}, big.Big{1, 5}) == big.Big{3, 12} : big.Big}

# The high words decide first; the low words break the tie; le holds
# on equals.
law the_high_words_decide_first:
  {big.is.lt(big.Big{1, 0}, big.Big{0, 4294967295}) == False{} : Bool}

law the_low_words_break_the_tie:
  {big.is.lt(big.Big{1, 4}, big.Big{1, 5}) == True{} : Bool}

law the_le_holds_on_equals:
  {big.is.le(big.Big{7, 9}, big.Big{7, 9}) == True{} : Bool}

# The schoolbook: 65535*65535 stays inside a U32, 65537*65537
# crosses the word boundary, the extremes' product is 2^64 - 2^33 + 1.
law the_product_of_the_sixteen_bit_extremes:
  {big.mul(65535, 65535) == big.Big{0, 4294836225} : big.Big}

law the_product_crosses_the_word_boundary:
  {big.mul(65537, 65537) == big.Big{1, 131073} : big.Big}

law the_product_of_the_full_words:
  {big.mul(4294967295, 4294967295) == big.Big{4294967294, 1} : big.Big}

law a_mid_size_product:
  {big.mul(123456, 654321) == big.Big{18, 3470442048} : big.Big}

# Scaling one word of a Big is the same product, carry included.
law the_scaled_product_is_the_full_one:
  {big.mul.u32(big.of(123456), 654321) == big.mul(123456, 654321) : big.Big}

law the_scaled_carry_crosses:
  {big.mul.u32(big.Big{1, 0}, 2) == big.Big{2, 0} : big.Big}

# (2^32 + 2)/2 = 2^31 + 1: the halving brings the high word's last
# bit down.
law the_halving_is_exact:
  {big.halve(big.Big{1, 2}) == big.Big{0, 2147483649} : big.Big}

# Two's complement: negation round-trips, and the wrap spells it -
# -5 is 2^64 - 5.
law negation_round_trips:
  {big.neg(big.neg(big.Big{12, 345})) == big.Big{12, 345} : big.Big}

law the_wrap_spells_negation:
  {big.add(big.of(0), big.neg(big.of(5))) == big.Big{4294967295, 4294967291} : big.Big}

# Signed comparison: a negative count sits below zero, and the folded
# sign bit decides when the raw words mislead.
law a_negative_count_is_below_zero:
  {big.is.slt(big.neg(big.of(1)), big.Big{0, 0}) == True{} : Bool}

law the_folded_sign_bit_decides:
  {big.is.slt(big.Big{4294967295, 0}, big.Big{0, 4294967295}) == True{} : Bool}

# The signed clamps pick their side.
law signed_min_picks_the_negative:
  {big.min(big.of(3), big.neg(big.of(1))) == big.neg(big.of(1)) : big.Big}

law signed_max_picks_the_positive:
  {big.max(big.of(3), big.neg(big.of(1))) == big.of(3) : big.Big}

# Inc and dec wrap exactly as two's complement does.
law inc_wraps_the_word:
  {big.inc(big.of(4294967295)) == big.Big{1, 0} : big.Big}

law dec_wraps_to_negation:
  {big.dec(big.of(0)) == big.neg(big.of(1)) : big.Big}

# The long division: 1234 splits as 123 with remainder 4.
law the_division_by_ten:
  {big.ten(big.of(1234)) == (big.of(123), 4) : big.Big & U32}

# The spelling: zero, the full width, a product past a U32, and a
# negative one. show.plain reads the words unsigned; show is sign
# aware - and the infinity sentinel is the all-ones word, which the
# signed reading spells "-1": either way it is a distance no real
# path answers.
law show_spells_zero:
  {big.show(big.of(0)) == "0" : String}

law show_spells_the_full_width:
  {big.show.plain(big.inf()) == "18446744073709551615" : String}

law show_spells_a_huge_product:
  {big.show(big.mul(1000000, 100000000)) == "100000000000000" : String}

law show_spells_a_crossing:
  {big.show(big.Big{1, 0}) == "4294967296" : String}

law show_spells_a_negative:
  {big.show(big.neg(big.of(5))) == "-5" : String}

law the_signed_reading_spells_infinity_as_minus_one:
  {big.show(big.inf()) == "-1" : String}

# The parse round trips: read is show's inverse, and the digit fold
# carries into the high word, past U32's reach, and around the wrap
# when the sign leads.
law read_round_trips:
  {big.read("1234") == big.of(1234) : big.Big}

law read_parses_the_sign:
  {big.read("-5") == big.neg(big.of(5)) : big.Big}

law the_digit_fold_carries_into_the_high_digit:
  {big.read("4294967296") == big.Big{1, 0} : big.Big}

law the_digit_fold_reaches_past_u32:
  {big.read("987654321098765") == big.Big{229956, 821579789} : big.Big}

law a_negative_word_parses_as_the_wrap:
  {big.read("-359") == big.Big{4294967295, 4294966937} : big.Big}

# Infinity: its own value, unreachable by a real count.
law infinity_is_its_own:
  {big.is.inf(big.inf()) == True{} : Bool}

law a_finite_count_is_not_infinite:
  {big.is.inf(big.of(26)) == False{} : Bool}

# Equality is wordwise, after the arithmetic lands.
law equality_is_wordwise:
  {big.is.eq(big.add(big.of(2), big.of(3)), big.of(5)) == True{} : Bool}

# ===================================================================
# Text: the tail-recursive lines walk. Base's String.split and
# String.lines hold a machine-stack frame per char of the text
# (bend guide pitfalls, runtime rule 6); these laws pin the walk's
# shape, not its stack depth - five days ran it where the split
# overflowed (d06, d07, d08, d11, d12).

# The empty text has no lines; a text without a trailing newline
# still has its last line; a trailing newline adds no line.
law the_empty_text_has_no_lines:
  {lines.of("") == [] : List<&2, String>}

law one_line_without_a_newline:
  {lines.of("ab") == ["ab"] : List<&2, String>}

law the_trailing_newline_adds_no_line:
  {lines.of("ab\n") == ["ab"] : List<&2, String>}

# The order: of answers in the text's own order, bag back to front.
law of_answers_in_the_text_s_own_order:
  {lines.of("ab\ncd\nef") == ["ab", "cd", "ef"] : List<&2, String>}

law bag_answers_back_to_front:
  {lines.bag("ab\ncd\nef") == ["ef", "cd", "ab"] : List<&2, String>}

# Empty lines never join, so no trim is needed on clean input.
law empty_lines_never_join:
  {lines.of("ab\n\ncd") == ["ab", "cd"] : List<&2, String>}

# The walk joins with Base's own join: a round trip over a text with
# no empty lines.
law lines_of_join_round_trips:
  {lines.of(String.join(["ab", "cd", "ef"], "\n")) == ["ab", "cd", "ef"]
    : List<&2, String>}

# ===================================================================
# Grid: a text grid's numbers, and an Array depth for its size.

# Width reads the first line's length; a bare text is its own width.
law width_reads_the_first_line:
  {grid.width("ab\ncd\nef") == 2 : U32}

law width_of_a_bare_text_is_its_length:
  {grid.width("ab") == 2 : U32}

law width_of_the_empty_text_is_zero:
  {grid.width("") == 0 : U32}

# Cells counts the non-newline chars; a trailing newline adds no
# cell, and the empty text holds none.
law cells_count_the_non_newlines:
  {grid.cells("ab\ncd") == 4 : U32}

law a_trailing_newline_counts_no_cell:
  {grid.cells("ab\n") == 2 : U32}

law cells_of_the_empty_text_is_zero:
  {grid.cells("") == 0 : U32}

# The depth of the smallest power-of-two array that holds every
# cell: zero and one need none, two needs one doubling, and the
# doublings count up to lg of the next power of two - 2^16 holds 16
# exactly - with 32 bounding every U32 count.
law depth_of_zero_needs_no_doubling:
  {grid.depth(0) == 0n : Nat}

law depth_of_one_needs_no_doubling:
  {grid.depth(1) == 0n : Nat}

law depth_doubles_once_for_two:
  {grid.depth(2) == 1n : Nat}

law depth_counts_the_doublings:
  {grid.depth(5) == 3n : Nat}

law depth_is_lg_of_the_next_power_of_two:
  {grid.depth(16) == 4n : Nat}

law thirty_two_doublings_bound_every_u32:
  {grid.depth(4294967295) == 32n : Nat}

# ===================================================================
# BFS: the closure skeleton, proven on a toy chain. The state is the
# toy's own (seen, (dists, frontier)); the payload is a dummy U32 the
# toy ignores (d10's is its region width, d05's its button list);
# the levels start one deeper than the seeds' own zero.

def toy.adj(u: U32) -> List<&2, U32>:
  # the chain 0 -> 1 -> 2: each light's neighbors
  match u:
    case 0:
      [1]
    case 1:
      [2]
    case _:
      Nil{}

def toy.state.dists(st: Set() & Map<&2, U32> & List<&2, U32>) -> Map<&2, U32>:
  match st:
    case (_, (dists, _)):
      dists

def toy.read.got(got: Map<&2, U32> & U32) -> U32:
  # the map's answer: the value alone
  match got:
    case (_, v):
      v

def toy.read(m: Map<&2, U32>, key: String) -> U32:
  # one distance read: the map hands itself back beside the value
  toy.read.got(Map.get(U32, 999, m, key))

def toy.offer.added(seen: Set(), +v: U32, +depth: U32, rest: Map<&2, U32> & List<&2, U32>) -> Set() & Map<&2, U32> & List<&2, U32>:
  # the fresh light: kept at its depth, on the next frontier
  match rest:
    case (dists, front):
      (Set.add(seen, U32.show(v)), (Map.set(&2, U32, dists, U32.show(v), depth), Con{v, front}))

def toy.offer.verdict(seen: Set(), fresh: Bool, +v: U32, +depth: U32, rest: Map<&2, U32> & List<&2, U32>) -> Set() & Map<&2, U32> & List<&2, U32>:
  # a fresh light joins; a seen one changes nothing
  match fresh:
    case True{}:
      toy.offer.added(seen, v, depth, rest)
    case False{}:
      (seen, rest)

def toy.offer.st(rest: Map<&2, U32> & List<&2, U32>, +v: U32, +depth: U32, got: Set() & Bool) -> Set() & Map<&2, U32> & List<&2, U32>:
  # the seen set beside its verdict - the offer wants fresh
  match got:
    case (seen, present):
      toy.offer.verdict(seen, Bool.not(present), v, depth, rest)

def toy.offer(st: Set() & Map<&2, U32> & List<&2, U32>, +v: U32, +depth: U32) -> Set() & Map<&2, U32> & List<&2, U32>:
  # one neighbor offered
  match st:
    case (seen, rest):
      toy.offer.st(rest, v, depth, Set.has(seen, U32.show(v)))

def toy.nbrs(ns: List<&2, U32>, +depth: U32, st: Set() & Map<&2, U32> & List<&2, U32>) -> Set() & Map<&2, U32> & List<&2, U32>:
  # one frontier light's neighbors, each offered at the depth
  match ns:
    case Nil{}:
      st
    case Con{+v, t}:
      toy.nbrs(t, depth, toy.offer(st, v, depth))

def toy.level.walk.end(seen: Set(), dists: Map<&2, U32>, next: List<&2, U32>) -> Bool & (Set() & Map<&2, U32> & List<&2, U32>):
  # the walk's end: the accumulator beside its own emptiness verdict -
  # the verdict IS the pattern, so each piece is spent once
  match next:
    case Nil{}:
      (True{}, (seen, (dists, Nil{})))
    case Con{h, t}:
      (False{}, (seen, (dists, Con{h, t})))

def toy.level.walk(front: List<&2, U32>, +depth: U32, st: Set() & Map<&2, U32> & List<&2, U32>) -> Bool & (Set() & Map<&2, U32> & List<&2, U32>):
  # the frontier walked, one light's neighbors offered per step; the
  # walk's end answers the next state beside its own verdict
  match front st:
    case Nil{}, (seen, (dists, next)):
      toy.level.walk.end(seen, dists, next)
    case Con{+u, t}, _:
      toy.level.walk(t, depth, toy.nbrs(toy.adj(u), depth, st))

def toy.level(depth: U32, st: Set() & Map<&2, U32> & List<&2, U32>) -> Bool & (Set() & Map<&2, U32> & List<&2, U32>):
  # one level: the state's frontier cleared, then walked at the depth
  match st:
    case (seen, (dists, front)):
      toy.level.walk(front, depth, (seen, (dists, Nil{})))

def toy.seeds(cs: List<&2, U32>, st: Set() & Map<&2, U32> & List<&2, U32>) -> Set() & Map<&2, U32> & List<&2, U32>:
  # the seed lights: each seen, kept at zero, on the frontier
  match cs:
    case Nil{}:
      st
    case Con{+c, t}:
      toy.seeds(t, toy.offer(st, c, 0))

def toy.seed(st: Set() & Map<&2, U32> & List<&2, U32>) -> Bool & (Set() & Map<&2, U32> & List<&2, U32>):
  # the seed state beside its own frontier's verdict
  match st:
    case (seen, (dists, front)):
      match front:
        case Nil{}:
          (True{}, (seen, (dists, Nil{})))
        case Con{h, t}:
          (False{}, (seen, (dists, Con{h, t})))

def toy.chain() -> Map<&2, U32>:
  # the chain walked from its head: 0 at zero, 1 one deeper, 2 deeper
  search.round(~(Set() & Map<&2, U32> & List<&2, U32>), ~Map<&2, U32>,
    ~toy.level, ~toy.state.dists, 8n, 1,
    toy.seed(toy.seeds([0], (Set.new(), (Map.new(&2, U32), Nil{})))))

law the_seed_answers_zero:
  {toy.read(toy.chain(), "0") == 0 : U32}

law the_first_step_answers_one_deeper:
  {toy.read(toy.chain(), "1") == 1 : U32}

law the_second_answers_two_deeper:
  {toy.read(toy.chain(), "2") == 2 : U32}

# The chain's end admits nothing: the light one past it stays unseen,
# the sentinel 999 the read answers instead.
law the_unwalked_answers_the_sentinel:
  {toy.read(toy.chain(), "3") == 999 : U32}

# Two seeds: the nearer one wins - the chain's head answers zero, the
# middle light one deeper from either side.
def toy.seeded.both() -> Map<&2, U32>:
  # both ends seeded: the chain walked from two heads
  search.round(~(Set() & Map<&2, U32> & List<&2, U32>), ~Map<&2, U32>,
    ~toy.level, ~toy.state.dists, 8n, 1,
    toy.seed(toy.seeds([0, 2], (Set.new(), (Map.new(&2, U32), Nil{})))))

law two_seeds_the_head_answers_zero:
  {toy.read(toy.seeded.both(), "0") == 0 : U32}

law two_seeds_the_tail_answers_zero:
  {toy.read(toy.seeded.both(), "2") == 0 : U32}

# An empty frontier is the fixpoint: the seedless state answers its own
# empty dists, at no depth at all.
law the_empty_frontier_is_the_fixpoint:
  {search.round(~(Set() & Map<&2, U32> & List<&2, U32>), ~Map<&2, U32>,
     ~toy.level, ~toy.state.dists,
     4n, 1, (True{}, (Set.new(), (Map.new(&2, U32), Nil{}))))
    == Map.new(&2, U32) : Map<&2, U32>}
