# The package tiles

*(Español: [ASSETS.es.md](ASSETS.es.md))*

`package/Assets/` is empty on purpose: a tile for this would be the game's own artwork, which is Nintendo's. You do not have to do
anything about it: packaging draws a plain placeholder for each one that is missing, a **4** on a dark background, and the game
installs and starts with those.

To use your own, put them in `package/Assets/` with these names and sizes, and package again with a higher version. The names on the right
of an “and” are optional.

| File | Size | Where it shows |
|---|---|---|
| `Square44x44Logo.png` and `Square44x44Logo.scale-200.png` | 88×88 | The small icon |
| `Square44x44Logo.targetsize-24_altform-unplated.png` | 24×24 | Lists, with no plate behind it |
| `Square150x150Logo.png` and `Square150x150Logo.scale-200.png` | 300×300 | The medium tile |
| `Wide310x150Logo.png` and `Wide310x150Logo.scale-200.png` | 620×300 | The wide tile |
| `SplashScreen.png` and `SplashScreen.scale-200.png` | 1240×600 | While it loads |
| `StoreLogo.png` | 50×50 | Listings |
| `StoreLogo.scale-200.png` | 100×100 | The same, scaled |

All of them PNG. Two things to know:

* **Keep each one under 200 KB.** They are icons, and Windows' packaging tools slow down badly with large ones.
* **Strip the metadata.** A PNG exported from an editor can carry your user name, your machine or the full path of the source file, and
  all of that travels inside the package.
