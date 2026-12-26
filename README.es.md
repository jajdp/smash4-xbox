# Super Smash Bros. for Wii U en Xbox — el port UWP

Cómo coger lo que **Smash4PC** saca de tu propio volcado de *Super Smash Bros. for Wii U* —un programa nativo, no un
emulador— y jugarlo en una **Xbox Series X o Series S en modo desarrollador**, como un paquete que construyes y firmas tú.
El juego dibuja con Vulkan, la consola solo entiende **Direct3D 12**, y en medio va **Dozen**, el controlador de Mesa.

*(English: [README.md](README.md))*

> [!WARNING]
> **Sigue en desarrollo (*work in progress*).** Este port aún no está terminado: **puede haber fallos y problemas de
> rendimiento.** Lo que sí es seguro es que corre en la consola de verdad: está probado en una **Xbox Series X** y en una
> **Xbox Series S**. Lo que se midió en cada una, y lo que se sabe que falta, está justo debajo. Si algo te falla,
> [abre un issue](../../issues).

## En qué punto está

Medido en las dos consolas el 2026-12-25, con la versión 0.4.0 de esta receta.

| | Xbox Series X | Xbox Series S |
|---|---|---|
| Imagen | 3840×2160 | 2560×1440 |
| Un combate de cuatro | De 57 a 60 FPS | De 59 a 60 FPS |
| Los 40 escenarios seguidos, con música | 38 minutos sin cerrarse: 58 FPS, 53 en su 5 % más lento y 51 en el peor momento | 44 minutos sin cerrarse: 57 FPS, 52 en su 5 % más lento y 47 en el peor momento |
| Ocho luchadores | De 54 a 56 FPS | Sin medir |
| Memoria, de los 5 GB que da la consola | 4,3 GB como mucho | 3,6 GB como mucho |

Cada cifra de FPS es la media de diez segundos de combate.

En la Series X se abrieron y se jugaron la pantalla de título, todos los menús, los combates de hasta ocho, Mundo Smash, los
modos individuales, los luchadores personalizados, los trofeos, las repeticiones, la fonoteca y las demos de los Clásicos.
Funcionan la música, los efectos, las partidas guardadas y los tres idiomas de la versión americana.

**Lo que falta, o no va como debería:**

* **Los vídeos no se ven.** Smash4PC no los descodifica. Por eso la pantalla de título está en silencio: su melodía es de uno.
* **El mando no vibra**, y **no hay juego en red**: esa parte de Smash4PC se queda fuera al compilar para la consola.
* **Los primeros minutos de cada sesión son los peores.** El modo desarrollador no deja que un programa guarde los gráficos ya
  compilados, así que la consola los vuelve a preparar cada vez que se abre el juego: por detrás, durante unos 9 minutos en una
  Series X y unos 10 en una Series S. Mientras tanto, un escenario puede tardar unos segundos más en entrar, o faltar un
  efecto un instante.
* **Un solo mando.** Nadie lo ha probado con dos.
* **La Series S está menos probada que la Series X**: se ha jugado con el mando en la mano y se oye la música, pero allí
  no se han recorrido todos los modos ni se ha probado con ocho luchadores.
* **Solo la versión americana** (`AXFE01`), con la actualización 304.
* Lo que necesita la pantalla táctil del GamePad, una 3DS o un amiibo se abre, y se queda esperando algo que no existe.

## Qué es este repositorio

**La receta**: dos parches, y los guiones que descargan, compilan, empaquetan e instalan. Aquí no hay volcado, ni código
recompilado, ni ejecutable, ni `.msix`, ni bibliotecas ([NOTICE.es.md](NOTICE.es.md)).

| Pieza | Qué es |
|---|---|
| `patches/smash4pc-xbox.patch` | El port en sí, sobre Smash4PC: 6.702 líneas añadidas en 60 archivos |
| `patches/mesa-dozen-xbox.patch` | Doce fallos de Mesa, un compilador de sombreadores más rápido y los diagnósticos que los encontraron: 1.028 líneas añadidas en 14 archivos |
| `tools/preparar.ps1` | Baja todo lo que la receta necesita, en las versiones exactas con las que está probada, y aplica los parches |
| `tools/traducir.ps1` | Convierte el programa de tu volcado en C++, con el recompilador del propio Smash4PC |
| `tools/compilar-todo.ps1` | Compila todo para la consola. Llama a otros cuatro: `compilar-dependencias`, `compilar-vkshim`, `compilar-dozen` y `compilar-juego` |
| `tools/empaquetar.ps1` | Arma y firma el paquete |
| `tools/consola.py` | Habla con la consola: instalar, subir el volcado, abrir, cerrar, capturar la pantalla, bajar el registro |
| `src/`, `cmake/`, `package/` | Lo que hace de las funciones de escritorio que Mesa importa, los archivos de CMake que a SDL3 le faltan y el manifiesto del paquete |

Los guiones y sus mensajes están en español. Los parches, y todo lo que acaba dentro del programa, en inglés.

## Lo que necesitas

* **Un PC con Windows 10 u 11 de 64 bits** y unos 6 GB libres, [Git](https://git-scm.com/downloads/win),
  [Python 3](https://www.python.org/downloads/) y **Visual Studio 2022** (basta la edición Community, que es gratis) con los
  componentes que dice [la guía](docs/INSTALL.es.md#1-lo-que-hace-falta-en-el-pc).
* **Tu propio volcado** del juego, de su actualización 304 y, si lo tienes, de su DLC, descomprimido: cada uno, una carpeta con
  `code`, `content` y `meta` dentro.
* **Una Xbox Series X o Series S en modo desarrollador** con unos 12 GB libres.

## Cómo va

[docs/INSTALL.es.md](docs/INSTALL.es.md) es la versión larga: qué hace cada paso, cómo saber si ha salido bien y qué hacer si
no. En corto:

> **Dónde se escribe:** en **PowerShell** —pulsa la tecla **Windows**, escribe `powershell` y pulsa **Enter**—, en una ventana
> **normal**, no «como administrador».

```powershell
mkdir C:\smash4
cd C:\smash4
git clone https://github.com/jajdp/smash4-xbox
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\preparar.ps1
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\traducir.ps1 -Update 'D:\dumps\smash-update'
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\compilar-todo.ps1
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\empaquetar.ps1 -Version 0.4.0.0

$xbox = '192.0.2.10'     # la dirección que tu consola enseña en Dev Home
py smash4-xbox\tools\consola.py $xbox instalar paquetes\Smash4-Recomp-0.4.0.0.msix
py smash4-xbox\tools\consola.py $xbox volcado --game 'D:\dumps\smash-game' --update 'D:\dumps\smash-update' --dlc 'D:\dumps\smash-dlc'
py smash4-xbox\tools\consola.py $xbox abrir
```

## En el juego

Los botones van **por posición**, no por letra: el de la derecha es la A de Nintendo.

| Mando de Xbox | Wii U | En los menús |
|---|---|---|
| **B** / **A** | A / B | Aceptar / volver |
| **Y** / **X** | X / Y | |
| **Menu** / **View** | + / − | Empezar / — |
| **LB** / **RB**, **LT** / **RT** | L / R, ZL / ZR | |

* **Apretar el stick derecho (R3)** cambia el **contador de FPS**: encendido, apagado, detallado.
* **LB + RB + View** abre el menú del port: dónde va el contador, el idioma (inglés, francés o español; cambia la próxima vez
  que se abre el juego) y *Quit game*, que lo cierra.

## Qué tenía de difícil

[docs/HOW-IT-WORKS.es.md](docs/HOW-IT-WORKS.es.md) lo cuenta entero. En corto:

1. **El renderizador de Smash4PC contaba con tres cosas que una Xbox no tiene**: direcciones de la gráfica dentro de los
   sombreadores, compartir con ella la memoria del juego en vez de copiarla, y búferes de más de 128 MB. Se reescribió para
   vivir sin ellas.
2. **Copiar esa memoria tiene que hacerse en orden.** El juego va un fotograma por delante de quien dibuja y reutiliza sus
   búferes sin esperar; copiar «lo que hay ahora» le daba a cada dibujo los datos del siguiente.
3. **Dozen tenía doce fallos** con los que este juego, en esta consola, tropieza. Ninguno da error: el dibujo se acepta y no
   pinta nada, o pinta basura.
4. **Nada de lo compilado sobrevive a la sesión siguiente**, así que el juego prepara sus gráficos por detrás, primero los
   últimos que se usaron, y retiene una escena nueva hasta que está completa en vez de enseñarla a medias.
5. **5 GB para todo.** Lo que lleva un rato sin usarse se suelta, y la resolución se elige por el modelo de consola: para el
   controlador gráfico, una Series X y una Series S se llaman igual.

## Créditos

**Casi nada de lo que hace que esto funcione es nuestro.** Este repositorio es una receta que junta el trabajo de otros; sin
una sola de estas piezas no habría port.

| Qué hace | Quién lo hizo | Licencia |
|---|---|---|
| [Smash4PC](https://github.com/josiahg2502-glitch/Smash4PC): convierte el juego en un programa nativo | **JosiahG** | MIT |
| `cafe-recomp` y el entorno de Wii U sobre el que está hecho, de [Golden Fist Launcher](https://github.com/Petexy/Golden-Fist-Launcher), antes *Tekken Tag 2 Ultimate Edition* | **Petexy / Linexy** | MIT |
| [Mesa](https://gitlab.freedesktop.org/mesa/mesa) y su controlador Dozen: Vulkan sobre Direct3D 12 | **Microsoft** y los colaboradores de **Mesa** | MIT |
| [rpcs3-xbox](https://github.com/emelin2004/rpcs3-xbox): el primero que metió Dozen en un paquete de Xbox. Su cargador de Vulkan se usa tal cual, y contestar con sustitutos a las funciones de escritorio es idea suya | **emelin2004** | GPL-2.0 |
| [uwp-dep](https://github.com/worleydl/uwp-dep): SDL3 hecho para UWP, sin el que no hay ventana, ni mando, ni sonido | **Daniel Worley** | Cada biblioteca, la suya |
| [SDL](https://github.com/libsdl-org/SDL) | **Sam Lantinga** y colaboradores | Zlib |
| [shaderc](https://github.com/google/shaderc), [glslang](https://github.com/KhronosGroup/glslang) y [SPIRV-Tools](https://github.com/KhronosGroup/SPIRV-Tools): el compilador de sombreadores | **Google**, **Khronos** y colaboradores | Apache-2.0, y otras en glslang |
| [DirectX Shader Compiler](https://github.com/microsoft/DirectXShaderCompiler): su `dxil.dll` firma cada sombreador | **Microsoft** | Las condiciones de Microsoft |
| [llvm-mingw](https://github.com/mstorsjo/llvm-mingw), [CMake](https://cmake.org), [Ninja](https://ninja-build.org), [Meson](https://mesonbuild.com): con lo que se compila todo | **Martin Storsjö**, **Kitware** y sus colaboradores | Cada uno, la suya |
| zlib, zstd, ZArchive, addrlib, stb: bibliotecas menores dentro de Smash4PC | Sus autores | [NOTICE.es.md](NOTICE.es.md) |
| La receta: los dos parches, los guiones y estos documentos | [jajdp](https://github.com/jajdp) | MIT |

Mención aparte para **Daniel Worley**: sobre sus bibliotecas para UWP se apoya buena parte de los programas caseros de Xbox.

*Super Smash Bros. for Wii U* lo hicieron **Bandai Namco Studios** y **Sora Ltd.** para **Nintendo**. Trae tu propia copia. Este
es un proyecto no oficial, sin relación con ninguno de ellos ni con Microsoft: ver [NOTICE.es.md](NOTICE.es.md).
