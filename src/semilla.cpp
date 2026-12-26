// El programa mínimo que lleva dentro el paquete «semilla» (tools\empaquetar.ps1 -Semilla).
//
// La primera instalación de un programa nuevo pasa por D:\DevelopmentFiles, una zona de la consola de solo 5 GB que
// comparten todos los que instales. Si está casi llena, la consola contesta «There is not enough space on the disk»
// (-2147024784) aunque quede sitio de sobra en el resto del disco. Las actualizaciones de un programa que ya está
// registrado van a otro almacén y entran sin problema.
//
// Así que primero entra la semilla —la misma identidad, una versión más baja y este ejecutable de unos pocos KB— y
// después el paquete completo, como actualización. No tiene que funcionar: solo registrar el programa.

#include <windows.h>

int CALLBACK WinMain(HINSTANCE, HINSTANCE, LPSTR, int) {
    return 0;
}
