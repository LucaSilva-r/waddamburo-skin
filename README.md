# Waddamburo skin

Waddamburo's own screens: every movie the standalone frontend shows (song select, entry, results, the gameplay
pieces, transitions, indicators), as loose movie packages. No game data is needed; nothing here comes from one.

The engine, [Waddamburo](https://github.com/LucaSilva-r/Waddamburo-public), includes this repository as its `movies/`
folder (a git submodule) and copies it beside the executable when it builds.

## Layout

```text
<archive folder>/<movie>/     e.g. song_select/song_select/
  movie.json                  frame rate, textures, shapes, texts, sprites, labels, scripts
  textures/*                  PNG or SVG (an SVG is drawn at load: author it at twice the shown size)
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

## Licence

MIT, as the engine.
