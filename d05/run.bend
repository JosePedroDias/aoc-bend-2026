import Base

import ../helpers.bend as H

# https://adventofcode.com/2026/day/5
# Rhythmic Factory

def part1(s: String) -> U32:
  # TODO
  42

def part2(s: String) -> U32:
  # TODO
  42

def main() -> IO(Unit):
  do IO<Unit>:
    args : List<String> <- IO.args()
    +text : String <- H.read_file(H.input_path(args, "d05/sample.txt"), 100000) # TODO edit
    p1 : U32 = part1(text)
    p2 : U32 = part2(text)
    H.report(p1, p2)
