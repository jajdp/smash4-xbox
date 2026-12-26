# Cómo funciona

*(English: [HOW-IT-WORKS.md](HOW-IT-WORKS.md))*

Qué hubo que cambiar para que el juego corra en una Xbox, y por qué. Para construirlo, lee mejor
[INSTALL.es.md](INSTALL.es.md). El port **sigue en desarrollo**: esto describe la versión 0.4.0.

## La forma del problema

Smash4PC es una **recompilación estática**: `cafe-recomp` lee el programa del juego y escribe una función de C++ por cada función de
PowerPC, y `runtime/` hace de sistema de la Wii U —hilos, archivos, sonido, mandos— y convierte su biblioteca gráfica, GX2, en
paquetes PM4, registros de la gráfica, GLSL, SPIR-V y Vulkan. No se interpreta nada. Así que llevarlo a una Xbox no es «hacer
que el emulador corra ahí». Son cuatro problemas distintos:

1. el programa tiene que vivir en un **App Container**: sin funciones de escritorio, sin línea de comandos y con la carpeta de
   instalación de solo lectura;
2. en una Xbox **no hay Vulkan**. **Dozen**, el controlador de Mesa, lo convierte en Direct3D 12, y este juego tropieza con sus fallos;
3. el renderizador le pide a Vulkan cosas que **este** Direct3D 12 no tiene;
4. una consola no es un PC: 5 GB para todo, ninguna forma de guardar los sombreadores compilados, y 16,6 ms por fotograma.

## Lo que la consola dice que tiene

Preguntado allí, con un programa UWP mínimo, antes de escribir nada de esto. La gráfica se llama `SraKmd_arden`, con Vulkan 1.2:

| | |
|---|---|
| Swapchain, `dynamic_rendering`, `synchronization2`, semáforos de línea de tiempo, formatos BC | Sí |
| `VK_KHR_buffer_device_address` | **No**, y el renderizador lo exigía |
| `VK_EXT_external_memory_host` | **No**: se anuncia, y luego `OpenExistingHeapFromAddress1` contesta `E_INVALIDARG` |
| `descriptor_indexing`, *push descriptors*, estado dinámico extendido | **No** |
| `maxStorageBufferRange` | **128 MB** |
| Barreras mejoradas (*enhanced barriers*) | **No**: Dozen va ahí por su camino antiguo, que en un PC no usa nadie |

En modo desarrollador una consola declara el nivel 11_0 de Direct3D y un Shader Model por debajo del 6.6, por muy RDNA2 que sea, y
Dozen ata a eso lo que falta.

**Una Series X y una Series S llaman igual a su gráfica.** Para distinguirlas, que es de lo que depende la resolución, el programa
pregunta a `GetGamingDeviceModelInformation`: `0x2F7A3DFF` es una Series X y dibuja a 3840×2160; `0x1D27FABB` es una Series S y
dibuja a 2560×1440; cualquier otra cosa se queda en 1920×1080.

## El renderizador, sin lo que la consola no tiene

**Sin direcciones de la gráfica en los sombreadores.** Todo acceso de un sombreador a la memoria del juego pasa por tres funciones de
GLSL, `gload`, `gstore` y `kc`, y el descriptor que reciben ya viajaba como cuatro números. Conservó el tamaño y cambió de
significado, de `(dirección, dirección, tamaño, paso)` a `(desplazamiento, región, tamaño, paso)`, donde `región` elige en una lista
de búferes. No necesita `descriptor_indexing`: el índice sale de un uniforme, eso lo hace dinámicamente uniforme, y es todo lo que pide
Vulkan 1.0.

**Sin memoria compartida.** En un PC la gráfica lee la memoria del juego donde está. Aquí hay una copia, de los últimos 512 MB de los
1.024 del juego, que es donde están las texturas y los modelos; lo que un dibujo lea de fuera viaja con el propio dibujo. La sección
siguiente va de mantener bien esa copia.

**Nunca más de 128 MB por búfer.** Cada región se reparte en ventanas solapadas a la mitad, un búfer cada una, todas sobre la misma
memoria. Lo que el juego nombre cabe siempre entero en alguna. Una gráfica de escritorio admite 4 GB y esto no lo delata nunca;
`TTT2_STORAGE_BUFFER_RANGE=0x8000000` la hace disimular.

**Formatos que no existen.** «Admitido» y «se puede crear» son preguntas distintas, y Dozen contesta a la primera: una consola dice que
tiene profundidad de 16 bits y luego necesita cero bytes para una imagen así. El port crea al arrancar una imagen de prueba de cada
formato. `R4G4`, `B5G6R5` y `R4G4B4A4` se desempaquetan a 8 bits por canal al subirlos. `R8_SRGB` y `R8G8_SRGB` se quedan en sus
versiones lineales, sin la curva de gamma; aún no se ha mirado si eso se nota en algún sitio.

## Mantener bien la copia de la memoria

Un mapa de bits dice qué páginas, de 256 bytes, están atrasadas, y se copian antes del dibujo que las lee. Cada una de estas reglas fue
un fallo a la vista antes de ser una regla:

* **No creerse «ha cambiado todo».** El juego invalida la caché entera una o dos veces por fotograma sin decir qué ha tocado. Tomarlo al
  pie de la letra era copiar 1.759 MB/s; creer solo los avisos que dan un rango, 12 MB/s.
* **«He escrito aquí» no es «vuelve a leer esto».** `GX2Invalidate` sirve para las dos cosas. La mano de la selección de personaje la
  calcula la gráfica en un búfer que el juego invalida después, para que el dibujo siguiente la vea. Tomarlo por una escritura del
  procesador traía encima los datos viejos, y la mano parpadeaba.
* **Los avisos se aplican en el orden de las entregas, y los pequeños llevan su contenido.** El juego va un fotograma y hasta 49 entregas
  por delante de quien dibuja, y reutiliza sin esperar los bloques pequeños de sus efectos. Copiar «lo que hay ahora» le daba a un dibujo
  los datos del siguiente: formas brillantes durante un solo fotograma, por toda la pantalla. Ahora cada aviso espera su turno, y los de
  menos de 4 KB guardan una copia de lo que había al darse. Esas copias se sueltan a los diez segundos de su último uso.
* **El renderizador también escribe.** Cuando devuelve a la memoria del juego una imagen que dibujó la gráfica, se lo tiene que decir
  también a la copia.

`TTT2_CHECK=1` compara, en cada dibujo, lo que el sombreador va a leer con lo que el juego tenía ahí cuando pidió el dibujo. Es lento, y
es lo que al final encontró todo esto: de 71 lecturas equivocadas en un minuto de juego a ninguna.

## Nada de lo compilado sobrevive a la sesión

Un *pipeline* es un juego de sombreadores más su estado, convertido en el código de la propia gráfica. Direct3D 12 tiene tres formas de
guardarlo de una sesión a otra, y en modo desarrollador fallan las tres: `GetCachedBlob` y `CreatePipelineLibrary` con
`DXGI_ERROR_DEVICE_REMOVED`, y `ShaderCacheControl` con `E_INVALIDARG`. El juego usa unos 4.800. Crearlos según salían eran parones de
hasta diecinueve segundos. Por eso:

* **Lo que se puede guardar se guarda**: la traducción de cada sombreador a SPIR-V, y la lista de los *pipelines* con el orden en que se
  usaron la última vez.
* **Se preparan por detrás desde que se abre el juego**, primero los últimos usados, con hasta cuatro hilos por debajo de los del juego.
  Si un combate pierde fotogramas, uno solo.
* **Un dibujo cuyo *pipeline* no está listo se salta**, no se espera, y el suyo pasa delante. La excepción son las imágenes que el juego
  dibuja una vez y conserva, como el retrato de un Mii: saltarse una de esas la dejaría en blanco para siempre.
* **Una escena nueva no se enseña a medias.** Tras una pantalla de carga, los fotogramas con huecos se retienen hasta que están completos,
  seis segundos como mucho. Cuanto más tiempo lleva una escena en pantalla, más hace falta para detenerla, y así un efecto suelto no
  congela un combate.
* **Dozen compila más de cuatro veces más rápido**: 603 ms por *pipeline* antes, 136 después. Casi todo está en cómo escribe una lectura de
  memoria. Un sombreador que comprueba sus propios límites salía convertido en cientos de saltos minúsculos con los que se atragantaba el
  compilador de la consola.

## 5 GB para todo

Sin la capacidad `expandedResources` en su manifiesto, un programa recibe unos 2,6 GB, y este no cabe; con ella, 5 GB. Pasarse es que la
consola lo cierre en el acto, sin un mensaje. Las texturas y los lienzos que llevan 20 segundos sin usarse se sueltan, 3 si queda poca
memoria; el código de los sombreadores se relee del disco al crear cada *pipeline* y se suelta; y la preparación por detrás se detiene cuando
no queda sitio.

`os/heap.cpp` hace del repartidor de memoria de la Wii U, y probaba los huecos libres de uno en uno. Un escenario con 30.000 tardaba once
segundos más que los demás en cargar. Ahora los huecos están ordenados por lo que cabe en ellos, y la respuesta sigue siendo el mismo hueco,
para que nada de lo que el juego tiene en memoria cambie de sitio.

## El sonido, los Miis y los archivos de la propia consola

* **El sonido.** `os/ax.cpp` mezcla 96 voces, de 3 en 3 ms. El juego tiene que ver cada voz como la dejó el bloque *anterior*: el emulador de
  Game Boy que lleva dentro escribe sus muestras justo ahí, y con la posición al día salía troceado. Los tres emuladores de los Clásicos usan
  un mezclador, `snd_user`, que Smash4PC tenía vacío.
* **Los Miis.** La cabeza de un Mii la monta una biblioteca de dentro del juego, con dos archivos del sistema de la consola. No había
  dibujado nunca nada: no podía crear su base de datos, el traductor no conocía el formato de sus normales, y el retrato que deja en la
  partida lo lee el procesador, así que la imagen tiene que volver a la memoria del juego.
* **La región.** El juego le pregunta a la consola de dónde es. La respuesta era Europa, que en un disco americano no está, y las fechas
  salían 0/0/1986.
* **Lo que aquí no existe** contesta algo con lo que el juego puede seguir: ninguna 3DS cerca, un GamePad encendido, una lista de palabras
  prohibidas vacía.

## Dentro del App Container

| Problema | Qué hace el port |
|---|---|
| No hay línea de comandos | El volcado se busca en `LocalState\Smash4`, en `game`, `update` y `dlc`. Un archivo de texto ahí, `rutas.txt`, da en su lugar los mismos argumentos que la versión de PC, uno por línea: así se añaden *mods*. `entorno.txt` pone variables de entorno |
| La carpeta de instalación es de solo lectura | Partidas, caché y registro van a `LocalState\Smash4`. Para decirlo no basta `SDL_setenv_unsafe`: escribe en la tabla de SDL, y `std::getenv` no lo ve nunca. Hace falta `_putenv_s` |
| No hay `vulkan-1.dll`, ni registro de Windows donde un cargador encuentre el controlador | El `vkshim` de rpcs3-xbox carga Dozen del paquete y le pasa cada llamada |
| Dozen importa `user32`, `gdi32` y `shell32` | `src/mesa_sysstubs.c` contesta por ellas, para que no lleguen a la tabla de importaciones. Lo que no se admite es la tabla, no el código |
| La ventana es de un solo hilo | La superficie de Vulkan se crea ahí, por encargo |
| El portal no admite archivos de más de unos 256 MB | El sistema de archivos del juego sirve `dt00.000`, `dt00.001`… como un solo `dt00` |
| El botón Guide no llega nunca al juego | LB + RB + View abre el menú del port, y R3 el contador de FPS |
| La imagen terminada solo se puede copiar a la pantalla, no dibujarla con un sombreador, como en un PC | El contador y el menú, que mezclaba ese sombreador, van encima después, con un triángulo |

## Doce fallos de Dozen

Todos en `patches/mesa-dozen-xbox.patch`, sobre Mesa 26.2.6, y ninguno enviado aún a Mesa. Casi todos salen solo donde a la gráfica le
falta algo que cualquiera de escritorio tiene, y por eso habían sobrevivido.

| # | Qué pasaba | Por qué |
|---|---|---|
| 1 | No se dibujaba nunca nada | Se llamaba a `SetViewInstanceMask` sin que la gráfica tuviera *view instancing*. El sistema la rechaza, y con ella la lista de órdenes entera |
| 2 | No había swapchain | El camino de Win32 necesita una ventana de escritorio. Con una de UWP va por `CreateSwapChainForCoreWindow` |
| 3 | El controlador no arrancaba | `dxil.dll` se cargaba con `LoadLibrary`, que no encuentra un archivo del paquete |
| 4 | Escenarios en negro | Los tipos de 16 bits solo se convertían si el programa los había pedido. Un SPIR-V los puede traer igual, el sombreador se rechaza, y Direct3D 12 hace el dibujo **con un *pipeline* vacío: no pinta nada y no dice nada** |
| 5 | Dibujos que faltaban | Un *pipeline* con variantes no enlazaba nunca la que acababa de crear: el valor devuelto se tiraba |
| 6 | Dibujos que faltaban, al azar | `vkBeginCommandBuffer` no olvidaba el *pipeline* de la grabación anterior, aunque la lista de órdenes sí |
| 7 | Se cerraba con el primer abanico de triángulos | Su emulación, como la de los dibujos indirectos, cambia el *pipeline* por uno suyo y no vuelve a pedir el de verdad |
| 8 | Una mancha oscura, abajo a la derecha | Con las barreras antiguas, una imagen en `GENERAL` se dibujaba y se copiaba estando aún en el estado `COMMON`, y la copia la leía antes de que los últimos bloques llegaran a la memoria |
| 9 | Capas en un estado que no era | Una transición que no cubría todos los niveles de una imagen se saltaba una de cada dos capas |
| 10 | Profundidad copiada antes de tiempo | Un búfer que acababa de escribir una copia lo leía la siguiente sin nada en medio |
| 11 | Basura en los lienzos nuevos | La memoria de un montón empieza con lo que tuviera, datos de compresión incluidos, y antes hay que descartarla |
| 12 | Se rechazaba la memoria importada | `vkBindBufferMemory2` preparaba la descripción buena y pasaba la vieja |

Además de la velocidad (arriba), el parche crea las variantes de un *pipeline* con él, no en mitad de un dibujo, y solo donde un dibujo
las puede necesitar.

## Averiguar qué falla

En la consola no hay depurador ni línea de comandos. Una línea en `entorno.txt` enciende cada una de estas al abrir el juego, y lo que
dicen vuelve con `py smash4-xbox\tools\consola.py <dirección> bajar smash.log`:

| Línea | Qué da |
|---|---|
| `DZN_DEBUG=d3d12` y `DZN_DUMP_MESSAGES=1` | Todo lo que el validador del propio Direct3D 12 tiene que decir de cada lista de órdenes. **La más útil de todas**: un dibujo se puede aceptar y no pintar nada, y entonces este es el único sitio que dice por qué. Pasó de 147.332 avisos en una sesión a 1 |
| `DZN_TRACE_DRAWS=500` | Los primeros 500 dibujos, tal como le llegan a Direct3D 12 |
| `DZN_PSO_STATS=1` | Cuántos *pipelines* se crearon, cuánto tardaron y cuántos de ellos en mitad de un dibujo |
| `MESA_TRACE_ERRORS=1` | El archivo y la línea donde nació cada error de Mesa |
| `TTT2_CHECK=1` | La comprobación de la copia de la memoria, la de arriba |
| `TTT2_TRACE_HOLD=1` | Qué escenas se retuvieron, y cuánto |
| `TTT2_TRACE_FS=1` | Cada archivo que abre el juego |
| `TTT2_SUBMIT_EVERY=1` | Una entrega por dibujo, para que cada aviso caiga junto al dibujo que lo causó |
| `TTT2_VS_FIJO=<huella>`, `TTT2_PS_FIJO=<huella>` | Ese sombreador de vértices dibuja un triángulo sobre toda la pantalla; ese de píxeles pinta de magenta. Es la forma de saber qué mitad de un dibujo malo es la mala |

Todas frenan el juego: los FPS se miden sin ellas. Algunos nombres están en español porque el port se escribió en español.

**En el PC.** Dozen también se compila para el escritorio, con `compilar-dozen.ps1 -Escritorio`, y la versión de PC del juego corre sobre él
cuando `VK_DRIVER_FILES` apunta al archivo que ese guion dice al acabar. La ida y vuelta es de un minuto en vez de varios, y estas hacen que
un PC se parezca más a una consola: `TTT2_NO_EXTERNAL_MEMORY_HOST=1`, `TTT2_STORAGE_BUFFER_RANGE=0x8000000`, `TTT2_NO_D16=1` y
`TTT2_NO_4444=1`. En la 0.4.0 esa compilación solo se ha compilado, no se ha jugado: lo de arriba se midió en las consolas.

## Cosas que parecen fallos y son del juego

La pantalla de título está en silencio, porque su melodía es de un vídeo. El retrato de un luchador se vuelve transparente cuando hay
alguien detrás. Halberd empieza a oscuras. En Wii Fit Studio la pared del fondo es lisa hasta el «GO!».
