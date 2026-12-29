# lathe

Draw a profile curve, revolve it 360° around the y axis, and export a watertight binary `.stl`
ready for slicing. Add twisting creases or tiled surface patterns on top.

![vase](examples/vase.png)

## Running

```sh
./lathe              # open the editor (files save in the current directory)
./lathe --dir DIR    # open the editor with DIR as the project folder
```

## Profile tab

![profile tab](examples/editor-profile.png)

- The grid is in millimetres. **x is the radius**; the dashed **y axis** is the axis of revolution.
  The faint left half mirrors the silhouette.
- **Right-click empty space** to *Add point at end*, *Add point at start*, or, near the curve,
  *Insert point on curve*.
- **Right-click a point** to *Make smooth* / *Make corner* or *Delete point*.
- **Drag** points to move them; select a point to drag its handles. Points dragged onto the axis
  snap to it: an end on the axis closes to a point, an end off the axis gets a flat cap.
- If the curve can't make a solid (it crosses the axis or itself) it turns red and the status bar
  says why.
- The sidebar shows volume, maximum diameter, height and triangle count, and sets the steps around
  (16–512) and zoom.

## 3D Preview tab

![3D tab](examples/editor-3d.png)

Switch with **Profile | 3D Preview** in the toolbar. Drag to rotate; **Reset view** in the sidebar
restores the camera. While you edit, a lighter preview is shown; once edits settle it switches to
the exact mesh that will be exported. The note at the bottom says which one you're seeing, with
the triangle count and approximate file size.

## Effects

Each effect in the sidebar has a header: click the **name** to show or hide its controls, and use
the **switch** to turn it on or off.

Click any value next to a slider to type it instead (for example `37`, `-45`, `1,5 mm`, `12 %`).
**Enter** or **Tab** applies it, **Escape** cancels.

### Swirl creases

Creases that run from bottom to top and twist as they climb.

![swirl in the editor](examples/editor-swirl.png)

| Setting | Range |
|---|---|
| Shape | *Flutes* (soft ridges), *Facets* (flat faces, sharp edges), *Creases* (sharp V grooves) |
| Creases | 2–64 |
| Twist | −720° to +720°, bottom to top |
| Depth | 0–50% of the local radius, cut inward |
| Twist easing | Linear or Ease in-out |
| Fade at bottom / top | 0–50% of the height |

The Profile tab shows the groove depth as a dashed line inside the curve. Strong twists make
large files.

![swirl examples](examples/swirls.png)

*Flutes, facets, and 720° eased creases.*

### Surface pattern

Tiles over the side of the solid.

![pattern in the editor](examples/editor-pattern.png)

| Setting | Range |
|---|---|
| Shape | *Diamonds* or *Hexagons* |
| Outset / Inset | Raise or sink the tiles |
| Invert | Swap tiles and gaps (raised ridges or cut grooves) |
| Cells around | 3–96 |
| Height ÷ width | 0.25–4 |
| Gap, Depth | 0–5 mm |
| Edges | *Sharp*, *Bevel*, *Round* (with an edge width), or *Pillow* |
| Corner rounding | 0–50% (50% gives round tiles) |
| Fade at bottom / top | 0–50% of the height |
| Detail | 6–48 mesh samples per cell (default 12) |
| Follow swirl twist | With a swirl on, rotate the pattern with it |

- The Profile tab shows how far the pattern reaches as a dashed line next to the curve.
- The pattern fades out on flat parts of the curve, such as a flat base.
- Where the curve folds back on itself, the two walls must be further apart than the pattern
  depth; otherwise the editor reports "Pattern too deep".
- Higher **Detail** gives crisper tile edges and bigger files. For the example diamond vase:
  Detail 12 is 88k triangles (4.4 MB), 24 is 271k (14 MB), 48 is 943k (47 MB).

![detail 12 vs 48](examples/pattern-detail.png)

*Detail 12 (left) and 48 (right).*

![pattern examples](examples/patterns.png)

*Outset diamonds with round edges, inset hexagons with bevels, pillow diamonds following a swirl.*

## Saving and exporting

- **Save profile** writes `part.json` to the project folder; it loads on the next launch.
- **Export STL** opens a Save sheet starting in the project folder. The chosen name becomes the
  profile's name, and the next export starts in the same folder.

From the command line:

```sh
./lathe export examples/vase.json -o vase.stl
# wrote vase.stl: 32768 triangles, 244.5 cm³
```

## STL output

Binary STL in millimetres with **Z up**: the editor's y axis becomes Z. Meshes are closed (every
edge shared by exactly two triangles) with outward normals; export refuses anything else.

## Examples

`examples/` has profiles to open or export: `vase.json`, swirls (`vase-flutes.json`,
`vase-facets.json`, `vase-creases.json`) and patterns (`vase-diamonds.json`, `vase-hex.json`,
`vase-pillow-swirl.json`).

## Building

Needs [Blood](https://github.com/anomalyco/blood) and Clang 16+ with a macOS 14.4+ SDK.
`tools/clang` wraps Homebrew LLVM with the Xcode SDK; point `BLOOD_CC` at it or at your own Clang.

```sh
export BLOOD_CC=$PWD/tools/clang
blood test
blood build -o lathe
```
