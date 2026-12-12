import Base
import ./run.bend as D

# ===================================================================
# The laws of d01: the falsifiable claims the pipeline must answer to.
# ===================================================================
# `bend d01/PROOF.bend` is this folder's gate: it checks these claims
# beside the defs that prove them, one def of the same name per law.
# The prose rules live in the bend repo's pitfalls note (`bend guide pitfalls`); this file holds only what
# a proof can decide.

# The trailing newline's empty line is not an id: the pipeline answers
# with exactly the real ones. The lesson that bit twice - the phantom
# id 0 - is now a law, not a comment.
law the_trailing_newline_is_not_an_id:
  {D.to_list_of_integers("12\n34\n") == Con{12, Con{34, Nil{}}} : List<&2, U32>}

# Every id counts.
def counter.got(av: Array<U32> & U32) -> U32:
  match av:
    case (a2, v):
      v

def counter.of(ids: List<&2, U32>, id: U32) -> U32:
  counter.got(Array.get(U32, D.histogram.of(ids, D.histogram()), id))

law the_histogram_counts_every_id:
  {counter.of([7, 7, 3, 7], 7) == 3 : U32}

# One tally per appearing id, ids ascending: 5 twice, 9 once.
def tallies_of(ids: List<&2, U32>) -> List<&2, D.Tally>:
  D.tallies.of(1024n, Array.get(U32, D.histogram.of(ids, D.histogram()), 0), 0, Nil{})

law tallies_keep_only_what_appears:
  {tallies_of([5, 5, 9]) == Con{D.Tally{5, 2}, Con{D.Tally{9, 1}, Nil{}}} : List<&2, D.Tally>}

# Sorted by count ascending - 9 appears once, 3 twice, 7 three times,
# so the id order and the count order disagree and the sort is what
# puts 9 first.
law the_sort_puts_least_common_first:
  {D.by_count(tallies_of([3, 3, 7, 7, 7, 9]))
   == Con{D.Tally{9, 1}, Con{D.Tally{3, 2}, Con{D.Tally{7, 3}, Nil{}}}} : List<&2, D.Tally>}

# The sample the puzzle publishes, end to end: most common 57, 43, 76;
# least common 55, 45, 78.
def sample() -> String:
  "57\n57\n55\n57\n76\n78\n57\n45\n43\n78\n43\n76\n43\n78\n57\n45\n57\n76\n43\n43\n76\n"

def sorted_tallies(text: String) -> List<&2, D.Tally>:
  D.by_count(tallies_of(D.to_list_of_integers(text)))

def product.of_three(ts: List<&2, D.Tally>) -> U32:
  match ts:
    case Con{D.Tally{a, _}, Con{D.Tally{b, _}, Con{D.Tally{c, _}, _}}}:
      ((a * b : U32) * c : U32)
    case _:
      # fewer than three tallies: the puzzle never asks, the law never hits it
      0

def part1(text: String) -> U32:
  product.of_three(D.last_three(sorted_tallies(text)))

def part2(text: String) -> U32:
  product.of_three(D.first_three(sorted_tallies(text)))

law the_sample_answers:
  {(part1(sample()), part2(sample()))
   == ((186276 : U32), (193050 : U32)) : U32 & U32}
