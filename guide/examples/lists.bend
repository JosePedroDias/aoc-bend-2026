import Base

# Lists on one small multiset of fruit: the argmax trio, the classic
# manipulations, and Base's list kit running beside them.
#
# The trio (d02's pick / pick.best / pick.go, minus the vantage point):
#   priciest.best  the comparator  - of two candidates, the pricier
#   priciest.go    the loop       - champion/challenger scan over the rest
#   priciest       the entry point - seeds the scan, answers the dead case
#
# The manipulations:
#   find        the first `want` in the bag, Maybe when absent
#   remove      the bag minus its first `gone` copy - duplicates survive,
#               so the list works as a multiset (d02's wps.remove)
#   names.of     map: every fruit to its name - fruit.show is to Fruit
#               what U32.show is to U32. The cheapest manipulation
#   names.comma  fold a String list into "a, b, c", hand-rolled
#   cost.total   the same idea through Base's List.foldl: the bag's
#               total price
#
# Base's own versions run beside them: the ~-template calls, their
# functions, types and quantities traveling as templates - List.find,
# List.show, List.sort, List.foldl - and the plain generic calls, no
# tildes, quantity first (dos and dons 13): List.length, List.reverse -
# the call d02's parse ends with - List.take and List.get, both
# indexed by a Nat, get answering None past the end.
#
#   bend guide/examples/lists.bend

type Fruit is Data:
  Apple{}
  Banana{}
  Cherry{}
  Durian{}

def fruit.id(f: Fruit) -> U32:
  # a unique tag per case: id equality is fruit equality (d02's wp.index)
  match f:
    case Apple{}:
      0
    case Banana{}:
      1
    case Cherry{}:
      2
    case Durian{}:
      3

def fruit.show(f: Fruit) -> String:
  match f:
    case Apple{}:
      "apple"
    case Banana{}:
      "banana"
    case Cherry{}:
      "cherry"
    case Durian{}:
      "durian"

def fruit.price(f: Fruit) -> U32:
  # cherry and durian tie on purpose: the tie rule becomes visible
  match f:
    case Apple{}:
      4
    case Banana{}:
      2
    case Cherry{}:
      6
    case Durian{}:
      6

def fruit.is_eq(a: Fruit, b: Fruit) -> Bool:
  U32.is_eq(fruit.id(a), fruit.id(b))

def fruit.is_banana(f: Fruit) -> Bool:
  # a predicate for Base's List.find: Fruit -> Bool
  match f:
    case Banana{}:
      True{}
    case _:
      False{}

def fruit.price.le(a: Fruit, b: Fruit) -> Bool:
  # a's price is at most b's: a sort order. List.sort takes its ~le the
  # way List.find takes its ~f, pinned the same way - each side read at
  # most once, and a price each fits (d01's tally.le is this same call)
  U32.is_le(fruit.price(a), fruit.price(b))

# ---- the trio: the priciest fruit ------------------------------------------
#
# Entry point, comparator, loop - the shape d02 spends on the furthest
# waypoint. Every match heads its own def (dos and dons 1-3), so an
# argmax splits in three.

def priciest.best(+a: Fruit, +b: Fruit) -> Fruit:
  # the comparator: the pricier of the two. is_lt is strict, so a tie
  # keeps `a` - the champion, the earlier element. Each candidate feeds
  # a price and a pick arm: read twice, so + on both
  Bool.pick(Fruit, U32.is_lt(fruit.price(a), fruit.price(b)), b, a)

def priciest.go(xs: List<&2, Fruit>, best: Fruit) -> Fruit:
  # the loop: `best` leads so far, `xs` is unseen. The call recurses on
  # the tail, so it is structural - no fuel. Nothing is read twice: no +
  # anywhere (compare d02's pick.go, where the vantage point cur is +
  # because every step reads it)
  match xs:
    case Nil{}:
      best
    case Con{h, t}:
      priciest.go(t, priciest.best(best, h))

def priciest(xs: List<&2, Fruit>) -> Fruit:
  # the entry point: the head seeds the scan, so there is no Maybe to
  # unwrap. The empty bag never reaches the loop, but every case must
  # answer - dead, any constructor does (d02's pick answers `cur`)
  match xs:
    case Nil{}:
      Apple{}    # dead: this program picks a literal non-empty bag
    case Con{h, t}:
      priciest.go(t, h)

# ---- find: the first copy of a fruit ---------------------------------------

def find.if(h: Fruit, rest: Unit -> Maybe<&2, Fruit>, hit: Bool) -> Maybe<&2, Fruit>:
  # branch with a match, not a pick: the native lane would run the
  # unchosen arm too (lessons 7), so the rest of the bag travels as a
  # lazy Unit -> Maybe, run only on a miss. This is Base's own
  # List.find.if, monomorphic
  match hit:
    case True{}:
      Some{h}
    case False{}:
      rest(Unit{})

def find(xs: List<&2, Fruit>, +want: Fruit) -> Maybe<&2, Fruit>:
  # the first `want` in the bag. The head feeds the closure and the
  # equality (read twice: +); `want` feeds the closure and recurses
  # (read once per step: +)
  match xs:
    case Nil{}:
      None{}
    case Con{+h, t}:
      find.if(h, u => find(t, want), fruit.is_eq(h, want))

# ---- remove: the bag minus one copy -----------------------------------------

def remove(xs: List<&2, Fruit>, +gone: Fruit) -> List<&2, Fruit>:
  # d02's wps.remove: drop exactly the first `gone` copy - duplicates
  # survive, which is what makes the list a multiset and not a set.
  # Bool.pick evaluates both arms (lessons 7), so the head, the tail
  # and the pick are each read twice: + for all three. Both arms are
  # cheap here, so the eager pick is a fair price; find.if above is the
  # discipline for when they are not
  match xs:
    case Nil{}:
      Nil{}      # dead: only called while the bag holds `gone`
    case Con{+h, +t}:
      Bool.pick(List<&2, Fruit>, fruit.is_eq(h, gone), t,
        Con{h, remove(t, gone)})

# ---- map: every fruit to its name -------------------------------------------

def names.of(xs: List<&2, Fruit>) -> List<&2, String>:
  # map, hand-rolled: every field read exactly once, so no + anywhere -
  # the cheapest manipulation in the file. Base's List.map is typed over
  # affine lists (its xs: List<A> is List<&1, A>) and refuses a reusable
  # bag - "expected : List<&1, Fruit> / observed : List<&2, Fruit>" - so
  # the reusable-bag world rolls its own; List.show's quant-parametric
  # (~a: Quant, ~A: Kind(a)) is the generic spelling that fits any bag
  match xs:
    case Nil{}:
      Nil{}
    case Con{h, t}:
      Con{fruit.show(h), names.of(t)}

def names.comma(xs: List<&2, String>, sep: String, acc: String) -> String:
  # fold names into "apple, banana, ...": sep is empty only before the
  # first, so no leading comma. xs shrinks and comes first (dos 7)
  match xs:
    case Nil{}:
      acc
    case Con{h, t}:
      names.comma(t, ", ", acc ++ sep ++ h)

# ---- fold: the bag's total ---------------------------------------------------
#
# names.comma above is the hand-rolled accumulator; cost.total below is
# the same walk through Base. The step travels as a ~ template, and ~f's
# arrow type pins plain (affine) parameters: a fold step reads its
# element and its state at most once each. cost.step fits - acc once,
# the fruit once. d02's distance_to_goal cannot be written this way:
# its step reads every goal twice, as the travel target and as the new
# standing point, and the + that needs is exactly what ~f forbids
# (verified: expected @_:WP, observed @+goal:WP).

def cost.step(acc: U32, f: Fruit) -> U32:
  # the foldl step: state first, element second (B -> A -> B)
  (acc + fruit.price(f) : U32)

def cost.total(xs: List<&2, Fruit>) -> U32:
  # List.foldl: quantity, element type, state type, step, list, seed.
  # List.foldr is the same walk from the far end, its step element-first
  # (A -> B -> B); either totals a strict number - foldl starts from
  # the seed, foldr from the empty case
  List.foldl(~&2, ~Fruit, ~U32, ~cost.step, xs, 0)

# ---- the run -----------------------------------------------------------------

def price_line(+f: Fruit) -> String:
  # +: f feeds a show and a price
  fruit.show(f) ++ " (" ++ U32.show(fruit.price(f)) ++ ")"

def found_line(got: Maybe<&2, Fruit>) -> String:
  # dos 2: the Maybe gets its own matcher - matches head defs
  match got:
    case Some{f}:
      "found: " ++ fruit.show(f)
    case None{}:
      "not in the bag"

def report(count: Nat, names: String, reversed: String, best: String,
  found: String, base_found: String, rest: String, total: U32,
  first_two: String, at_three: String, missing: String, sorted: String,
  shown: String) -> IO(Unit):
  IO.print("the bag (" ++ Nat.show(count) ++ "): " ++ names
    ++ "\nreversed: " ++ reversed
    ++ "\npriciest: " ++ best
    ++ "\nfind banana: " ++ found
    ++ "\nList.find banana: " ++ base_found
    ++ "\nremove one apple: " ++ rest
    ++ "\ntotal price: " ++ U32.show(total)
    ++ "\nfirst two: " ++ first_two
    ++ "\nList.get 3: " ++ at_three
    ++ "\nList.get 9: " ++ missing
    ++ "\nsorted by price: " ++ sorted
    ++ "\nList.show: " ++ shown)

def main() -> IO(Unit):
  do IO<Unit>:
    # the bag: one duplicate (multiset), one tie on price (cherry and
    # durian) - read thirteen times below, so +
    +bag : List<&2, Fruit> = [Apple{}, Banana{}, Cherry{}, Durian{}, Apple{}]
    count : Nat = List.length(&2, Fruit, bag)
    names : String = names.comma(names.of(bag), "", "")
    rev_names : String = names.comma(names.of(List.reverse(&2, Fruit, bag)), "", "")
    best : String = price_line(priciest(bag))
    found : String = found_line(find(bag, Banana{}))
    base_found : String = found_line(List.find(~Fruit, ~fruit.is_banana, bag))
    rest : String = names.comma(names.of(remove(bag, Apple{})), "", "")
    total : U32 = cost.total(bag)
    first_two : String = names.comma(names.of(List.take(&2, Fruit, bag, 2n)), "", "")
    at_three : String = found_line(List.get(&2, Fruit, bag, 3n))
    missing : String = found_line(List.get(&2, Fruit, bag, 9n))
    sorted : String = names.comma(names.of(List.sort(~Fruit, ~fruit.price.le, bag)), "", "")
    shown : String = List.show(~&2, ~Fruit, ~fruit.show, bag)
    report(count, names, rev_names, best, found, base_found, rest, total,
      first_two, at_three, missing, sorted, shown)
