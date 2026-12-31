<p align="center">
  <img src="assets/icon.png" alt="" width="112">
</p>

<h1 align="center">Lathe</h1>

<p align="center">
  Draw a curve, spin it into a solid, and export an STL ready to slice.<br>
  Free and open source, for Mac and Windows.
</p>

<p align="center">
  <a href="https://github.com/Sam23D/lathe/releases/latest"><b>Download</b></a> ·
  <a href="docs/guide.md">Guide</a> ·
  <a href="https://cdn.jsdelivr.net/gh/Sam23D/lathe@main/docs/showcase.mp4">Video</a> ·
  <a href="AGENTS.md">Contributing</a>
</p>

<p align="center">
  <a href="https://cdn.jsdelivr.net/gh/Sam23D/lathe@main/docs/showcase.mp4"><img src="docs/showcase.webp" alt="Lathe's features in turn: draw, spin, hollow, resize, shape the rim, sway, swirl, pattern, weave, drain, cast, collect and export, then the command line" width="800"></a>
</p>

## Features

- **Draw** the outline with Bézier curves, in millimetres, and see the exact solid in 3D.
- **Resize** it in proportion, or only its width, depth or height, for oval parts too.
- **Hollow** it into a pot, cup or vase with an even wall.
- **Shape the rim** with soft, scalloped or pointed waves.
- **Sway** the whole part: lean it, bend it or wind it like a corkscrew.
- **Decorate** it with twisting creases, or raised and sunken diamonds, hexagons, bricks or scales.
- **Weave** its surface like a basket, cloth or lattice.
- **Drain** it with holes through the floor, for planters.
- **Cast** it instead: export a stiff printed mould or a silicone pouring box.
- **Collect** your profiles with 3D thumbnails, and reopen any past export with its settings.
- **Export** watertight STL files, from the app or the command line.

## Install

Download the zip for your system from [Releases](https://github.com/Sam23D/lathe/releases/latest).

| | Needs | Install |
|---|---|---|
| **Mac** | macOS 15+, Apple silicon or Intel | Unzip, then move **Lathe** to Applications |
| **Windows** | 64-bit Windows 10 or 11 | Unzip, then open **Lathe.exe**; keep the files beside it |

The apps aren't signed, so the first launch needs your approval:

- **Mac:** open Lathe and click **Done** in the warning. Within an hour, go to **System Settings →
  Privacy & Security**, scroll to **Security**, and click **Open Anyway**.
- **Windows:** if a warning appears, click **More info**, then **Run anyway**.

## Command line

```sh
lathe export examples/vase.json -o vase.stl            # the part
lathe mould examples/planter.json -o planter-mould     # a mould to cast it in, one STL for each piece
```

`lathe` is `/Applications/Lathe.app/Contents/MacOS/lathe` on a Mac and `Lathe.exe` on Windows. The
[guide](docs/guide.md) covers this and every setting, and [`examples/`](examples) has profiles to try.

## Build from source

Needs [Blood](https://github.com/anomalyco/blood), and on a Mac Clang 16+ with a macOS 14.4+ SDK.
`tools/clang` wraps Homebrew LLVM with the Xcode SDK; you can point `BLOOD_CC` at your own Clang instead.

```sh
export BLOOD_CC=$PWD/tools/clang
blood test
blood build -o lathe
```

## License

[MIT](LICENSE), provided as is. The interface uses [PoraUI](https://github.com/Porabuild/PoraUI)
(Apache 2.0). The downloads also contain parts of Blood, and on Windows Microsoft's C runtime. All
their licences are in the app's `Licenses` folder.
