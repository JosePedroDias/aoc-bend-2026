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
# ---- Base's own string kit ---------------------------------------------
#
# The puzzle-facing half of Base's String/Char surface, one runnable
# check each, below the walks that implement it:
#
#   String.split   one Char, a reusable &2 list; a doubled space keeps
#                  an empty word - filter or parse it away (d05's
#                  btn.word answers None for it)
#   String.trim    trim_start/trim_end/trim - space, and everything
#                  from tab to carriage return; files end with newlines
#   String.take/   Nat-indexed slices; String.get answers a Maybe - a
#   drop/get       Maybe.show prints one, or unwrap in a helper (dos 2)
#   String.contains/starts_with/ends_with
#                  the searches - a whole String pattern, not one Char
#   String.to_upper/to_lower
#                  the case pair
#   String.append  append and its ++ sugar; repeat; join over a
# /repeat/join    List<&2, String>
#   U32.read/     the number bridge: read hands digits back as a
#   U32.show      Maybe (no sign support - a '-' reads as None), show
#                  prints canonical digits, "0" for zero
#   Char.show/     the one-char string; the codepoint pair ('0' is 48);
#   to_u32/        is_digit over it
#   from_u32/is_digit
#   Set           Base's string-keyed set - a Map<&2, Unit> crit-bit
#                  tree, one path per look (an Array would re-walk its
#                  whole tree per get, lessons.md rule 14); has
#                  answers the set beside its verdict, True present -
#                  negate for fresh (d05's closure lives on two of
#                  them); Map is the keyed shape beneath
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

def read.or_zero(got: Maybe<&2, U32>) -> U32:
  # U32.read's answer unwrapped - the Maybe-unwrapping shape to copy
  # (dos 2; io_cheatsheet's num_or_zero, d05's value.got)
  match got:
    case Some{v}:
      v
    case None{}:
      0

def set.has.got(got: Set() & Bool) -> Bool:
  # Set.has's verdict - the set rides beside it (dos 2 again)
  match got:
    case (s, has):
      has

def kit.report(split_ok: Bool, trim_ok: Bool, slice_ok: Bool,
  search_ok: Bool, case_ok: Bool, build_ok: Bool, bridge_ok: Bool,
  char_ok: Bool, set_ok: Bool) -> IO(Unit):
  IO.print("\n- the kit -"
    ++ "\nString.split words, empties kept (join shows them): "
      ++ Bool.show(split_ok)
    ++ "\nString.trim eats the newline ends: " ++ Bool.show(trim_ok)
    ++ "\ntake/drop slice, get answers a Maybe: " ++ Bool.show(slice_ok)
    ++ "\ncontains/starts_with/ends_with search: " ++ Bool.show(search_ok)
    ++ "\nto_upper/to_lower case: " ++ Bool.show(case_ok)
    ++ "\nappend/++/repeat/reverse build: " ++ Bool.show(build_ok)
    ++ "\nU32.read/U32.show bridge (no sign): " ++ Bool.show(bridge_ok)
    ++ "\nChar.show/from_u32/to_u32/is_digit: " ++ Bool.show(char_ok)
    ++ "\nSet over strings, has answers present: " ++ Bool.show(set_ok))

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
    # Base's own kit, one check per line
    split_ok : Bool = String.eq(String.join(String.split("one  two", ' '), "-"),
      "one--two")
    trim_ok : Bool = String.eq(String.trim("  buttons\n"), "buttons")
    slice_ok : Bool = Bool.and(String.eq(String.take("abcdef", 3n), "abc"),
      Bool.and(String.eq(String.drop("abcdef", 4n), "ef"),
        String.eq(Maybe.show(~&2, ~Char, ~Char.show, String.get("abcdef", 1n)),
          "Some(b)")))
    search_ok : Bool = Bool.and(String.contains("abcd", "bc"),
      Bool.and(String.starts_with("abcd", "ab"), String.ends_with("abcd", "cd")))
    case_ok : Bool = Bool.and(String.eq(String.to_upper("aBc"), "ABC"),
      String.eq(String.to_lower("aBc"), "abc"))
    build_ok : Bool = Bool.and(String.eq(String.append("ab", "cd"), "abcd"),
      Bool.and(String.eq("ab" ++ "cd", "abcd"),
        Bool.and(String.eq(String.repeat("ab", 3n), "ababab"),
          String.eq(String.reverse("abc"), "cba"))))
    bridge_ok : Bool = Bool.and(U32.is_eq(read.or_zero(U32.read("1353")), 1353),
      Bool.and(U32.is_eq(read.or_zero(U32.read("-5")), 0),
        String.eq(U32.show(1353), "1353")))
    char_ok : Bool = Bool.and(String.eq(Char.show(Char.from_u32(51)), "3"),
      Bool.and(U32.is_eq(Char.to_u32('0'), 48), Char.is_digit('3')))
    set_ok : Bool = Bool.and(
      set.has.got(Set.has(Set.from_list(String.split("one  two", ' ')), "two")),
      Bool.not(set.has.got(Set.has(Set.from_list(String.split("one  two", ' ')),
        "three"))))
    report(s, count, kept, mine_ok, base_ok)
    kit.report(split_ok, trim_ok, slice_ok, search_ok, case_ok, build_ok,
      bridge_ok, char_ok, set_ok)
