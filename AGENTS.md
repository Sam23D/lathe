This is a Blood package (`package.blood` + `.blood` files).
Run `blood guide` for syntax/laws, `blood guide std` for typed stdlib signatures, and `blood guide list` for all topics.
Run `blood check` and `blood test` after edits (both auto-sync disk).

Building and testing need `export BLOOD_CC=$PWD/tools/clang` on Macs with an older system Clang.
Before committing, run `blood check`, `blood lint`, `blood test` and `tools/check-layers`.

## Layout

```
src/
  main.blood    start-up and the command line
  geometry/     the profile, its effects, meshes and STL output
  render/       3D drawing and colours
  storage/      files on disk: profiles and export history
  app/          what the app does: state, messages, settings, Home
  ui/           what the window looks like
native/         C and Objective-C: file access and macOS dialogs
examples/       profiles and pictures
assets/         the app icon, drawn by tools/make-icon.swift
tools/          the Clang wrapper, layer check, release build and icon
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

## Releasing

1. Set `version` in `package.blood`, commit and push.
2. Tag that commit with the same version and push the tag: `git tag v1.2.0 && git push origin v1.2.0`.

`.github/workflows/release.yml` then checks, tests, builds and publishes the release. A tag that
doesn't match `package.blood` fails; one like `v1.2.0-beta` becomes a pre-release. For a trial run
that publishes nothing, use **Run workflow** on the Actions page, or `tools/make-release` locally
(it writes to `dist/`).

`toolchain` in `package.blood` pins the compiler, for the workflow too. After changing it with
`blood toolchain use X.Y.Z`, run `blood pkg update`.

## Adding an effect

1. **Shape:** add `geometry/effects/<name>.blood` with a settings struct (`enabled`, `clamped`,
   `active`), and a field for it on `Profile`, defaulting to off so older files still load.
2. **Mesh:** use it in `geometry/mesh/plan.blood` (rings, columns, triangle count) and
   `geometry/mesh/revolve.blood` (vertices). The plan's triangle count must match the mesh.
3. **Settings:** add its sliders to `Num` in `app/settings.blood`, and the effect to `Section`,
   `Sections` and `Num.section` in `app/sections.blood`. Choices that aren't numbers need a
   message in `app/messages.blood`, handled in `app/update.blood`.
4. **Sidebar:** add its controls to `ui/effect_controls.blood` and its label to the cards in
   `ui/home_page.blood`.
5. **Tests:** every combination with the other effects must give a closed mesh facing outwards.
