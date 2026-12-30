# lathe

<img src="assets/icon.png" alt="Lathe icon" width="128">

Draw a profile curve, revolve it 360° around the y axis, and export a watertight binary `.stl`
ready for slicing.

- **Draw** the profile with Bézier curves and see the exact solid in 3D.
- **Add effects:** hollow it into a pot, twisting creases, tiled surface patterns, and drainage
  holes for planters.
- **Keep a collection** of profiles with 3D thumbnails, and a history of your exports.
- **Export** from the app or the command line.

![pattern examples](examples/patterns.png)

## Installing

Download the latest zip for your system from
[Releases](https://github.com/Sam23D/lathe/releases).

### Mac

Needs macOS 15 or later, on Apple silicon or Intel. Unzip and move **Lathe** to Applications.

The app isn't signed with an Apple developer certificate, so macOS blocks its first launch. To allow
it:

1. Open Lathe. In the warning, click **Done**, not *Move to Trash*.
2. Within an hour, open **System Settings → Privacy & Security** and scroll down to **Security**.
3. Next to the message about Lathe, click **Open Anyway**, then confirm with your password.

You only do this once per download.

### Windows

Needs 64-bit Windows 10 or 11. Unzip and open **Lathe.exe**; keep the files beside it. The app isn't
signed, so Windows may warn about an unknown publisher: click **More info**, then **Run anyway**.

## Running

```sh
./lathe              # open Home, with your collection in ~/Documents/Lathe
./lathe --dir DIR    # keep the collection in DIR instead
```

With the downloaded app, use `/Applications/Lathe.app/Contents/MacOS/lathe` (Mac) or `Lathe.exe`
(Windows) in place of `./lathe`. On Windows the collection is in `Documents\Lathe`, and the menus say
*File Explorer* and *Recycle Bin* where this page says Finder and Trash.

## Home

![home](examples/home.png)

The app opens on **Home**, your collection of profiles and exports.

**Profiles** are cards with a 3D thumbnail and the effects they use; hover a card to spin it.

- Search by name in the toolbar, and sort by **Recent** or **Name**.
- Click a card to open it. Right-click for *Open*, *Rename…*, *Duplicate*, *Export STL…*,
  *Show in Finder* and *Move to Trash*.
- **+ New profile** starts a new, unsaved shape.

**Recent exports** show each STL's folder, triangle count, size and age. Files that have since been
moved or deleted are marked *Missing*.

- Click a row to open the profile it came from.
- Right-click for *Open settings from this export* (the profile exactly as it was exported),
  *Export again* (rewrites the STL from those settings), *Show in Finder* and *Remove from list*.

A new collection starts with three profiles: **Vase**, **Planter** and **Highball glass**. All
are hollow and print as one piece. They're added once, so you can delete them.

![planter, its base, and the highball glass](examples/defaults.png)

*Planter, its drainage holes from below, and the highball glass.*

## Profile tab

![profile tab](examples/editor-profile.png)

- The grid is in millimetres. **x is the radius**; the dashed **y axis** is the axis of revolution.
  The faint left half mirrors the silhouette.
- **Right-click empty space** to *Add point at end*, *Add point at start*, or, near the curve,
  *Insert point on curve*.
- **Right-click a point** to *Make smooth* / *Make corner* or *Delete point*.
- **Drag** points to move them; select a point to drag its handles. Points dragged near the axis
  snap to it: an end on the axis closes to a point, an end off the axis gets a flat cap.
- If the curve can't make a solid (it crosses the axis or itself) it turns red and the status bar
  says why.

![point menu](examples/editor-menu.png)

The sidebar shows:

- **Solid:** volume, maximum diameter, height and triangle count. With very detailed meshes, **≈**
  marks estimates shown while you edit.
- **Mesh:** the steps around (16–512; more is rounder), and the zoom.
- **Effects:** see below.

## 3D Preview tab

![3D tab](examples/editor-3d.png)

Switch with **Profile | 3D Preview** in the toolbar. Drag to rotate; **Reset view** in the sidebar
restores the camera, and **View from below** looks up at the base (press again to go back).

While you edit, a lighter preview is shown; once edits settle it switches to the exact mesh that
will be exported (up to 1.5 million triangles). The note at the bottom says which one you're
seeing, with the triangle count and file size.

## Effects

Each effect in the sidebar has a header: click the **name** to show or hide its controls, and use
the **switch** to turn it on or off. Effects can be combined.

Drag a slider, or use the keyboard: arrow keys move one step, Page Up / Page Down ten, Home / End
go to the ends. Click the value next to it to type one instead (for example `37`, `-45`, `1,5 mm`,
`12 %`): **Enter** or **Tab** applies it, **Escape** cancels.

![guides on the Profile tab](examples/editor-guides.png)

The Profile tab shows what effects do as dashed lines: the inside of a hollow part, groove depth
inside the curve, and pattern depth next to it.

### Hollow

Turns the shape into a pot, cup or vase. Draw only the outside; the inner wall, rim and floor
follow from it.

![hollow in the editor](examples/editor-hollow.png)

| Setting | Range |
|---|---|
| Wall | 0.4–10 mm, measured straight through at the thinnest spot |
| Floor | 0.4–20 mm |
| Rim | *Flat* or *Rounded* |
| Inside follows the creases | With a swirl on: grooves inside too, for a lighter wall. Off keeps the inside smooth |

- The top must be open: the curve ends away from the centre line. Shapes with their inner wall
  already drawn, like the Planter, don't need this effect.
- Where a neck is too narrow for the cavity, the section says at what height, and export is
  blocked until it fits.
- Tiles and grooves cut into the outside don't thin the wall: it is measured behind them.
- Following steep creases needs a thicker wall between them to keep its thickness.
- Drainage holes work on any hollowed part with a flat base.

![hollow examples](examples/hollows.png)

*A rounded rim, an inside that follows the creases, and a hollow diamond vase.*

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

Strong twists make large files.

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
| Follow swirl twist | With a swirl on, rotate the pattern with it. Set the swirl's Depth to 0 for twisted tiles without creases |

- The pattern fades out on flat parts of the curve, such as a flat base.
- Where the curve folds back on itself, the two walls must be further apart than the pattern
  depth; otherwise the editor reports "Pattern too deep".
- Higher **Detail** gives crisper tile edges and bigger files. For the example diamond vase:
  Detail 12 is 88k triangles (4.4 MB), 24 is 271k (14 MB), 48 is 943k (47 MB).

![detail 12 vs 48](examples/pattern-detail.png)

*Detail 12 (left) and 48 (right).*

*The examples at the top of this page: outset diamonds with round edges, inset hexagons with
bevels, and pillow diamonds following a swirl.*

### Drainage holes

![drainage](examples/editor-drainage.png)

Round holes straight down through the floor of a hollow part, such as a planter.

| Setting | Range |
|---|---|
| Layout | *Centre*, *Ring* or *Centre + ring* |
| Hole diameter | 1–40 mm, the same for every hole |
| Holes in the ring | 3–24 |
| Ring position | 10–95% of the way from the centre to the wall |
| Rotation | 0–360°, turns the ring |
| Chamfer | Bevels each hole's bottom edge by 0.1–5 mm, or off |

- The part needs a floor: turn on **Hollow**, or draw a flat inner floor that reaches the centre
  line (like the Planter default). Holes keep at least 1.2 mm of material to the wall and to
  each other; when they don't fit, the section says why and export is blocked until they do.
- Holes stay round with a swirl or pattern on the walls.
- Use **View from below** in the 3D tab to see them.

## Saving and exporting

Profiles are kept as a collection in `~/Documents/Lathe` (or the `--dir` folder):

```
profiles/<name>.json   one file per saved profile
library.json           export history (the latest 50 exports)
```

- The profile's name is shown in the toolbar; click it to rename. A **• Edited** mark means it
  has unsaved changes, **• Not saved** that it was never saved.
- **Save** writes the profile to `profiles/<name>.json` (renaming the file if you renamed the
  profile). **Save as…** saves a copy under a new name. **New** starts an unsaved profile.
- **Export STL** opens a Save sheet starting in the collection folder. Each export is added to
  `library.json` with the settings it was made from, and the next export starts in the same folder.
- Exports over 10 million triangles (500 MB) are refused; lower the pattern's Detail or Cells.
- If `library.json` is ever damaged, it is kept as `library (damaged).json` and a new history starts.
- Leaving the editor (**‹ Home** or **New**) with unsaved changes asks whether to save them.
- A `part.json` from older versions is copied into `profiles/` the first time.

From the command line:

```sh
./lathe export examples/vase.json -o vase.stl
# wrote vase.stl: 32768 triangles, 244.5 cm³
```

Without `-o`, the STL is written next to the profile with the same name.

## STL output

Binary STL in millimetres with **Z up**: the editor's y axis becomes Z. Meshes are closed (every
edge shared by exactly two triangles) with outward normals; export refuses anything else.

## Examples

`examples/` has profiles to export from the command line. To open one in the app, copy it into
`~/Documents/Lathe/profiles/`.

| Profile | Shows |
|---|---|
| `vase.json` | The plain vase (`vase.stl` is its export) |
| `vase-flutes.json`, `vase-facets.json`, `vase-creases.json` | Swirl creases |
| `vase-diamonds.json`, `vase-hex.json` | Surface patterns |
| `vase-pillow-swirl.json` | A pattern following a swirl |
| `vase-hollow.json` | The vase, hollowed with a rounded rim |
| `planter.json` | A hollow planter with drainage holes |
| `highball.json` | A hollow glass |

## Building

Needs [Blood](https://github.com/anomalyco/blood) and Clang 16+ with a macOS 14.4+ SDK.
`tools/clang` wraps Homebrew LLVM with the Xcode SDK; point `BLOOD_CC` at it or at your own Clang.

```sh
export BLOOD_CC=$PWD/tools/clang
blood test
blood build -o lathe
```

Working on the code? Start with [AGENTS.md](AGENTS.md).

## License

[MIT](LICENSE): free to use, change and share, and provided as is, without warranty. The app also
contains parts of Blood, and on Windows Microsoft's C runtime, under the licences in its `Licenses`
folder (on a Mac, inside `Lathe.app/Contents/Resources`).
