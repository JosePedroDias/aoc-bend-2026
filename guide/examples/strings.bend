import Base

# Strings are cons lists of Chars: SNil{} is their Nil and SCon{h, t}
# their Con, so iterating a string is the same structural walk as
# iterating a list - match the two cases, recur on the tail.
#
#   char.is_vowel  a Char predicate, the match-is-the-branch shape with
#                  Char literals in the cases (d02's wps.add)
#   vowels.count   the accumulator walk: SNil ends it, SCon{h, t} reads
#                  the char and adds Bool.to_u32 of the predicate
#   chars.of       collect the chars into a List<&2, Char>, back to
#                  front, turned around at the end - the parse walk
#                  (d02's String.wps with Chars instead of WPs); Base's
#                  String.to_list is the same walk consing on the way
#                  back, so it skips the reverse
#
# And the bridge: String.to_list hands the whole List kit a string - a
# filter is one call Base's String half lacks - and String.from_list
# walks the chars back in; String.eq proves both round trips. Base's
# own SNil/SCon walkers for reference: String.length (a Nat per char)
# and String.reverse (the acc walk, SCon{h, acc} building on the way).
#
#   bend guide/examples/strings.bend

def char.is_vowel(c: Char) -> Bool:
  # Char literals sit in match cases like numbers (d02's wps.add)
  match c:
    case 'a':
      True{}
    case 'e':
      True{}
    case 'i':
      True{}
    case 'o':
      True{}
    case 'u':
      True{}
    case _:
      False{}

def vowels.count(s: String, acc: U32) -> U32:
  # the accumulator walk: every char one step, the acc the answer at
  # SNil. Bool.to_u32 turns the predicate into the 1 the count adds
  match s:
    case SNil{}:
      acc
    case SCon{h, t}:
      vowels.count(t, (acc + Bool.to_u32(char.is_vowel(h)) : U32))

def chars.of(s: String, acc: List<&2, Char>) -> List<&2, Char>:
  # collect back to front, turn around at the end - the parse shape
  # d02 walks (String.wps, with WPs instead of Chars)
  match s:
    case SNil{}:
      List.reverse(&2, Char, acc)
    case SCon{h, t}:
      chars.of(t, Con{h, acc})

def report(s: String, count: U32, kept: String, mine_ok: Bool,
  base_ok: Bool) -> IO(Unit):
  IO.print("the string: " ++ s
    ++ "\nvowels: " ++ U32.show(count)
    ++ "\nvowels only: " ++ kept
    ++ "\nchars.of round-trips: " ++ Bool.show(mine_ok)
    ++ "\nString.to_list round-trips: " ++ Bool.show(base_ok))

def main() -> IO(Unit):
  do IO<Unit>:
    # read five times below, so +
    +s : String = "the quick brown fox jumps over the lazy dog"
    count : U32 = vowels.count(s, 0)
    kept : String = String.from_list(List.filter(~Char, ~char.is_vowel, String.to_list(s)))
    mine_ok : Bool = String.eq(String.from_list(chars.of(s, Nil{})), s)
    base_ok : Bool = String.eq(String.from_list(String.to_list(s)), s)
    report(s, count, kept, mine_ok, base_ok)
