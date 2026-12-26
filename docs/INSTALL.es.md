# Construirlo e instalarlo

*(English: [INSTALL.md](INSTALL.md))*

De una carpeta vacía al juego en la consola. Todos los pasos se siguieron así, de la descarga al primer combate, antes de
publicarlos. En un PC de 24 hilos, los pasos 2 a 5 tardan unos 16 minutos; casi todo va solo.

Esto **sigue en desarrollo**. Si un paso no hace lo que dice esta página, es un fallo: [abre un issue](../../../issues) con el
archivo que te indique.

## 1. Lo que hace falta en el PC

| | |
|---|---|
| **Windows** | 10 u 11, de 64 bits, y unos 6 GB libres en el disco donde se compile |
| **[Git](https://git-scm.com/downloads/win)** | Cualquier versión reciente |
| **[Python 3](https://www.python.org/downloads/)** | El de python.org, con su lanzador `py` |
| **[Visual Studio 2022](https://visualstudio.microsoft.com/vs/older-downloads/)** | Basta Community, que es gratis. En su instalador: la carga de trabajo **WinUI application development** y, en **Individual components**, los cuatro de abajo |
| **Tu propio volcado** | De la versión americana (`AXFE01`), descomprimido: el juego, su actualización 304 y, si lo tienes, el DLC. Cada uno es una carpeta con `code`, `content` y `meta` dentro |

Los cuatro componentes, que su buscador encuentra por el nombre (en un Visual Studio en español salen traducidos: búscalos
por lo que va entre paréntesis o por «Clang», «UWP» y «26100»):

| Componente | Identificador |
|---|---|
| MSVC v143 - VS 2022 C++ x64/x86 build tools (Latest) | `Microsoft.VisualStudio.Component.VC.Tools.x86.x64` |
| C++ Clang Compiler for Windows | `Microsoft.VisualStudio.Component.VC.Llvm.Clang` |
| Universal Windows Platform tools | `Microsoft.VisualStudio.ComponentGroup.UWP.Support` |
| Windows 11 SDK (10.0.26100) | `Microsoft.VisualStudio.Component.Windows11SDK.26100` |

**Todas las órdenes de esta página van en el mismo sitio:**

> **Dónde se escribe:** en **PowerShell** —pulsa la tecla **Windows**, escribe `powershell` y pulsa **Enter**—, en una ventana
> **normal**, no «como administrador». Desde la carpeta que se hace para esto, `C:\smash4`.

## 2. Bajarlo todo

> **Dónde se escribe:** en **PowerShell** —pulsa la tecla **Windows**, escribe `powershell` y pulsa **Enter**—, en una ventana
> **normal**, no «como administrador». Estas líneas crean la carpeta, `C:\smash4`, y entran en ella.

```powershell
mkdir C:\smash4
cd C:\smash4
git clone https://github.com/jajdp/smash4-xbox
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\preparar.ps1
```

La carpeta puede ser otra, siempre que su ruta sea **corta y sin espacios**: algunas de las de Mesa son larguísimas.

`preparar.ps1` trae Smash4PC, Mesa, SDL3 para UWP, los compiladores y unos cuantos archivos sueltos, cada uno en la versión
exacta con la que esto está probado, y aplica los dos parches. Unos 330 MB. Del juego no trae nada: esa parte es tuya.

**Ha salido bien si** acaba con una línea verde, `todo listo en C:\smash4`. Si algo se corta a medias, repítelo: lo que ya
está lo deja como está.

## 3. Convertir tu volcado en código

> **Dónde se escribe:** en **PowerShell** —pulsa la tecla **Windows**, escribe `powershell` y pulsa **Enter**—, en una ventana
> **normal**, no «como administrador». Desde `C:\smash4` (escribe antes `cd C:\smash4`).

```powershell
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\traducir.ps1 -Update 'D:\dumps\smash-update'
```

Ahí va la carpeta de **tu actualización**, no la del juego: el programa que cuenta es el de la actualización. Construye el
recompilador de Smash4PC y se lo pasa a ese programa. Tarda unos 7 minutos.

**Ha salido bien si** acaba con `listo: C:\smash4\generated\smash`. ⚠ Esa carpeta **es** el juego, traducido: no la compartas.

> ¿Quieres jugarlo también en el PC, o asegurarte de que tu volcado está bien antes de seguir? Eso lo hace el guion del propio
> Smash4PC, desde esta misma carpeta: `upstream\tools\windows\build-smash.ps1`. Para la consola no hace falta.

## 4. Compilar para la consola

> **Dónde se escribe:** en **PowerShell** —pulsa la tecla **Windows**, escribe `powershell` y pulsa **Enter**—, en una ventana
> **normal**, no «como administrador». Desde `C:\smash4` (escribe antes `cd C:\smash4`).

```powershell
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\compilar-todo.ps1
```

Cuatro guiones, uno detrás de otro: las bibliotecas, el cargador de Vulkan, Dozen y el juego. Unos 7 minutos.
Van con prioridad baja, así que el PC se puede seguir usando.

**Ha salido bien si** la última línea es `listo: C:\smash4\upstream\build-uwp\smash.exe`. Cuando un paso falla se para ahí,
enseña las líneas que importan y dice en qué archivo de `C:\smash4\registros` está el resto.

## 5. El certificado y el paquete

La consola solo instala paquetes firmados, y la firma es la tuya. **Una vez y nunca más**, crea un certificado:

> **Dónde se escribe:** en **PowerShell** —pulsa la tecla **Windows**, escribe `powershell` y pulsa **Enter**—, en una ventana
> **normal**, no «como administrador». Desde cualquier carpeta.

```powershell
New-SelfSignedCertificate -Type Custom -Subject 'CN=My Xbox packages' -FriendlyName 'My Xbox packages' `
    -KeyUsage DigitalSignature -CertStoreLocation 'Cert:\CurrentUser\My' -NotAfter (Get-Date).AddYears(5) `
    -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3', '2.5.29.19={text}')
```

Se queda en tu usuario de Windows, y la consola no necesita una copia. Después, el paquete:

> **Dónde se escribe:** en **PowerShell** —pulsa la tecla **Windows**, escribe `powershell` y pulsa **Enter**—, en una ventana
> **normal**, no «como administrador». Desde `C:\smash4` (escribe antes `cd C:\smash4`).

```powershell
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\empaquetar.ps1 -Version 0.4.0.0
```

**Ha salido bien si** acaba con `listo: C:\smash4\paquetes\Smash4-Recomp-0.4.0.0.msix`, de unos 70 MB. Si ya tenías otros
certificados, se para y los enseña: elige uno con `-Certificado 'CN=My Xbox packages'`.

Los mosaicos son provisionales y los dibuja un guion. Para poner los tuyos, ver [ASSETS.es.md](ASSETS.es.md).

## 6. Instalarlo

La consola tiene que estar en **modo desarrollador** ([cómo se activa](https://learn.microsoft.com/windows/uwp/xbox-apps/devkit-activation)),
**con un perfil iniciado** y con su portal encendido: en **Dev Home**, en la pestaña **Home**, **Remote Access Settings**, marca
**Enable Xbox Device Portal** y pon un usuario y una contraseña. Ahí mismo sale la dirección; pon la tuya en la primera línea:

> **Dónde se escribe:** en **PowerShell** —pulsa la tecla **Windows**, escribe `powershell` y pulsa **Enter**—, en una ventana
> **normal**, no «como administrador». Desde `C:\smash4` (escribe antes `cd C:\smash4`).

```powershell
$xbox = '192.0.2.10'
py smash4-xbox\tools\consola.py $xbox instalar paquetes\Smash4-Recomp-0.4.0.0.msix
```

La primera vez pregunta ese usuario y esa contraseña, y los guarda en `%LOCALAPPDATA%\xbox-devportal`, fuera de estas carpetas.
**Ha salido bien si** dice `instalado en … s`.

## 7. Subir tu volcado

En la misma ventana, para que `$xbox` siga puesto, y con unos 12 GB libres en la consola:

> **Dónde se escribe:** en **PowerShell** —pulsa la tecla **Windows**, escribe `powershell` y pulsa **Enter**—, en una ventana
> **normal**, no «como administrador». Desde `C:\smash4`, en la ventana donde pusiste `$xbox`.

```powershell
py smash4-xbox\tools\consola.py $xbox volcado --game 'D:\dumps\smash-game' --update 'D:\dumps\smash-update' --dlc 'D:\dumps\smash-dlc'
```

Sin el DLC, quita `--dlc` y su carpeta. ⚠ Las rutas, sin barra al final: justo antes de la comilla de cierre, Windows la toma
por parte del nombre.

Abre el juego una vez, para que cree su carpeta, y sube unos 11 GB: todo menos los vídeos, que no se reproducen. Los archivos
de más de 150 MB suben en trozos, porque el portal no admite más, y el juego los lee como uno solo. Unos 8 minutos en una red de casa.

**Ha salido bien si** acaba con `está todo: … archivos comprobados`. Si se corta, la misma orden sigue por donde iba.

## 8. Jugar

Abre **Smash 4 Recomp** desde Dev Home con el mando, o desde el PC:

> **Dónde se escribe:** en **PowerShell** —pulsa la tecla **Windows**, escribe `powershell` y pulsa **Enter**—, en una ventana
> **normal**, no «como administrador». Desde `C:\smash4`, en la ventana donde pusiste `$xbox`.

```powershell
py smash4-xbox\tools\consola.py $xbox abrir
```

**La primera sesión de todas es la más lenta.** La consola aún no sabe qué sombreadores usa el juego: cada uno se traduce y se
compila la primera vez que sale, así que las primeras visitas a un menú o a un escenario tardan más y pueden enseñar cosas que
faltan. Desde entonces se acuerda de ellos y los prepara por detrás, unos minutos en cada sesión.

Los botones, el contador de FPS y el menú del port están en el [README](../README.es.md#en-el-juego).

⚠ En modo desarrollador la consola **cierra** el juego en cuanto te vas a Dev Home o al inicio. Lo que el juego ya guardó se
conserva; un combate a medias, no.

## 9. Opcional

**Las caras de los Miis.** No están en el juego sino en la propia Wii U, en dos archivos, `FFLResHigh.dat` y
`FFLResMiddle.dat`, de su título de sistema `0005001b-10056000`. Sin ellos los combatientes Mii salen con la cara en blanco, y
todo lo demás funciona. Si los has volcado de tu consola:

> **Dónde se escribe:** en **PowerShell** —pulsa la tecla **Windows**, escribe `powershell` y pulsa **Enter**—, en una ventana
> **normal**, no «como administrador». Desde `C:\smash4`, en la ventana donde pusiste `$xbox`.

```powershell
foreach ($archivo in 'FFLResHigh.dat', 'FFLResMiddle.dat') {
    py smash4-xbox\tools\consola.py $xbox poner "D:\dumps\$archivo" save/storage_mlc01/sys/title/0005001b/10056000/content
}
```

**Ajustes.** Van en un archivo de texto, `entorno.txt`, uno por línea, y se leen al abrir el juego. Por ejemplo, para que
dibuje a 1920×1080 en cualquier consola:

> **Dónde se escribe:** en **PowerShell** —pulsa la tecla **Windows**, escribe `powershell` y pulsa **Enter**—, en una ventana
> **normal**, no «como administrador». Desde `C:\smash4`, en la ventana donde pusiste `$xbox`.

```powershell
'TTT2_SCALE=1' | Set-Content entorno.txt -Encoding ascii
py smash4-xbox\tools\consola.py $xbox poner entorno.txt
```

| Línea | Qué hace |
|---|---|
| `TTT2_SCALE=1`, `2` o `3` | La imagen: 1920×1080, 2560×1440 o 3840×2160. De fábrica, 3 en una Series X, 2 en una Series S y 1 en cualquier otra |
| `SMASH_COUNTER=0`, `1` o `2` | El contador de FPS desde el arranque: apagado, encendido o detallado |
| `SMASH_LANGUAGE=english`, `french` o `spanish` | El idioma, por delante de lo que diga el menú del port |

Para volver a lo de fábrica, `py smash4-xbox\tools\consola.py $xbox quitar entorno.txt`. Las opciones para buscar fallos están en
[HOW-IT-WORKS.es.md](HOW-IT-WORKS.es.md#averiguar-qué-falla).

## 10. Actualizarlo o quitarlo

**Una versión nueva de esta receta.** Con la versión un número más alta cada vez: la consola no admite otro paquete con el mismo
número, ni uno más bajo.

> **Dónde se escribe:** en **PowerShell** —pulsa la tecla **Windows**, escribe `powershell` y pulsa **Enter**—, en una ventana
> **normal**, no «como administrador». Desde `C:\smash4`, en la ventana donde pusiste `$xbox`.

```powershell
git -C smash4-xbox pull
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\preparar.ps1
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\compilar-todo.ps1
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\empaquetar.ps1 -Version 0.4.1.0
py smash4-xbox\tools\consola.py $xbox instalar paquetes\Smash4-Recomp-0.4.1.0.msix
```

El volcado, las partidas y los ajustes se quedan en la consola.

**Quitarlo de la consola**: en Dev Home, sobre el juego, botón **View** y **Uninstall**. ⚠ Se lo lleva todo: los 11 GB del
volcado y también **tus partidas**, que están en `LocalState\Smash4\save`.

**Del PC**: borra `C:\smash4`, y el certificado si no lo usas para nada más: en `certmgr.msc`, en **Personal**, y la copia que
Windows deja en **Entidades de certificación intermedias**.

## Cuando algo va mal

| Lo que ves | Lo que es |
|---|---|
| `No contesta nadie en https://…:11443` | La consola está apagada, fuera del modo desarrollador o con el portal sin activar; o la dirección no es esa |
| `La consola no lo abre: HTTP …`, o la consola dice **Sign in to start this app** | No hay nadie con la sesión iniciada en ella: pasa cada vez que se reinicia. Entra con el mando |
| La primera instalación falla con `There is not enough space on the disk` o `-2147024784`, y sitio hay | La primera instalación de un programa pasa por una zona pequeña, 5 GB para todos. Entra con la **semilla**: la misma orden del paso 5 con una versión **más baja** y `-Semilla`, instala ese archivo, y después el paquete completo |
| Se abre y se cierra al instante | `py smash4-xbox\tools\consola.py $xbox bajar traza.txt` trae sus primeras palabras. Si dice `no game and update folders`, falta el volcado: paso 7 |
| `vkCreateInstance` falla con `VK_ERROR_INITIALIZATION_FAILED` en `smash.log` | `dxil.dll` no está en el paquete, o no es la 1.8.2502 de Microsoft: repite el paso 2 |
| `C1083: Cannot open compiler generated file: ''` al compilar Dozen | La ruta de la carpeta es demasiado larga |
| Se cierra solo en mitad de una partida | Lo más probable es que se quedara sin memoria. Prueba con `TTT2_SCALE=1`, y [abre un issue](../../../issues) con `smash.log` y `traza.txt` |
| Se ve mal, o va lento | Antes de nada, una segunda sesión: la primera es siempre la peor. Si sigue, un issue con el escenario, los luchadores y `smash.log` |

`py smash4-xbox\tools\consola.py $xbox bajar smash.log` trae a la carpeta actual el registro de la última sesión.
