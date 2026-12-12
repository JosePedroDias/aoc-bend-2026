import Base

# ===================================================================
# A text into its lines, tail-recursively.
# ===================================================================
# Base's String.split and String.lines recurse once per character -
# the result assembles on the way back and the machine stack holds a
# frame per char of the text - so a real document's text overflows it
# (bend guide pitfalls, runtime rule 6). This walk keeps the chars it
# has read in an accumulator instead: every step is a tail call, so
# the depth is one frame however deep the text is.
#
# Import as `lines` and the names read as they do in the days:
# lines.of answers in the text's own order; lines.bag answers back to
# front - one List.reverse cheaper, for folds that cons their answer
# or sum over it without order. Empty lines never join, and a
# trailing newline adds no line, so no trim is needed on clean input.
# The separator is '\n' only: nothing trims a '\r'.
#
# Distilled from five days that each hand-rolled it (d06, d07, d08,
# d11, d12). The laws live in lib/LAWS.bend, gated by
# `bend lib/PROOF.bend`.

def step(chars: List<&2, Char>, acc: List<&2, String>) -> List<&2, String>:
  # the line done: its chars turned around into a string, consed onto
  # the bag; an empty line never joins
  match chars:
    case Nil{}:
      acc
    case _:
      Con{String.from_list(List.reverse(&2, Char, chars)), acc}

def go(s: String, cur: List<&2, Char>, acc: List<&2, String>) -> List<&2, String>:
  # the text walked char by char, tail-recursively: a newline ends the
  # line, any other char is consed onto the current line's accumulator
  match s:
    case SNil{}:
      step(cur, acc)      # the last line, if any
    case SCon{'\n', t}:
      go(t, Nil{}, step(cur, acc))
    case SCon{h, t}:
      go(t, Con{h, cur}, acc)

def bag(s: String) -> List<&2, String>:
  # the text's lines, back to front
  go(s, Nil{}, Nil{})

def of(s: String) -> List<&2, String>:
  # the text's lines, in the text's own order
  List.reverse(&2, String, go(s, Nil{}, Nil{}))
