This is a Blood package (`package.blood` + `.blood` files).
Run `blood guide` for syntax/laws, `blood guide std` for typed stdlib signatures, and `blood guide list` for all topics.
Run `blood check` and `blood test` after edits (both auto-sync disk).

Building and testing need `export BLOOD_CC=$PWD/tools/clang` on Macs with an older system Clang.
Before committing, run `blood check`, `blood lint`, `blood test` and `tools/check-layers`.

## Layout

```
src/
  main.blood    start-up and the command line
  geometry/     the profile, its effects, meshes, moulds and STL output
  render/       3D drawing and colours
  storage/      files on disk: profiles and export history
  app/          what the app does: state, messages, settings, Home
  ui/           what the window looks like
native/         file access and system dialogs: files.c and appkit.m (macOS), windows.c
examples/       profiles to try
docs/           the guide and the showcase video
assets/         the app icon, drawn by tools/make-icon.swift, and the licences of included code
tools/          the Clang wrapper, layer check, release build, icon and showcase video
```

## Layers

Everything is in one namespace, `lathe`. The folders of `src/` are layers, and code may only use
the layers below its own:

    main -> ui -> app -> render, storage -> geometry

- `geometry/` is pure: no files, no window, no `Msg` or `Editor`.
- `render/` and `storage/` don't use each other.
- `app/` decides what happens. `on` (`app/update.blood`) stays pure: it leaves file work in
  `Editor.pending`, and `app/jobs.blood` does it afterwards.
- `ui/` only draws the state and sends messages.

`tools/check-layers` asks the compiler for the real references and lists any that point upwards.
A new folder needs a line in its `MAY_USE` table. Tests may use anything.

Each file starts with a `///` line saying what it is for. Tests for `x.blood` go in
`x_tests.blood` beside it; helpers used by several test files go in `src/support_tests.blood`.
A `priv fn Type.method` is only visible in its own file; a `priv fn` is visible everywhere here.

## macOS and Windows

- A function in `native/` needs both versions, and its name in `symbols` in `package.blood`.
- Paths have forward slashes everywhere in Blood code. `native/windows.c` converts them both ways,
  and `app_path` converts what the user types.
- Names and window differences go in `app/platform.blood`, not in `if`s around the app.
- The release workflow tests both. Without a Windows PC, push a branch and run it from there; the
  `windows-pictures` download shows the app as it looked.

## Releasing


1. Set `version` in `package.blood`, commit and push.
2. Tag that commit with the same version and push the tag: `git tag v1.2.0 && git push origin v1.2.0`.

`.github/workflows/release.yml` then checks, tests, builds and publishes the release. A tag that
doesn't match `package.blood` fails; one like `v1.2.0-beta` becomes a pre-release. For a trial run
that publishes nothing, use **Run workflow** on the Actions page, or `tools/make-release` locally
(`tools/make-release.ps1` on Windows). Both write to `dist/`.

`toolchain` in `package.blood` pins the compiler, for the workflow too. After changing it with
`blood toolchain use X.Y.Z`, run `blood pkg update`.

## Documentation

`README.md` is the short introduction; every setting and its range belongs in `docs/guide.md`.

`tools/showcase/make-video` remakes the video from the real app, with
[Bloodshot](https://github.com/anomalyco/bloodshot). It keeps every finished shot in `dist/showcase`
and renders only those whose code, parts or pictures changed; `list` says which, `all` redoes them.

- `make-assets.py` exports the parts and takes the window pictures.
- `film/<shot>.blood` is one shot, and `film/look.blood` what they share. Changing that renders them all.
- A new shot needs its file, a line in `SHOTS` in `make-video`, and two in `film/main.blood`.

Lathe's own build leaves these files out (`unloaded` in `package.blood`).

## Screens

- Every screen needs its loading, empty, error, overflow and normal state. `ui/states_tests.blood`
  checks them.
- A problem is said once, where it is, with a button that helps (`app/trouble.blood`).
- Text whose length isn't known goes in `one_line`, which cuts it off with "…".
- Gold is for what is selected and the one main button.
- Positions on the drawing are for the smallest window; `Area` (`ui/stage.blood`) converts them.

## Controls

Buttons, tabs, switches, dialogs, tooltips, alerts and icons are
[PoraUI](https://github.com/Porabuild/PoraUI)'s, pinned to a tag in `package.blood`. Use them through
`ui/pora.blood`, which sets Lathe's colours and sizes. After changing the tag, run `blood pkg lock`
and copy its `LICENSE` and `NOTICE` to `assets/licenses/`, which the releases include.

Ours, on purpose:

- **Sliders** (`ui/controls.blood`): PoraUI's can't be dragged finely with Shift, or say when a drag
  starts and ends, which undo needs.
- **Popup menus** (`ui/overlay.blood`): PoraUI's belong to a button; these open at the pointer.
- **Number boxes**, the drawing and the 3D view.

A PoraUI button's clickable part is its child `action`: tests find it with `act(id)`.

## Ovals

A part is worked out round, as wide as its narrow side, and `MeshPlan.build` then stretches the mesh
along x or y (`Profile.stretch`, never below 1). So distances only grow, and walls stay thick enough.
The sway comes after that. Anything that must keep its shape, like a hole, is squeezed beforehand.

## Adding an effect

1. **Shape:** add `geometry/effects/<name>.blood` with a settings struct (`enabled`, `clamped`,
   `active`), and a field for it on `Profile`, defaulting to off so older files still load.
2. **Mesh:** use it in `geometry/mesh/plan.blood` (rings, columns, triangle count) and
   `geometry/mesh/revolve.blood` (vertices). The plan's triangle count must match the mesh.
3. **Settings:** add its sliders to `Num` and `NUMS` in `app/settings.blood`, and the effect to `Section`,
   `SECTIONS`, `Section.name`, `Section.brief` and `Num.section` in `app/sections.blood`. Choices that aren't numbers need a
   message in `app/messages.blood`, handled in `app/update.blood`, and a name for undo in
   `choice_change` (`app/history.blood`). Add both to `edits` in `history_tests.blood`.
   A setting in mm that is decoration, not strength, also goes in `with_decoration`
   (`geometry/size.blood`).
4. **Sidebar:** add its controls to `ui/effect_controls.blood`. They must fit without scrolling in
   the smallest window: put rarely used ones in `more_controls`. If it can stop the part from being
   made, say which section to open in `Problem.section` (`app/trouble.blood`).
5. **Tests:** every combination with the other effects must give a closed mesh facing outwards.
6. **Guide:** add its settings and limits to `docs/guide.md`.
