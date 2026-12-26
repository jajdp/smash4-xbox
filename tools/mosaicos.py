# Dibuja un mosaico provisional por cada uno que falte: un fondo liso con un «4». Solo hace falta Python.
#   mosaicos.py <carpeta Assets>
# No pisa ninguno que ya esté, ni dibuja las variantes de uno que ya está. Las medidas: docs/ASSETS.es.md.
import os
import struct
import sys
import zlib

MEDIDAS = {
    "Square44x44Logo.png": (88, 88),
    "Square44x44Logo.scale-200.png": (88, 88),
    "Square44x44Logo.targetsize-24_altform-unplated.png": (24, 24),
    "Square150x150Logo.png": (300, 300),
    "Square150x150Logo.scale-200.png": (300, 300),
    "Wide310x150Logo.png": (620, 300),
    "Wide310x150Logo.scale-200.png": (620, 300),
    "SplashScreen.png": (1240, 600),
    "SplashScreen.scale-200.png": (1240, 600),
    "StoreLogo.png": (50, 50),
    "StoreLogo.scale-200.png": (100, 100),
}
FONDO, TRAZO = (24, 26, 34, 255), (236, 238, 245, 255)
# El «4», en una cuadrícula de 5 por 7.
CUATRO = ("...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#.")


def dibujar(ancho, alto):
    lado = max(1, min(ancho, alto) * 5 // 8 // 7)
    x0, y0 = (ancho - 5 * lado) // 2, (alto - 7 * lado) // 2
    filas = []
    for y in range(alto):
        fila = bytearray(b"\0")
        j = (y - y0) // lado
        for x in range(ancho):
            i = (x - x0) // lado
            fila += bytes(TRAZO if 0 <= j < 7 and 0 <= i < 5 and CUATRO[j][i] == "#" else FONDO)
        filas.append(bytes(fila))
    return b"".join(filas)


def trozo(tipo, datos):
    return struct.pack(">I", len(datos)) + tipo + datos + struct.pack(">I", zlib.crc32(tipo + datos))


def main():
    carpeta = sys.argv[1]
    os.makedirs(carpeta, exist_ok=True)
    puestos = set(os.listdir(carpeta))
    for nombre, (ancho, alto) in MEDIDAS.items():
        if nombre in puestos or nombre.split(".")[0] + ".png" in puestos:
            print("ya estaba", nombre)
            continue
        with open(os.path.join(carpeta, nombre), "wb") as f:
            f.write(b"\x89PNG\r\n\x1a\n" + trozo(b"IHDR", struct.pack(">IIBBBBB", ancho, alto, 8, 6, 0, 0, 0))
                    + trozo(b"IDAT", zlib.compress(dibujar(ancho, alto), 9)) + trozo(b"IEND", b""))
        print("dibujado", nombre, f"{ancho}x{alto}")


main()
