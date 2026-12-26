# How it works

*(Español: [HOW-IT-WORKS.es.md](HOW-IT-WORKS.es.md))*

What had to change so that the game runs on an Xbox, and why. To build it, read [INSTALL.md](INSTALL.md) instead. The port is a
**work in progress**: this describes version 0.4.0.

## The shape of the problem

Smash4PC is a **static recompilation**: `cafe-recomp` reads the game's program and writes one C++ function per PowerPC
function, and `runtime/` stands in for the Wii U's system — threads, files, sound, controllers — and turns its graphics
library, GX2, into PM4 packets, GPU registers, GLSL, SPIR-V and Vulkan. Nothing is interpreted. So putting it on an Xbox is not
“making the emulator run there”. It is four separate problems:

1. the program has to live in an **App Container**: no desktop functions, no command line, a read-only install folder;
2. an Xbox has **no Vulkan**. Mesa's **Dozen** driver turns it into Direct3D 12, and this game trips over its bugs;
3. the renderer asks Vulkan for things that **this** Direct3D 12 does not have;
4. a console is not a PC: 5 GB for everything, no way to keep compiled shaders, and 16.6 ms per frame.

## What the console says it has

Asked there, with a tiny UWP program, before writing any of this. The GPU calls itself `SraKmd_arden`, with Vulkan 1.2:

| | |
|---|---|
| Swapchain, `dynamic_rendering`, `synchronization2`, timeline semaphores, BC formats | Yes |
| `VK_KHR_buffer_device_address` | **No**, and the renderer required it |
| `VK_EXT_external_memory_host` | **No**: it is announced, and then `OpenExistingHeapFromAddress1` answers `E_INVALIDARG` |
| `descriptor_indexing`, push descriptors, extended dynamic state | **No** |
| `maxStorageBufferRange` | **128 MB** |
| Enhanced barriers | **No**: Dozen takes its old path there, which nobody uses on a PC |

In Developer Mode a console reports Direct3D feature level 11_0 and a Shader Model below 6.6, RDNA2 or not, and Dozen ties the
missing features to those.

**A Series X and a Series S call their GPU the same name.** To tell them apart, which is what the picture's resolution depends
on, the program asks `GetGamingDeviceModelInformation`: `0x2F7A3DFF` is a Series X and draws at 3840×2160; `0x1D27FABB` is a
Series S and draws at 2560×1440; anything else stays at 1920×1080.

## The renderer, without what the console lacks

**No GPU addresses in shaders.** Every shader access to the game's memory goes through three GLSL functions, `gload`,
`gstore` and `kc`, and the descriptor they take already travelled as four numbers. It kept its size and changed its meaning, from
`(address, address, size, stride)` to `(offset, region, size, stride)`, where `region` indexes an array of storage buffers. It
does not need `descriptor_indexing`: the index comes from a uniform, which makes it dynamically uniform, and that is all
Vulkan 1.0 asks for.

**No shared memory.** On a PC the GPU reads the game's memory in place. Here there is a copy, the last 512 MB of the game's
1,024, which is where the textures and the models are; whatever a draw reads outside of it travels with the draw. The next section
is about keeping that copy right.

**No more than 128 MB per buffer.** Each region is split into half-overlapping windows, one buffer each, all over the same
allocation. Whatever the game names always fits whole in one of them. A desktop GPU allows 4 GB and never gives this away;
`TTT2_STORAGE_BUFFER_RANGE=0x8000000` makes it pretend.

**Formats that do not exist.** “Supported” and “can be created” are different questions, and Dozen answers the first: a
console says it has 16-bit depth and then needs zero bytes for an image of it. The port creates a test image of each format at
startup. `R4G4`, `B5G6R5` and `R4G4B4A4` are unpacked to 8 bits per channel when they are uploaded. `R8_SRGB` and `R8G8_SRGB`
fall back to their linear versions, without the gamma curve; nobody has checked yet whether that shows anywhere.

## Keeping the copy of the memory right

A bitmap says which pages, of 256 bytes, are out of date, and they are copied before the draw that reads them. Each of these
rules was a visible bug before it was a rule:

* **Do not believe “everything changed”.** The game invalidates the whole cache once or twice per frame without saying what it
  touched. Taking it literally meant copying 1,759 MB/s; believing only the calls that give a range, 12 MB/s.
* **“I wrote here” is not “read this again”.** `GX2Invalidate` serves for both. The hand of the character selection is computed
  by the GPU into a buffer the game then invalidates so that the next draw sees it. Taking that for a write by the processor
  brought the old data on top, and the hand flickered.
* **The notices apply in the order of the submissions, and the small ones carry their contents.** The game runs a frame and up
  to 49 submissions ahead of whoever draws, and reuses the small blocks of its effects without waiting. Copying “what is there
  now” gave a draw the data of the next one: bright shapes for a single frame, all over the screen. Each notice now waits for its
  turn, and those under 4 KB keep a copy of what was there when they were given. The copies are dropped ten seconds after their
  last use.
* **The renderer writes too.** When it takes an image the GPU drew back to the game's memory, it has to tell the copy as well.

`TTT2_CHECK=1` compares, at every draw, what the shader is about to read with what the game had there when it asked for the draw.
It is slow, and it is what finally found all of these: from 71 wrong reads in a minute of play to none.

## Nothing compiled survives the session

A pipeline is a set of shaders plus its state, turned into the GPU's own code. Direct3D 12 has three ways to keep it from one
session to the next, and in Developer Mode all three fail: `GetCachedBlob` and `CreatePipelineLibrary` with
`DXGI_ERROR_DEVICE_REMOVED`, `ShaderCacheControl` with `E_INVALIDARG`. The game uses about 4,800. Creating them as they came up
meant stops of up to nineteen seconds. So:

* **What can be kept is kept**: the translation of each shader to SPIR-V, and the list of pipelines with the order in which they
  were last used.
* **They are prepared in the background from the moment the game opens**, the last ones used first, with up to four threads below the game's
  own. If a match is dropping frames, one thread.
* **A draw whose pipeline is not ready is skipped**, not waited for, and its pipeline jumps the queue. The exception is a picture
  the game draws once and keeps, such as a Mii's portrait: skipping that one would leave it blank for good.
* **A new scene is not shown half drawn.** After a loading screen, frames with holes in them are held back until they are
  complete, six seconds at most. The longer a scene has been on screen, the more it takes to stop it, so that a stray effect
  never freezes a match.
* **Dozen compiles more than four times faster**: 603 ms per pipeline before, 136 after. Most of it is in how it writes a read
  of memory. A shader that checks its own bounds became hundreds of tiny branches that the console's compiler choked on.

## 5 GB for everything

Without the `expandedResources` capability in its manifest a program gets about 2.6 GB, and this one does not fit; with it,
5 GB. Going over means being closed on the spot, without a message. Textures and render targets that have not been used for
20 seconds are dropped, 3 when memory is short; shader code is read back from disk when a pipeline is created, and dropped; and
the background preparation stops when there is no room left.

`os/heap.cpp` stands in for the Wii U's memory allocator, and used to try the free holes one at a time. A stage with 30,000 of
them took eleven seconds longer to load than the rest. The holes are now indexed by what fits in them, and the answer is still the
same hole, so that nothing the game keeps in memory changes place.

## Sound, Miis and the console's own files

* **Sound.** `os/ax.cpp` mixes 96 voices, 3 ms at a time. The game has to see each voice as the *previous* block left it: the
  Game Boy emulator it carries inside writes its samples right there, and with the up-to-date position it came out chopped. The
  three emulators of the Masterpieces use a mixer, `snd_user`, that Smash4PC had left empty.
* **Miis.** A Mii's head is put together by a library inside the game, from two files of the console's system. It had never
  drawn anything: it could not create its database, the translator did not know the format of its normals, and the portrait it
  leaves in the save file is read by the processor, so the image has to be brought back to the game's memory.
* **Region.** The game asks the console where it is from. The answer used to be Europe, which is not on an American disc, and
  dates came out as 0/0/1986.
* **What does not exist here** answers something the game can live with: no 3DS nearby, a GamePad that is switched on, an empty
  list of forbidden words.

## Inside the App Container

| Problem | What the port does |
|---|---|
| No command line | The dump is looked for in `LocalState\Smash4`, in `game`, `update` and `dlc`. A text file there, `rutas.txt`, takes the same arguments as the PC version instead, one per line: that is how mods are added. `entorno.txt` sets environment variables |
| The install folder is read-only | Saves, cache and log go to `LocalState\Smash4`. `SDL_setenv_unsafe` is not enough to say so: it writes to SDL's table, and `std::getenv` never sees it. It takes `_putenv_s` |
| No `vulkan-1.dll`, and no registry where a loader could find the driver | rpcs3-xbox's `vkshim` loads Dozen from the package and passes every call on to it |
| Dozen imports `user32`, `gdi32` and `shell32` | `src/mesa_sysstubs.c` answers for them, so that they never reach the import table. What is not allowed is the table, not the code |
| The window belongs to one thread | The Vulkan surface is created there, on request |
| The portal does not take files of more than some 256 MB | The game's file system serves `dt00.000`, `dt00.001`… as a single `dt00` |
| The Guide button never reaches the game | LB + RB + View opens the port's menu, and R3 the FPS counter |
| The finished picture can only be copied to the screen, not drawn on it with a shader, as on a PC | The counter and the menu, which that shader used to blend in, go on top afterwards, with one triangle |

## Twelve bugs in Dozen

All in `patches/mesa-dozen-xbox.patch`, over Mesa 26.2.6, and none of them sent upstream yet. Most appear only where the hardware lacks
something that every desktop GPU has, which is why they had survived.

| # | What happened | Why |
|---|---|---|
| 1 | Nothing was ever drawn | `SetViewInstanceMask` was called on hardware without view instancing. The runtime rejects it and the whole command list with it |
| 2 | No swapchain | The Win32 path needs a desktop window. With a UWP window it takes `CreateSwapChainForCoreWindow` |
| 3 | The driver did not start | `dxil.dll` was loaded with `LoadLibrary`, which does not find a packaged file |
| 4 | Black stages | 16-bit types were lowered only if the program had asked for them. A SPIR-V can carry them anyway, the shader is then rejected, and Direct3D 12 runs the draw **with an empty pipeline: it paints nothing and reports nothing** |
| 5 | Missing draws | A pipeline with variants never bound the one it had just built: the return value was thrown away |
| 6 | Missing draws, at random | `vkBeginCommandBuffer` did not forget the previous recording's pipeline, although the command list had |
| 7 | A crash on the first triangle fan | Its emulation, like that of indirect draws, replaces the pipeline with one of its own and does not ask for the real one again |
| 8 | A dark patch, bottom right | With the old barriers, an image in `GENERAL` was drawn to and copied while still in the `COMMON` state, and the copy read it before the last blocks had reached memory |
| 9 | Layers in the wrong state | A transition that does not cover every level of an image skipped every other layer |
| 10 | Depth copied before it was ready | A buffer that had just been written by a copy was read by the next one without anything in between |
| 11 | Garbage in new render targets | Memory taken from a heap starts with whatever it held, compression data included, and has to be discarded first |
| 12 | Imported memory was refused | `vkBindBufferMemory2` prepared the right description and passed the old one |

Besides speed (above), the patch creates the variants of a pipeline along with it, not in the middle of a draw, and only where a
draw can need them.

## Finding out what is wrong

On the console there is no debugger and no command line. One line in `entorno.txt` turns each of these on when the game opens,
and what they say comes back with `py smash4-xbox\tools\consola.py <address> bajar smash.log`:

| Line | What it gives |
|---|---|
| `DZN_DEBUG=d3d12` and `DZN_DUMP_MESSAGES=1` | Everything Direct3D 12's own validator has to say about every command list. **The most useful of all**: a draw can be accepted and paint nothing, and this is then the only place that says why. It went from 147,332 warnings in a session to 1 |
| `DZN_TRACE_DRAWS=500` | The first 500 draws as Direct3D 12 gets them |
| `DZN_PSO_STATS=1` | How many pipelines were created, how long they took and how many of them in the middle of a draw |
| `MESA_TRACE_ERRORS=1` | The file and the line where each Mesa error was born |
| `TTT2_CHECK=1` | The check on the copy of the memory, above |
| `TTT2_TRACE_HOLD=1` | Which scenes were held back, and for how long |
| `TTT2_TRACE_FS=1` | Every file the game opens |
| `TTT2_SUBMIT_EVERY=1` | One submission per draw, so that each warning lands next to the draw that caused it |
| `TTT2_VS_FIJO=<hash>`, `TTT2_PS_FIJO=<hash>` | That vertex shader draws a triangle over the whole screen; that pixel shader paints magenta. The way to know which half of a wrong draw is wrong |

They all slow the game down: measure FPS without them. Some names are in Spanish because the port was written in Spanish.

**On the PC.** Dozen can be built for the desktop too, with `compilar-dozen.ps1 -Escritorio`, and the PC version of the game runs on it
when `VK_DRIVER_FILES` points at the file that script names at the end. The round trip is a minute instead of several, and
these make a PC behave more like a console: `TTT2_NO_EXTERNAL_MEMORY_HOST=1`, `TTT2_STORAGE_BUFFER_RANGE=0x8000000`,
`TTT2_NO_D16=1` and `TTT2_NO_4444=1`. In 0.4.0 that build has only been compiled, not played: what is above was measured on
the consoles.

## Things that look like bugs and are the game's

The title screen is silent, because its tune belongs to a video. A fighter's portrait turns see-through when somebody stands
behind it. Halberd begins in the dark. In Wii Fit Studio the back wall is plain until “GO!”.
