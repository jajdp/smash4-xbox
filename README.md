# Super Smash Bros. for Wii U on Xbox — the UWP port

How to take what **Smash4PC** makes out of your own dump of *Super Smash Bros. for Wii U* — a native program, not an
emulator — and run it on an **Xbox Series X or Series S in Developer Mode**, as a package you build and sign yourself.
The game draws with Vulkan, the console only speaks **Direct3D 12**, and Mesa's **Dozen** driver sits in between.

*(Español: [README.es.md](README.es.md))*

> [!WARNING]
> **Work in progress.** This port is still being developed: **expect bugs and performance problems.** What is certain is
> that it runs on the real thing: it has been tested on an **Xbox Series X** and on an **Xbox Series S**. What was
> measured on each, and what is known to be missing, is right below. If something breaks for you,
> [open an issue](../../issues).

## Where it stands

Measured on both consoles on 2026-12-25, with version 0.4.0 of this recipe.

| | Xbox Series X | Xbox Series S |
|---|---|---|
| Picture | 3840×2160 | 2560×1440 |
| A match of four | 57 to 60 FPS | 59 to 60 FPS |
| The 40 stages one after another, music on | 38 minutes, no crashes: 58 FPS, 53 in its slowest 5 %, 51 at worst | 44 minutes, no crashes: 57 FPS, 52 in its slowest 5 %, 47 at worst |
| Eight fighters | 54 to 56 FPS | Not measured |
| Memory, out of the 5 GB the console gives | 4.3 GB at most | 3.6 GB at most |

Each FPS figure is an average over ten seconds of fighting.

The title screen, every menu, matches of up to eight, Smash Tour, the solo modes, custom fighters, trophies, replays, the
sound player and the Masterpieces demos were all opened and played on the Series X. Music, sound effects, saves and the
American version's three languages work.

**What is missing, or not as it should be:**

* **Videos do not play.** Smash4PC does not decode them. The title screen is silent for that reason: its tune belongs to one.
* **No rumble**, and **no network play**: that part of Smash4PC is left out of the console build.
* **The first minutes of every session are the worst.** Developer Mode does not let a program keep its compiled graphics
  pipelines, so the console builds them again each time the game is opened — in the background, for some 9 minutes on a Series X and
  some 10 on a Series S. Meanwhile a stage can take a few seconds longer to come in, or an effect can be missing for an instant.
* **One controller.** Nobody has tried two.
* **The Series S has been tested less than the Series X**: it has been played with a controller and its music heard, but
  not every mode has been gone through there, and nobody has tried eight fighters.
* **The American version only** (`AXFE01`), with update 304.
* What needs the GamePad's touch screen, a 3DS or an amiibo opens, and waits for something that does not exist.

## What this repository is

**The recipe**: two patches, and the scripts that download, build, package and install. There is no dump here, no
recompiled code, no executable, no `.msix` and no libraries ([NOTICE.md](NOTICE.md)).

| Piece | What it is |
|---|---|
| `patches/smash4pc-xbox.patch` | The port itself, over Smash4PC: 6,702 added lines over 60 files |
| `patches/mesa-dozen-xbox.patch` | Twelve Mesa bugs, a faster shader compiler and the diagnostics that found them: 1,028 added lines over 14 files |
| `tools/preparar.ps1` | Downloads everything the recipe needs, in the exact versions it was tested with, and applies the patches |
| `tools/traducir.ps1` | Turns your dump's program into C++, with Smash4PC's own recompiler |
| `tools/compilar-todo.ps1` | Builds everything for the console. It runs four others: `compilar-dependencias`, `compilar-vkshim`, `compilar-dozen` and `compilar-juego` |
| `tools/empaquetar.ps1` | Builds and signs the package |
| `tools/consola.py` | Talks to the console: install, upload the dump, open, close, screenshot, fetch the log |
| `src/`, `cmake/`, `package/` | What stands in for the desktop functions Mesa imports, the CMake files SDL3 comes without, and the package manifest |

The scripts and their messages are in Spanish. The patches, and everything that ends up inside the program, are in English.

## What you need

* **A 64-bit Windows 10 or 11 PC** with some 6 GB free, [Git](https://git-scm.com/downloads/win),
  [Python 3](https://www.python.org/downloads/) and **Visual Studio 2022** (the free Community edition is enough) with the
  components in [the guide](docs/INSTALL.md#1-what-the-pc-needs).
* **Your own dump** of the game, its update 304 and, if you have it, its DLC, unpacked: each one a folder with `code`,
  `content` and `meta` inside.
* **An Xbox Series X or Series S in Developer Mode** with about 12 GB free.

## How it goes

[docs/INSTALL.md](docs/INSTALL.md) is the long version: what each step does, how to tell that it worked and what to do when
it does not. In short:

> **Where to type this:** in **PowerShell** — press the **Windows** key, type `powershell` and press **Enter** — in a
> **normal** window, not “as administrator”.

```powershell
mkdir C:\smash4
cd C:\smash4
git clone https://github.com/jajdp/smash4-xbox
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\preparar.ps1
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\traducir.ps1 -Update 'D:\dumps\smash-update'
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\compilar-todo.ps1
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\empaquetar.ps1 -Version 0.4.0.0

$xbox = '192.0.2.10'     # the address your console shows in Dev Home
py smash4-xbox\tools\consola.py $xbox instalar paquetes\Smash4-Recomp-0.4.0.0.msix
py smash4-xbox\tools\consola.py $xbox volcado --game 'D:\dumps\smash-game' --update 'D:\dumps\smash-update' --dlc 'D:\dumps\smash-dlc'
py smash4-xbox\tools\consola.py $xbox abrir
```

## In the game

The buttons go **by position**, not by letter: the right-hand one is Nintendo's A.

| Xbox controller | Wii U | In the menus |
|---|---|---|
| **B** / **A** | A / B | Accept / back |
| **Y** / **X** | X / Y | |
| **Menu** / **View** | + / − | Start / — |
| **LB** / **RB**, **LT** / **RT** | L / R, ZL / ZR | |

* **Pressing the right stick (R3)** switches the **FPS counter**: on, off, detailed.
* **LB + RB + View** opens the port's own menu: where the counter goes, the language (English, French or Spanish; it
  changes the next time the game is opened) and *Quit game*.

## What was hard about it

[docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md) tells it in full. The short version:

1. **Smash4PC's renderer relied on three things an Xbox does not have**: GPU addresses inside shaders, sharing the game's
   memory with the GPU instead of copying it, and buffers larger than 128 MB. It was rewritten to live without them.
2. **Copying that memory has to happen in the right order.** The game runs a frame ahead of whoever draws and reuses its
   buffers without waiting; copying “what is there now” gave each draw the data of the next one.
3. **Dozen had twelve bugs** that this game, on this console, trips over. None of them raises an error: a draw is accepted
   and paints nothing, or paints garbage.
4. **Nothing compiled survives until the next session**, so the game prepares its pipelines in the background, the ones
   used last first, and holds back a new scene until it is complete instead of showing it half drawn.
5. **5 GB for everything.** What has not been used for a while is dropped, and the picture's resolution is chosen by
   console model: to the graphics driver, a Series X and a Series S have the same name.

## Credits

**Almost none of what makes this work is ours.** This repository is a recipe that glues together other people's work;
without any one of these pieces there would be no port at all.

| What it does | Who made it | License |
|---|---|---|
| [Smash4PC](https://github.com/josiahg2502-glitch/Smash4PC): turns the game into a native program | **JosiahG** | MIT |
| `cafe-recomp` and the Wii U runtime it is built on, from [Golden Fist Launcher](https://github.com/Petexy/Golden-Fist-Launcher), once *Tekken Tag 2 Ultimate Edition* | **Petexy / Linexy** | MIT |
| [Mesa](https://gitlab.freedesktop.org/mesa/mesa) and its Dozen driver: Vulkan on Direct3D 12 | **Microsoft** and the **Mesa** contributors | MIT |
| [rpcs3-xbox](https://github.com/emelin2004/rpcs3-xbox): the first to put Dozen inside an Xbox package. Its Vulkan loader is used as it is, and answering the desktop functions with stand-ins is its idea | **emelin2004** | GPL-2.0 |
| [uwp-dep](https://github.com/worleydl/uwp-dep): SDL3 built for UWP, without which there is no window, no controller and no sound | **Daniel Worley** | Each library its own |
| [SDL](https://github.com/libsdl-org/SDL) | **Sam Lantinga** and contributors | Zlib |
| [shaderc](https://github.com/google/shaderc), [glslang](https://github.com/KhronosGroup/glslang) and [SPIRV-Tools](https://github.com/KhronosGroup/SPIRV-Tools): the shader compiler | **Google**, **Khronos** and contributors | Apache-2.0, and others in glslang |
| [DirectX Shader Compiler](https://github.com/microsoft/DirectXShaderCompiler): its `dxil.dll` signs every shader | **Microsoft** | Microsoft's own terms |
| [llvm-mingw](https://github.com/mstorsjo/llvm-mingw), [CMake](https://cmake.org), [Ninja](https://ninja-build.org), [Meson](https://mesonbuild.com): what builds it all | **Martin Storsjö**, **Kitware** and their contributors | Each its own |
| zlib, zstd, ZArchive, addrlib, stb: smaller libraries inside Smash4PC | Their authors | [NOTICE.md](NOTICE.md) |
| The recipe: the two patches, the scripts and these documents | [jajdp](https://github.com/jajdp) | MIT |

A separate thank you to **Daniel Worley**, whose UWP builds are what so many of the homebrew programs on Xbox stand on.

*Super Smash Bros. for Wii U* was made by **Bandai Namco Studios** and **Sora Ltd.** for **Nintendo**. Bring your own copy.
This is an unofficial project, with no ties to any of them or to Microsoft: see [NOTICE.md](NOTICE.md).
