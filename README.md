# lathe

Draw a profile curve, revolve it 360° around the y axis, export a watertight binary `.stl`.

![vase](examples/vase.png)

## Editor

`./lathe` (or `./lathe --dir DIR`). Files save in the current directory, or
`~/Documents/blood_projects/lathe` when launched from Finder.

- The grid is in millimetres. **x is the radius**, the dashed **y axis is the axis of revolution**.
- **Right-click empty space** for a menu: *Add point at end*, *Add point at start*, and, when you
  click near the curve, *Insert point on curve* (splits the curve there without changing its shape).
- **Right-click a point** for *Make smooth* / *Make corner* and *Delete point*. Smooth gives the
  point aligned handles; corner removes them. Escape or a click elsewhere closes the menu.
- Drag points with the primary button; select one to drag its handles. A primary click on empty
  space deselects.
- Points dragged near or past the axis snap onto it. An end on the axis closes to a point;
  an end off the axis gets a flat disc cap.
- The faint left half is the mirrored silhouette (the part seen from the front).
- Sidebar: volume, max diameter, height, triangle count, steps around (16–512, default 128), zoom.
- The curve turns red and the status bar explains why when it can't make a solid: it crosses
  the axis, touches the axis mid-way, or the outline crosses itself.
- **Save profile** writes `part.json` (loaded on next launch).
- **Export STL** opens the macOS Save sheet, starting in the project folder with the profile's
  name. Type a name, pick any folder, or cancel. After an export, the chosen name becomes the
  profile's name and the next export starts in the same folder.

![profile tab](examples/editor-profile.png)

### 3D Preview tab

Switch with **Profile | 3D Preview** in the toolbar. Drag to rotate (left/right spins around the
axis, up/down tilts); **Reset view** in the sidebar. Faint 15° bands make spinning visible on the
symmetric solid. The preview is a software renderer (perspective, back-face culling, depth sort,
smooth shading with crisp creases) drawn through `ui`'s GPU triangles. It uses up to 16 samples per
segment and a step count rounded to a multiple of 24 (max 24k triangles); the export uses the
profile's full settings.

![3D tab](examples/editor-3d.png)

### Effects: swirl creases

In the sidebar's **Effects** section, switch on **Swirl creases** to add creases that run from the
bottom to the top and twist as they climb.

- **Shape:** *Flutes* (soft sine ridges), *Facets* (flat faces with sharp edges; slices blend toward a
  regular polygon, fully flat once depth reaches the polygon's own depth, shown next to the value),
  *Creases* (sharp V grooves between rounded ridges).
- **Creases** 2–64, **Twist** −720° to +720° (bottom to top), **Depth** 0–50% of the local radius
  (grooves cut inward; the curve you draw stays the outer silhouette), **Twist easing** linear or
  ease in-out, **Fade at bottom / top** 0–50% of the height (creases blend back to round, e.g. for a
  stable base).
- The Profile tab shows the groove depth as a dashed line inside the curve.
- Settings save in the profile JSON under `swirl`; older profiles load with it off.

![swirl in the editor](examples/editor-swirl.png)

Exported with `lathe export` and rendered from the STL files (flutes, facets, 720° eased creases):

![swirl examples](examples/swirls.png)

How it's built: twist and depth depend only on height, and every ring is rotated by its twist so
each crease stays on the same mesh columns (steps are rounded to a multiple of 2 × creases, keeping
facet edges and crease valleys sharp). That means a valid curve can never fold into itself however
deep the creases go, and the mesh keeps the same closed structure as the plain solid. Extra rings
are added wherever the twist would turn more than one column between rings; exports have no cap
on this (beyond a 2,000-ring safety limit), while live editing and the preview cap it at 360 rings
so sliders stay responsive. Strong twists therefore make big files: the 720° example is 458k
triangles (23 MB).

### Colours

The app uses the [Hufflepuff palette](https://www.color-hex.com/color-palette/816): gold
`#ecb939` for the accent (curve, selected options, sliders, switches, the 3D model), light gold
`#f0c75e` for highlights, taupe `#726255` for borders, brown `#372e29` for panels and black for
the window. A few shades are derived from it: warm off-white text, a near-black brown canvas and
a warm red for errors. They're all in `theme.blood`, together with the app's own switch and
slider (`ui.kit`'s versions always use the built-in red accent).

### Effects sidebar

Each effect has a header: click its **name** to show or hide its controls; only the **switch** on
the right turns the effect on or off. Turning an effect on also opens its controls, and effects
that are on start expanded. Controls of an effect that is off stay usable (dimmed), so you can
set it up before switching it on.

**Typing values:** click any value next to a slider (e.g. "90°") to type one. Enter or Tab
applies it, Escape cancels, and clicking anything else applies it too. Units, a minus sign and
a decimal comma are fine ("1,5 mm", "12 %", "-45"). Typed values are more precise than the
sliders (1° twist, 0.01 mm, 0.01 ratio) and are kept within each setting's range. Text that
isn't a number turns the box red and keeps it open.

### Effects: surface pattern

Switch on **Surface pattern** in the Effects section (the switch, not the name) to cover the side of the solid with tiles.

- **Shape:** *Diamonds* or *Hexagons*. Switching shape sets its natural proportion (diamonds 1.5,
  regular hexagons 1.15).
- **Outset / Inset** raises or sinks the tiles; **Invert** swaps tiles and gaps (raised ridges or
  cut grooves).
- **Cells around** 3–96 (always a whole number, so the pattern meets itself), **Height ÷ width**
  0.25–4 (at the widest radius; cells narrow where the part does and keep their height up the
  curve), **Gap** and **Depth** 0–5 mm.
- **Edges:** *Sharp*, *Bevel* and *Round* (with an edge width), or *Pillow* (whole tile domes).
  **Corner rounding** 0–50% (50% = round tiles).
- **Fade at bottom / top**, **Detail** (mesh samples per cell, 6–48, default 12) and, with a swirl,
  **Follow swirl twist**.
- The Profile tab shows the pattern's reach as a dashed green line next to the curve.

Points move along their radius, so the pattern fades out on flat or nearly flat parts of the curve
(a flat base, a shoulder, the tip of a lip) instead of folding the surface. Where the curve comes
back on itself (a lip or folded wall), two parts at the same height must be further apart than
their combined pattern depth, otherwise the editor says "Pattern too deep…". Patterns need fine
meshes. Tile edges snap to straight lines, and rings get closer where the part narrows, but
small cells (the neck of a vase) still show some roughness at low Detail. For the diamond
vase: Detail 12 → 88k triangles (4.4 MB), 24 → 271k (14 MB), 48 → 943k (47 MB, clean
everywhere). The 3D tab shows a light preview while you edit, and the exact export mesh 0.3 s after
edits settle (up to 1.5M triangles; a note at the bottom says which you're seeing). Meshes over
150k triangles rotate with the light preview and switch back to full detail when you let go.

![detail 12 vs 48](examples/pattern-detail.png)

![pattern in the editor](examples/editor-pattern.png)

Exported and rendered from STL (diamonds outset with round edges, hexagons inset with bevels,
pillow diamonds following a swirl):

![pattern examples](examples/patterns.png)

Screenshot mode: `LATHE_SHOT=out.png [LATHE_TAB=3d] [LATHE_YAW=0.6] ./lathe` renders the window
offscreen to a PNG and exits. `LATHE_ACTION=export|save|menu|edit` presses Export STL / Save profile, or right-clicks at
`LATHE_MENU_AT=x,y` (mm), at launch; with export, `LATHE_SAVE_AS=/path/name.stl` (or `cancel`) answers the Save sheet, since
the macOS Save panel runs in a separate process and can't be driven by synthetic input.

## Command line

```sh
./lathe export examples/vase.json -o examples/vase.stl
# wrote examples/vase.stl: 32768 triangles, 244.5 cm³
```

## STL output

Binary STL in millimetres, **Z up** (slicer convention): the editor's y becomes Z. Every edge is
shared by exactly two triangles, normals point outward, and export refuses any mesh that fails
that check.

## Code

| File | What |
|---|---|
| `bezier.blood` | `Anchor`/`Profile` (JSON), cubic evaluation, sampling to a polyline |
| `check.blood` | validation, outline, Pappus volume, segment intersection |
| `revolve.blood` | revolution (with swirl) into an indexed mesh, caps, poles, winding fix, watertight check, `solid` |
| `stl.blood` | binary STL writer, `measure` (sidebar stats), `export_stl` |
| `editor.blood` | editor state and update (`Msg`, hit-testing, dragging, smooth/corner) |
| `view.blood` | toolbar + tab switch, stacked canvases (grid / shape / handles), 3D stage, input layers, sidebar |
| `theme.blood` | palette, switch, slider, divider |
| `pattern.blood` | pattern settings, tile outlines and rounded-tile distance, edge profiles, wall factor, ring refinement, too-deep check |
| `swirl.blood` | swirl settings, crease shapes, twist/easing/fades, step rounding, ring refinement |
| `preview.blood` | 3D preview mesh, shading normals, orbit camera, projection/culling/sorting into GPU triangles |
| `main.blood` | window loop, CLI export, file work |
| `files.blood`, `native/files.c`, `native/save_panel.m` | atomic file writes and the Export STL Save sheet, usable from inside the ui loop |

Tests (`*_tests.blood`, 111): volumes against exact formulas (cylinder, sphere, Pappus), watertight
and outward meshes, STL byte layout, validation cases, 300-trial property tests over random curves,
editor behaviour, preview mesh/culling/camera/lazy rebuild, headless pointer drags through the real UI on both tabs, and swirl tests: twist-invariant volume, slice-area formulas for all three shapes, facet corners on columns, twist angle, ring spacing, fades, easing, poles, folded profiles, export triangle count, and 120 random swirled profiles.

## Build on this Mac

`ui` needs Clang 16+ and a macOS 14.4+ SDK; `tools/clang` wraps Homebrew LLVM for this machine.

```sh
export BLOOD_CC=$PWD/tools/clang
~/.blood/bin/blood test
~/.blood/bin/blood build -o lathe
```
