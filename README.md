# lathe

Draw a profile curve, revolve it 360° around the y axis, and export a watertight binary `.stl`
ready for slicing. Add twisting creases or tiled surface patterns on top.

![vase](examples/vase.png)

## Running

```sh
./lathe              # open Home, with the current directory as the project folder
./lathe --dir DIR    # use DIR as the project folder
```

Opened from Finder, the project folder is `~/Documents/blood_projects/lathe`.

## Home

![home](examples/home.png)

The app opens on **Home**, your collection in the project folder:

- **Profiles** as cards with a 3D thumbnail (hover a card to spin it). Search by name in the
  toolbar and sort by **Recent** or **Name**. Click a card to open it; right-click for *Open*,
  *Rename…*, *Duplicate*, *Export STL…*, *Show in Finder* and *Move to Trash*.
- **Recent exports** with their folder, triangle count, size and age. Files that have since been
  moved or deleted are marked *Missing*. Click a row to open the profile it came from;
  right-click to open the exact settings it was exported with, *Export again* (rewrites the STL
  from those settings, e.g. when it went missing), *Show in Finder*, or remove it from the list.
- A new collection starts with three profiles: **Vase**, **Planter** and **Highball glass**
  (the planter and glass are hollow and print as one piece). They're added once; delete them
  freely. Their shapes are also in `examples/planter.json` and `examples/highball.json`.
- **+ New profile** opens the editor on a new shape. In the editor, **‹ Home** goes back (asking
  to save first if there are unsaved changes).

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
  (16–512) and zoom. With very detailed meshes, **≈** marks estimates shown while you edit.

## 3D Preview tab

![3D tab](examples/editor-3d.png)

Switch with **Profile | 3D Preview** in the toolbar. Drag to rotate; **Reset view** in the sidebar
restores the camera, and **View from below** looks up at the base (press again to go back).

While you edit, a lighter preview is shown; once edits settle it switches to the exact mesh that
will be exported (up to 1.5 million triangles). The note at the bottom says which one you're seeing, with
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

### Drainage holes

![drainage](examples/editor-drainage.png)

Round holes straight down through the floor of a hollow part, such as a planter.

- **Centre**, **Ring** or **Centre + ring** (3–24 holes in the ring), all one **Hole diameter**.
- **Ring position** is a percentage of the floor's radius (centre to wall); **Rotation** turns
  the ring.
- **Chamfer the bottom edge** bevels each hole's underside, which prints cleanly and stops
  water clinging to the edge.
- The part needs a hollow floor: a flat base and a flat inner floor, both reaching the centre
  line (like the Planter default). Holes keep at least 1.2 mm of material to the wall and to
  each other; when they don't fit, the section says why and export is blocked until they do.
- Holes stay round with a swirl or pattern on the walls.

## Saving and exporting

Profiles are kept as a collection in the project folder:

```
profiles/<name>.json   one file per saved profile
library.json           export history (the latest 50 exports)
```

- The profile's name is shown in the toolbar; click it to rename. A **• Edited** mark means it
  has unsaved changes, **• Not saved** that it was never saved.
- **Save** writes the profile to `profiles/<name>.json` (renaming the file if you renamed the
  profile). **Save as…** saves a copy under a new name. **New** starts an unsaved profile.
- **Export STL** opens a Save sheet starting in the project folder. Each export is added to
  `library.json` with the settings it was made from, and the next export starts in the same folder.
- Exports over 10 million triangles (500 MB) are refused; lower the pattern's Detail or Cells.
- If `library.json` is ever damaged, it is kept as `library (damaged).json` and a new history starts.
- Leaving the editor (‹ Home or New) with unsaved changes asks whether to save them.
- A `part.json` from older versions is copied into `profiles/` the first time.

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
`vase-pillow-swirl.json`). `planter.json` (with drainage holes) and `highball.json` are the
two hollow defaults.

## Building

Needs [Blood](https://github.com/anomalyco/blood) and Clang 16+ with a macOS 14.4+ SDK.
`tools/clang` wraps Homebrew LLVM with the Xcode SDK; point `BLOOD_CC` at it or at your own Clang.

```sh
export BLOOD_CC=$PWD/tools/clang
blood test
blood build -o lathe
```
