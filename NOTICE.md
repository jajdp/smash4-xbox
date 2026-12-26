# Notice

*(Español: [NOTICE.es.md](NOTICE.es.md))*

## Not affiliated

This is an unofficial, noncommercial fan project. It is **not affiliated with, endorsed by or connected to Nintendo or Microsoft**,
nor to the authors of Smash4PC, nor to the Mesa project. *Super Smash Bros. for Wii U*, *Xbox* and all related names and marks are the
property of their respective owners, and are used here only to say what this works with.

Nothing here is for sale, and nothing here is monetized.

## What this repository does not distribute

No Wii U title, no update, no DLC, no dump. No game data of any kind. No recompiled C++: Smash4PC turns the game's PowerPC code into source
files, and those files **are** the game. No executable, no `.msix`, no saves.

No package tiles either: `package/Assets/` is empty on purpose, and packaging draws plain placeholders ([docs/ASSETS.md](docs/ASSETS.md)).

**And none of the libraries or tools.** `tools/preparar.ps1` downloads each one from its own project, on your PC, and checks that it is the
expected one.

**There are no screenshots of the game here.** A screenshot of this running would be mostly Nintendo's artwork.

## What it does contain of other people's work, and under what permission

Measured file by file before publishing.

| Tree | What is here | Its license | Why that is allowed |
|---|---|---|---|
| [Smash4PC](https://github.com/josiahg2502-glitch/Smash4PC) | `patches/smash4pc-xbox.patch`: 6,702 added lines over 60 files | **MIT**, © 2026 Petexy / Linexy (its `LICENSE`) | MIT permits modified versions as long as its notice travels with them. `LICENSE` here carries it |
| [Mesa](https://gitlab.freedesktop.org/mesa/mesa) | `patches/mesa-dozen-xbox.patch`: 1,028 added lines over 14 files | **MIT**: © Microsoft Corporation (`src/microsoft/*`), © Intel Corporation (`src/vulkan/*`, `src/compiler/nir/*`), © 2018 Alyssa Rosenzweig (`dxil_nir_algebraic.py`, with Microsoft). `dxil_validator.cpp` has no header of its own, and Mesa's general license, MIT, applies | Same reason. Mesa is a collection of components under different licenses; these are MIT |
| This port | `tools/`, `src/`, `cmake/`, `docs/`, `package/` | **MIT**, © 2026 jajdp | New work |

`src/mesa_sysstubs.c` and `src/mesa_uwp_compat.h` are written here, not copied. The *idea* of answering Mesa's desktop-only imports with
stand-ins, so that `user32`, `gdi32` and `shell32` never enter the import table, comes from
[`emelin2004/rpcs3-xbox`](https://github.com/emelin2004/rpcs3-xbox), which did it first, for RPCS3 on Xbox.

## What the recipe downloads to your PC

| | Where from | License |
|---|---|---|
| **Smash4PC** | [`josiahg2502-glitch/Smash4PC`](https://github.com/josiahg2502-glitch/Smash4PC) | MIT |
| **Mesa** 26.2.6 (the Dozen driver) | [mesa/mesa](https://gitlab.freedesktop.org/mesa/mesa) | MIT |
| **`vkshim`** (the Vulkan loader) | [`emelin2004/rpcs3-xbox`](https://github.com/emelin2004/rpcs3-xbox) | **GPL-2.0** |
| **SDL3 for UWP** | [`worleydl/uwp-dep`](https://github.com/worleydl/uwp-dep) | Zlib, © Sam Lantinga, and © Daniel Worley for its UWP part |
| **`dxil.dll`** | [Microsoft's DirectX Shader Compiler](https://github.com/microsoft/DirectXShaderCompiler/releases), 1.8.2502 | Microsoft's own terms |
| **`stb_image.h`, `stb_truetype.h`** | [`nothings/stb`](https://github.com/nothings/stb) | MIT or public domain |
| llvm-mingw 20260616 | [`mstorsjo/llvm-mingw`](https://github.com/mstorsjo/llvm-mingw) | Apache-2.0 with LLVM exceptions, and others for its libraries |
| CMake 4.3.3, Ninja 1.13.2, Meson | Their projects | BSD-3-Clause, Apache-2.0, Apache-2.0 |

And Smash4PC brings its own: shaderc and SPIRV-Tools (Apache-2.0), glslang (several, BSD-style for the most part), SPIRV-Headers and
Vulkan-Headers (Khronos, MIT and Apache-2.0), SDL and zlib (Zlib), zstd (BSD or GPL-2.0), ZArchive (MIT-0, by Exzap), addrlib (MIT, AMD) and
cemu_nex (MPL-2.0, from the Cemu project; no file of it is modified here, and network play is left out of the console build).

⚠ **The package you build is for you.** It has your game inside, translated, and also a piece under the GPL-2.0, the loader. Neither
this recipe nor the licenses above give anyone the right to hand it out.

## Your dump is yours

Everything here starts from a dump **you** make of **your own** copy of the game. Nothing in this repository will produce a playable build
without it, and nothing here helps you obtain one.
