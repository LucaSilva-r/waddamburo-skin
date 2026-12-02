# Waddamburo skin

Waddamburo's own screens: every movie the standalone frontend shows (song select, entry, results, the gameplay
pieces, transitions, indicators), as loose movie packages. No game data is needed; nothing here comes from one.

The engine, [Waddamburo](https://github.com/LucaSilva-r/Waddamburo-public), includes this repository as its `movies/`
folder (a git submodule) and copies it beside the executable when it builds.

Players can create an editable copy in the F7 editor. See the [skin author guide](https://github.com/LucaSilva-r/Waddamburo-public/blob/staging/skins/starter/README.md).

## Layout

```text
<archive folder>/<movie>/     e.g. song_select/song_select/
  movie.json                  frame rate, textures, shapes, texts, sprites, labels, scripts
  textures/*                  PNG or SVG (the game draws an SVG for the size each shape shows it at, on that screen)
  scripts/*.as                ActionScript 2
```

The format, the script compiler and the movie editor are described in the engine's
`docs/development/free-movies.md` and `docs/development/movie-editor.md`. What a movie can read from the engine and
ask of it (`Wd.get`, `Wd.on`, `Wd.request`) is listed in the engine's `src/Waddamburo.Lumen/Provider/WdNames.cs`.

## Trying a change

- Put a package under `USRDIR/waddamburo/movies/<archive folder>/<movie>/` of an install: it wins over the one
  shipped with the engine, so a release build is enough to try it.
- Or, in an engine checkout, edit `movies/` here and rebuild (the build copies it).
- `Waddamburo.App --package=<folder>` opens one package in the viewer and reloads it on save.

## Checking a skin

`Waddamburo.App --lint-skin=<folder>` lists what the game would trip on (scenes.json, packages, missing textures,
scripts that do not compile, names the engine does not give) and exits 1 on an error; this repository runs it on
every push. The skin editor (`Waddamburo.App --skin`, or F7 in the game) shows the same list in its Problems tab.

## Licence

MIT, as the engine.

`indicator/player_name/textures/` holds four [Lucide](https://github.com/lucide-icons/lucide/tree/03eae6069edfc373673bd05d723491f05ba936e3/icons)
icons (`eye-off`, `arrow-left-right`, `shuffle`, `target`; stroke colour set to white, size 64), ISC License,
copyright (c) 2026 Lucide Icons and Contributors (inherited Feather icons: MIT, copyright (c) 2013-present Cole Bemis).
