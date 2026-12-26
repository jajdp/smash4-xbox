# Aviso

*(English: [NOTICE.md](NOTICE.md))*

## Sin relación con nadie

Es un proyecto de aficionado, no comercial y no oficial. **No tiene relación con Nintendo ni con Microsoft**, ni con los autores de
Smash4PC, ni con el proyecto Mesa, ni cuenta con su respaldo. *Super Smash Bros. for Wii U*, *Xbox* y los demás nombres y marcas son de sus
dueños, y aquí se nombran solo para decir con qué funciona esto.

No se vende nada ni se monetiza nada.

## Lo que este repositorio no distribuye

Ni el juego, ni la actualización, ni el DLC, ni ningún volcado. Ningún dato del juego. Ni el C++ recompilado: Smash4PC convierte el código
PowerPC del juego en archivos fuente, y esos archivos **son** el juego. Ni el ejecutable, ni el `.msix`, ni partidas guardadas.

Tampoco los mosaicos del paquete: `package/Assets/` está vacía a propósito, y al empaquetar se dibujan unos provisionales
([docs/ASSETS.es.md](docs/ASSETS.es.md)).

**Ni ninguna de las bibliotecas o herramientas.** `tools/preparar.ps1` baja cada una de su propio proyecto, en tu PC, y comprueba que sea la
que tiene que ser.

**No hay capturas del juego.** Una captura de esto funcionando sería, sobre todo, arte de Nintendo.

## Lo que sí lleva de otros, y con qué permiso

Medido archivo por archivo antes de publicar.

| Árbol | Qué hay aquí | Su licencia | Por qué se puede |
|---|---|---|---|
| [Smash4PC](https://github.com/josiahg2502-glitch/Smash4PC) | `patches/smash4pc-xbox.patch`: 6.702 líneas añadidas en 60 archivos | **MIT**, © 2026 Petexy / Linexy (su `LICENSE`) | La MIT permite versiones modificadas mientras su aviso viaje con ellas. El `LICENSE` de aquí lo lleva |
| [Mesa](https://gitlab.freedesktop.org/mesa/mesa) | `patches/mesa-dozen-xbox.patch`: 1.028 líneas añadidas en 14 archivos | **MIT**: © Microsoft Corporation (`src/microsoft/*`), © Intel Corporation (`src/vulkan/*`, `src/compiler/nir/*`), © 2018 Alyssa Rosenzweig (`dxil_nir_algebraic.py`, con Microsoft). `dxil_validator.cpp` no lleva cabecera propia, y le vale la licencia general de Mesa, MIT | Lo mismo. Mesa es un conjunto de componentes con licencias distintas; estos son MIT |
| Este port | `tools/`, `src/`, `cmake/`, `docs/`, `package/` | **MIT**, © 2026 jajdp | Obra nueva |

`src/mesa_sysstubs.c` y `src/mesa_uwp_compat.h` están escritos aquí, no copiados. La *idea* de contestar con sustitutos a lo que Mesa importa
del escritorio, para que `user32`, `gdi32` y `shell32` no entren nunca en la tabla de importaciones, viene de
[`emelin2004/rpcs3-xbox`](https://github.com/emelin2004/rpcs3-xbox), que lo hizo primero, para RPCS3 en Xbox.

## Lo que la receta baja a tu PC

| | De dónde | Licencia |
|---|---|---|
| **Smash4PC** | [`josiahg2502-glitch/Smash4PC`](https://github.com/josiahg2502-glitch/Smash4PC) | MIT |
| **Mesa** 26.2.6 (el controlador Dozen) | [mesa/mesa](https://gitlab.freedesktop.org/mesa/mesa) | MIT |
| **`vkshim`** (el cargador de Vulkan) | [`emelin2004/rpcs3-xbox`](https://github.com/emelin2004/rpcs3-xbox) | **GPL-2.0** |
| **SDL3 para UWP** | [`worleydl/uwp-dep`](https://github.com/worleydl/uwp-dep) | Zlib, © Sam Lantinga, y © Daniel Worley por su parte de UWP |
| **`dxil.dll`** | [El DirectX Shader Compiler de Microsoft](https://github.com/microsoft/DirectXShaderCompiler/releases), 1.8.2502 | Términos de Microsoft |
| **`stb_image.h`, `stb_truetype.h`** | [`nothings/stb`](https://github.com/nothings/stb) | MIT o dominio público |
| llvm-mingw 20260616 | [`mstorsjo/llvm-mingw`](https://github.com/mstorsjo/llvm-mingw) | Apache-2.0 con las excepciones de LLVM, y otras para sus bibliotecas |
| CMake 4.3.3, Ninja 1.13.2, Meson | Sus proyectos | BSD-3-Clause, Apache-2.0, Apache-2.0 |

Y Smash4PC trae las suyas: shaderc y SPIRV-Tools (Apache-2.0), glslang (varias, casi todas de estilo BSD), SPIRV-Headers y Vulkan-Headers
(Khronos, MIT y Apache-2.0), SDL y zlib (Zlib), zstd (BSD o GPL-2.0), ZArchive (MIT-0, de Exzap), addrlib (MIT, de AMD) y cemu_nex (MPL-2.0,
del proyecto Cemu; aquí no se modifica ninguno de sus archivos, y el juego en red queda fuera de la compilación de consola).

⚠ **El paquete que construyes es para ti.** Lleva dentro tu juego, traducido, y también una pieza con licencia GPL-2.0, el cargador. Ni esta
receta ni las licencias de arriba le dan a nadie derecho a repartirlo.

## Tu volcado es tuyo

Todo esto arranca de un volcado que haces **tú** de **tu** copia del juego. Nada de este repositorio produce algo jugable sin él, y nada de
aquí ayuda a conseguirlo.
