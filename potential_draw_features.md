# Potential draw features

Ideas for `draw/` that have not been built — sketched and grounded in
the current code, deliberately uncommitted: nothing here is a promise,
only an analysis worth keeping for when the mood strikes.

## Antialiasing

**Question:** how complex would antialiasing be? **Verdict:** far less
nuts than it looks — two accidents of the library's design do most of
the work, and the quadtree representation does the rest.

### Why this library is secretly ready

1. **Every primitive takes `depth` explicitly** (`Draw.px(+depth, …)`,
   `Draw.fill(+depth, …)`, `Draw.seg(…, +depth, …)`): resolution is a
   parameter, not a hardcoded descent. Drawing two levels deeper is
   literally `depth + 2n` at the call site.
2. **The color channel helpers already exist** — `Draw.rgb`,
   `Draw.red/green/blue` (draw.bend lines 32, 739–745). The only new
   arithmetic the feature needs — averaging four packed colors — is
   assembled from functions the file already ships.
3. **Antialiasing is an `Image -> Image` function.** A `collapse` that
   matches `Qua{Pix a, Pix b, Pix c, Pix d}` into `Pix{average}` and
   recurses otherwise (~20 lines) joins the library's own mantra
   instead of breaking it: "every primitive is an `Image -> Image`
   function" survives unchanged, with a new member.

### The route: supersample, then collapse

Draw the same world at `depth + 2`, collapse back down. No alpha
channel needed — averaging *rendered* colors is fg-over-bg blending
done implicitly. And the quadtree does what a raster buffer cannot:
away from edges the tree is already a single `Pix`, so only edge
neighborhoods do real averaging work.

### The honest wrinkle

The walker-based primitives — `seg.walk` (Bresenham with an `err`
term), `circle.w1–w4`, the polygon scanline `xings`/`spans` — quantize
geometry to the integer grid *before* stamping. Deeper trees alone
would just draw thinner jaggies. Lines, circles and polygons need
their geometry scaled by the supersample factor (×4 coords, ×4 width,
×4 radius) feeding the same integer walkers, which then walk a 4×
finer grid automatically. Mechanical — every input is an explicit
number — but it touches each exerciser, unlike `fill`/`pixel`, which
subdivide by coordinates and supersample for free.

### What keeps it honest

- **The laws write themselves:** `collapse(Qua` of four identical
  `Pix)` `== Pix` (uniformity); a 2×2 black/white checker collapses to
  mid gray (pins the averaging arithmetic); an axis-aligned rect at
  integer bounds is unchanged by collapse (every 2×2 block is purely
  inside or outside) — antialiasing provably alters only the edges.
- **The pick lesson lives in this file:** the 172× native-lane
  disaster (guide/lessons.md rule 7) was born drawing — `FillV` is its
  scar. `collapse` must branch with matches, never picks; the pattern
  to copy is already in draw.bend.
- **The cost is the good cost:** 4× supersampling is 16× leaf stamping —
  uniform numeric work, the workload the guide says the GPU lane is
  for — and `all_demos.gpu` already exists in the folder. The README's
  measurement table gets its new rows.

### The routes, ranked

| route | change | cost | effort |
|---|---|---|---|
| supersample + collapse | `collapse` (~20 lines) + scaled-geometry wrappers + laws | 16× leaf stamping (area) | a focused afternoon, a day with the gate work |
| adaptive depth | every stamp target subdivides further near crossings | edge-proportional | a weekend, more law churn |
| analytic coverage | fractional coverage wired through every walker | minimal | the genuinely nuts one — skip it: supersampling gets ~95% of the win for none of the invasiveness |

And the payoff beyond the pictures: it would make a strong
"add examples back to bend" demo one day — antialiasing as a pure fold
over the quadtree, proven by `{==}` laws. Hard to top that as a
showcase of the representation.
