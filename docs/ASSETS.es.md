# Los mosaicos del paquete

*(English: [ASSETS.md](ASSETS.md))*

`package/Assets/` está vacía a propósito: un mosaico de esto sería arte del propio juego, que es de Nintendo. No tienes que hacer nada al
respecto: al empaquetar se dibuja uno provisional por cada uno que falte, un **4** sobre fondo oscuro, y el juego se instala y arranca con
esos.

Para usar los tuyos, ponlos en `package/Assets/` con estos nombres y medidas, y vuelve a empaquetar con una versión más alta. Los nombres a
la derecha de una «y» son opcionales.

| Archivo | Tamaño | Dónde sale |
|---|---|---|
| `Square44x44Logo.png` y `Square44x44Logo.scale-200.png` | 88×88 | El icono pequeño |
| `Square44x44Logo.targetsize-24_altform-unplated.png` | 24×24 | En listas, sin placa detrás |
| `Square150x150Logo.png` y `Square150x150Logo.scale-200.png` | 300×300 | El mosaico mediano |
| `Wide310x150Logo.png` y `Wide310x150Logo.scale-200.png` | 620×300 | El mosaico ancho |
| `SplashScreen.png` y `SplashScreen.scale-200.png` | 1240×600 | Mientras carga |
| `StoreLogo.png` | 50×50 | En listados |
| `StoreLogo.scale-200.png` | 100×100 | El mismo, escalado |

Todos en PNG. Dos cosas que conviene saber:

* **Ninguno de más de 200 KB.** Son iconos, y las herramientas de empaquetado de Windows se arrastran con los grandes.
* **Quítales los metadatos.** Un PNG exportado de un editor puede llevar tu nombre de usuario, tu máquina o la ruta completa del original, y
  todo eso viaja dentro del paquete.
