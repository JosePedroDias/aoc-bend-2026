# draw - a pure 2D library over Base's Image quadtree

Every primitive is an `Image -> Image` function: no effects, no
linking, so the same code runs on every lane, and the window or the
PPM export just shows the value the code builds. A window holds a
square quadtree - `Pix{color}` paints a whole sub-square, `Qua` splits
it in four - and a screen is 2^depth pixels wide, so a 256x256 screen
is (depth 8, mid 128, area 65536), and a 1000x1000 grid is
(10n, 512, 1048576).

The API is one idea - polygons - over two atoms:

- `Draw.pixel` / `Draw.get` set and read one pixel.
- `Draw.fill` paints a half-open box, quadtree-wise - the engine under
  every span and stamp.
- `Draw.poly(points, color)` is the even-odd scanline fill of a point
  list; concave and self-crossing shapes included, boundary rows too.
- `Draw.stroke(points, width, color)` is the closed outline: every
  walked position of each edge gets a w x w stamp, so width 1 is the
  plain outline and text inherits weight. Stamps clamp at the top and
  left edge; keep wide strokes away from the others.
- `Draw.circle.points(cx, cy, r)` is the circle AS a polygon - four
  integer octant walks, 4r points, r >= 1. Filling or outlining a
  circle is `Draw.poly` or `Draw.stroke` over these points; there is no
  other circle code.
- `Draw.text(s, width, ..., x, y, scale, color)` is a stroke-segment
  font: each glyph is a few open point paths on a 5x7 grid, drawn by
  the same stamping machinery.
- `Draw.row`, `Draw.count`, `Draw.row.bytes` are the readouts; the last
  is the trivial PPM export - PPM to PNG stays a shell call (`sips`).

The library's claims are its own laws, in `LAWS.bend` beside the code,
proven by `PROOF.bend` beside them: pixels land where asked and `get`
reads them back, fill covers exactly its half-open box, the scanline
agrees with the quadtree fill, stroke width is honest on the axes,
circle points stay on the circle, text paints inside its box. `bend
draw/PROOF.bend` is this folder's gate - run it when anything here
changes.

## The files

- `draw.bend` - the library: the atoms, the stroking engine, the
  circle walk, the scanline fill, the stroke-segment font, the readouts.
- `LAWS.bend`, `PROOF.bend` - the library's own gate: the laws proven
  beside the code they govern.
- `ppm.bend` - the PPM shell: the one effectful corner of the export,
  kept apart so the library stays pure Image -> Image. One call,
  ppm.save, writes the header and every row.
- `pixel.bend` - the pixel demo, and nothing else: three pixels set,
  then read back with `Draw.get` and printed; no PPM, the read is the
  demo.
- `poly.bend`, `stroke.bend`, `text.bend`, `circle.bend` - one
  primitive each, each writing its own PPM through the shared shell.
- `all_demos.bend` - every demo scene in one native window: a key
  press advances to the next, and the last press closes the window.

## Commands, from the repo root

```bash
bend draw/PROOF.bend                                   # the library's gate
(cd draw && bend pixel.bend)                           # prints colors read back
(cd draw && bend circle.bend)                          # writes draw/circle.ppm
sips -s format png draw/circle.ppm --out draw/circle.png
bend draw/all_demos.bend -o draw/all_demos && ./draw/all_demos
```

The PPMs, the PNGs you convert from them, and the native binaries are
gitignored; regenerate them whenever.
