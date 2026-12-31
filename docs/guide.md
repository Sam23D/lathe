# Guide

[Home](#home) · [Profile tab](#profile-tab) · [3D Preview tab](#3d-preview-tab) ·
[Effects](#effects) ([Hollow](#hollow), [Wavy rim](#wavy-rim), [Sway](#sway),
[Swirl](#swirl-creases), [Pattern](#surface-pattern), [Drainage](#drainage-holes)) ·
[Mould tab](#mould-tab) · [Saving](#saving) · [Exporting](#exporting) ·
[Command line](#command-line) · [Examples](#examples)

On Windows, the menus say *File Explorer* and *Recycle Bin* where this guide says Finder and Trash.

## Home

Your collection of profiles and exports. A new one starts with three hollow profiles that print as
one piece: **Vase**, **Planter** and **Highball glass**. Their curves draw only the outside, and
[Hollow](#hollow) makes the inside. They're added once, so you can delete them. **Add the three
examples** on an empty Home brings them back.

**Profiles** are cards with a 3D thumbnail and the effects they use. Hover a card to spin it.

- Click a card to open it, or **+ New profile** to start an unsaved shape.
- Right-click for *Open*, *Rename…*, *Duplicate*, *Export STL…*, *Show in Finder* and
  *Move to Trash*.
- Search by name in the toolbar, and sort by **Recent** or **Name**.

**Recent exports** show each STL's folder, triangle count, size and age. Files moved or deleted since
are marked *Missing*.

Home says so when a profile's file is damaged, or when the folder can't be read. The files are left as
they are.

- Click a row to open the profile it came from.
- Right-click for *Open settings from this export* (the profile exactly as exported), *Export again*
  (rewrites the STL from those settings), *Show in Finder* and *Remove from list*.

## Profile tab

The grid is in millimetres. **x is the radius**, and the dashed **y axis** is the centre line. The
faint left half mirrors the outline.

| To | Do this |
|---|---|
| Add a point | Right-click empty space: *Add point at end*, *Add point at start* or, near the curve, *Insert point on curve* |
| Change or delete a point | Right-click it: *Make smooth* / *Make corner*, *Delete point* |
| Move a point | Drag it. Near the centre line it snaps on |
| Bend the curve | Select a point, then drag its handles |

An end on the centre line closes to a point; an end off it gets a flat cap. If the curve can't make a
solid (it crosses the centre line or itself), it turns red, a message says why, and the spot is
marked. Export is off until it is fixed.

Dashed lines show what effects do: the inside of a hollow part, the bottom of a wavy rim's waves,
where a sway takes the middle, groove depth inside the curve, and pattern depth next to it.

**−**, **Fit** and **+** on the drawing change the zoom. The drawing grows with the window.

The sidebar shows:

- **Key numbers**, always in view: volume, size (diameter × height or, with a sway, width × depth ×
  height) and triangle count. **≈** marks estimates, shown while you edit very detailed meshes.
- **Size:** see [below](#size).
- **Effects:** see [below](#effects).
- **Output:** steps around (16–512; more is rounder).

The arrows in the toolbar undo and redo changes, like **Cmd+Z** and **Shift+Cmd+Z** (**Ctrl+Z** and
**Ctrl+Y** on Windows). They go to what they change and say what it was. You can go back up to 200
changes, until you save the profile or open another.

**•••** in the toolbar has **New profile**, **Save as…** and **Help** for the tab you are on.

## 3D Preview tab

Drag to rotate. On the drawing, **Reset view** restores the camera and **From below** looks up at the
base; press it again to go back.

You see a lighter preview while editing, then the exact mesh that will be exported (up to 1.5 million
triangles). The note at the bottom says which one is showing, with its triangle count and file size.

## Size

The **Size** card resizes the part. Click a number to type a new one, in mm.

| Size | Range |
|---|---|
| Width (X), Depth (Y), Height (Z) | 5–1000 mm. The depth can be from a quarter of the width to four times it |

- With **Keep proportions** on, all three change together. Pattern gap, depth and edges, wave height
  and sway distance grow or shrink along, for the effects that are on. Walls, floors and drainage
  holes keep their size.
- With it off, only the size you type changes, and every setting stays.
- A different width and depth make the part **oval**. The Profile tab then shows it from the front, so
  it draws the width.
- An oval's walls are never thinner than you set, but get thicker where the part is longer: at 1.5
  times the length, a 2 mm wall is up to 3 mm. Tiles and creases stretch as well. Drainage holes stay
  round.
- Sizes are those of the shape you draw. Effects such as raised tiles or a sway add to them; the size
  at the top of the sidebar is the finished one.
- Moulds don't do oval parts yet.

## Effects

Effects can be combined. Each has a card in the sidebar: click its **name** to show its controls, and
its **switch** to turn it on or off. One card is open at a time; closed ones show their main setting.
**More settings** has the ones you need less often.

Drag a slider, with **Shift** for changes ten times finer, or use the keyboard: arrows move one step, Page Up / Page Down ten, Home / End go to
the ends. To type a value, click it (`37`, `-45`, `1,5 mm` and `12 %` all work): **Enter** or **Tab**
applies it, **Escape** cancels.

### Hollow

Turns the shape into a pot, cup or vase. Draw only the outside; the inner wall, rim and floor follow.

| Setting | Range |
|---|---|
| Wall | 0.4–10 mm, measured straight through at the thinnest spot |
| Floor | 0.4–20 mm |
| Rim | *Flat* or *Rounded* |
| Inside follows the creases | With a swirl on: grooves inside too, for a lighter wall. Off keeps the inside smooth |

- The top must be open: the curve ends away from the centre line. If you draw the
  inner wall yourself, leave this effect off.
- Where a neck is too narrow for the cavity, the section says at what height, and export is blocked
  until it fits.
- The wall is measured behind tiles and grooves, so they don't thin it.
- Following steep creases needs a thicker wall between them to keep its thickness.

### Wavy rim

Waves around the top edge that fade out down the wall. They dip below the rim you drew, so the part
never gets taller.

| Setting | Range |
|---|---|
| Shape | *Soft* (rolling waves), *Scalloped* (round lobes, sharp notches), *Pointed* (a crown) |
| Waves | 1–32. One soft wave tilts the rim |
| Height | 0.2–40 mm, from the top of a wave to the bottom |
| Reaches down | 5–100% of the part's height. More makes a gentler fade |
| Follow swirl twist | With a swirl on, waves lean with the creases. Off, they go straight down |

- Use as many waves as creases to end every ridge in a peak.
- Waves can be at most half as tall as the distance they fade over. When yours are taller, the
  section shows the height that fits, and that is what you get.
- Floors and drainage holes stay as they are. With **Hollow**, the wall keeps its thickness; a flared
  inner wall you drew yourself can get thinner under the waves.
- The part needs a top edge: a curve that ends in a point on the centre line can't have one, and
  export is blocked.

### Sway

The part leans, bends or corkscrews instead of standing straight. The base stays where it is and the
top stays level. The Profile tab keeps showing the part upright, with a dashed line for its middle.

| Setting | Range |
|---|---|
| Kind | *Lean* (a straight tilt), *Wave* (side to side) or *Corkscrew* |
| Distance | 0.5–100 mm: how far the top moves, how far it bends to each side, or the corkscrew's radius |
| Bends | *Wave* only: 1–10. Two make an S |
| Turns | *Corkscrew* only: −5 to 5. Negative ones wind the other way |
| Direction | 0–360° |

- Nothing leans more than 45°. When the distance would need more, the section shows how far fits,
  and that is what you get. Walls that already flare lean further than that on one side.
- A part that would tip over gets a warning, but can still be exported.
- With **Hollow**, the wall keeps its thickness, so leaning parts use a little more material. An
  inner wall you drew yourself gets thinner as it leans: by about 30% at 45°, or
  a little more where it also flares.
- Drainage holes lean with the part.

### Swirl creases

Creases that run from bottom to top and twist as they climb.

| Setting | Range |
|---|---|
| Shape | *Flutes* (soft ridges), *Facets* (flat faces, sharp edges), *Creases* (sharp V grooves) |
| Creases | 2–64 |
| Twist | −720° to +720°, bottom to top. Strong twists make large files |
| Depth | 0–50% of the local radius, cut inward |
| Twist easing | Linear or Ease in-out |
| Fade bottom / top | 0–50% of the height |

### Surface pattern

Tiles, scales or a weave over the side of the solid.

| Setting | Range |
|---|---|
| Shape | *Diamonds*, *Hexagons*, *Bricks* (staggered rows), *Scales* (overlapping, like a fish) or *Weave* |
| Weave | *Basket* (thin rows bending around upright stakes), *Cloth* (equal strips, one over and one under) or *Diagonal* (the same, slanted) |
| Outset / Inset | Raise or sink the tiles |
| Swap tiles and gaps | Turns the pattern inside out (raised ridges or cut grooves). Not for scales or weaves |
| Tips point up | *Scales* only. Off, they point down like roof tiles |
| Cells around | 3–96 |
| Height ÷ width | 0.25–4 |
| Gap | 0–5 mm. A weave has its own, 0 to begin with, so its strips touch. Not for scales, which overlap |
| Depth | 0–5 mm |
| Edges | *Sharp*, *Bevel*, *Round* (with an edge width), or *Pillow*. Not for scales, which end in one crisp edge, or weaves |
| Rounding | 0–50%. 50% gives round tiles, scales from pointed (0%) to round (50%), and strips from flat (0%) to round like rods (50%) |
| Fade bottom / top | 0–50% of the height |
| Detail | 6–48 mesh samples per cell, or per strip of a weave (default 12) |
| Follow swirl twist | With a swirl on, rotate the pattern with it. Set the swirl's Depth to 0 for twisted tiles without creases |

- Picking a shape sets a **Height ÷ width** that suits it. For planks, choose *Bricks* and raise it to
  about 3.
- Scales stand out most at their tips, by the full depth. The step between rows is half of that.
- A cell of a weave is two strips wide and two rows tall. Even the widest gap leaves a quarter of each
  strip. A gap shows the wall behind; it doesn't cut through it.
- The pattern fades out on flat parts of the curve, such as a flat base.
- Where the curve folds back on itself, the two walls must be further apart than the pattern depth;
  otherwise the editor reports "Pattern too deep".
- Higher **Detail** gives crisper edges and bigger files. The example diamond vase has 88k triangles
  (4.4 MB) at Detail 12, 271k (14 MB) at 24 and 943k (47 MB) at 48.

### Drainage holes

Round holes straight down through the floor of a hollow part, such as a planter.

| Setting | Range |
|---|---|
| Layout | *Centre*, *Ring* or *Centre + ring* |
| Diameter | 1–40 mm, the same for every hole |
| Holes in ring | 3–24 |
| Ring position | 10–95% of the way from the centre to the wall |
| Rotation | 0–360°, turns the ring |
| Chamfer | Bevels each hole's bottom edge by 0.1–5 mm, or off |

- The part needs a flat base and a floor: turn on **Hollow**, or draw a flat inner floor that reaches
  the centre line.
- Holes keep at least 1.2 mm of material to the wall and to each other. When they don't fit, the
  section says why, and export is blocked until they do.
- They stay round with a swirl or pattern on the walls. **View from below** in the 3D tab shows them.

## Mould tab

Makes a mould to cast the part in, for plaster, concrete, wax or resin, instead of printing the part
itself. The tab shows the mould taken apart, what to pour, and the steps. Parts are cast upside down
and filled through their base. Profiles start with the stiff mould; the choice is saved with each one.

| | Stiff, printed | Silicone |
|---|---|---|
| **What it is** | You print the mould itself | You print the part and a box, and pour silicone between them |
| **Pieces** | A base (with a core for hollow parts), and 2 or 4 shells | A base with the part on it, and a box |
| **Good for** | Shapes that pull off sideways | Almost any outside, also Wavy rim and Sway |
| **To keep in mind** | Layer lines show on the cast; use release agent | Large parts take a lot of silicone |

| Setting | Range |
|---|---|
| Thickness (silicone) | 5–30 mm around and above the part |
| Box | *Straight* is one round sleeve. *Follows the part* is two halves to clamp, for less silicone |
| Shells | *Auto* uses 2 pieces, or 4 when they come off more easily |
| Thickness (stiff) | 2–12 mm at the part's widest spot |
| Core taper | 0–5°. The inside of a hollow part widens at least this much towards the rim so the core comes out, which makes straight walls thicker towards the floor |

- **Hollow parts must not narrow towards the rim**, or the core can't come out. Lathe refuses these
  for both kinds. Turn off **Hollow** to cast them solid.
- Every part needs a flat base at least 8 mm wide to pour through.
- **Silicone** has to stretch to let go of a part that is wider than its base. Lathe says how much,
  and when to cut the mould open down one side.
- **Stiff** moulds can't have an outside that hangs over itself, a Wavy rim, a Sway, or an inside
  with twisting creases. When the shells catch slightly, as on diamonds, you get a warning. When they
  hook on by more than 1 mm, export is blocked.
- Clamp the shells at their flanges with binder clips. A ridge and groove line them up. In stiff
  moulds, drainage holes are cast by pins and lose their chamfer.
- Walls under 4 mm are hard to fill.
- Seal the joints, for example with hot glue or clay, and mix 5–10% more than shown.

**Export mould** asks for a name and saves one STL for each piece in a folder with that name. If the
folder already exists, the new one gets a number. The mould's settings are saved with the profile.
Moulds aren't listed under **Recent exports**.

## Saving

Your collection is in `Documents/Lathe`:

```
profiles/<name>.json   one file per saved profile
library.json           the latest 50 exports
```

- The toolbar shows the profile's name; click it to rename. **Edited** means unsaved changes, and
  **Not saved** that it was never saved.
- **Save** writes the profile, renaming its file if you renamed the profile. **Save as…** in the **•••** menu saves
  a copy under a new name. After saving you can't undo earlier changes.
- Leaving the editor with unsaved changes asks whether to save them.
- A damaged `library.json` is kept as `library (damaged).json`, and a new history starts.
- A `part.json` from older versions is copied into `profiles/` the first time.

## Exporting

**Export STL** opens a Save dialog, first in the collection folder and then wherever you last
exported. Each export joins the history with the settings it was made from.

Files are binary STL in millimetres with **Z up**: the editor's y axis becomes Z. Meshes are closed
(every edge shared by exactly two triangles) with outward normals; export refuses anything else.
Exports over 10 million triangles (500 MB) are refused: lower the pattern's Detail or Cells.

## Command line

```sh
lathe                                  # open the app
lathe --dir DIR                        # keep the collection in DIR instead
lathe export vase.json -o vase.stl     # wrote vase.stl: 32768 triangles, 244.5 cm³
lathe mould vase.json -o vase-mould    # one STL for each piece, in the folder vase-mould
```

`lathe` is `/Applications/Lathe.app/Contents/MacOS/lathe` on a Mac, `Lathe.exe` on Windows, and
`./lathe` when built from source. Without `-o`, the STL is written next to the profile with the same
name, and a mould in a folder named after it. `mould` uses the kind and sizes saved in the profile,
and replaces pieces already in the folder.

## Examples

[`examples/`](../examples) has profiles to export from the command line. To open one in the app, copy
it into `Documents/Lathe/profiles`.

| Profile | Shows |
|---|---|
| `vase.json` | The plain vase (`vase.stl` is its export) |
| `vase-flutes.json`, `vase-facets.json`, `vase-creases.json` | Swirl creases |
| `vase-diamonds.json`, `vase-hex.json`, `vase-bricks.json`, `vase-scales.json` | Surface patterns |
| `vase-pillow-swirl.json` | A pattern following a swirl |
| `vase-hollow.json` | The vase, hollowed with a rounded rim |
| `planter.json` | A hollow planter with drainage holes |
| `highball.json` | A hollow glass |
| `bowl-wavy.json` | A ruffled bowl with a wavy rim |
| `vase-sway.json` | A hollow vase bent into an S |
