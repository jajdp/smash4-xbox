# Building and installing it

*(Español: [INSTALL.es.md](INSTALL.es.md))*

From an empty folder to the game on the console. Every step here was followed that way, from the download to a first match, before
publishing it. On a 24-thread PC, steps 2 to 5 take about 16 minutes; most of it needs nobody in front.

This is a **work in progress**. If a step does not do what this page says, that is a bug: [open an issue](../../../issues)
with the file it points you to.

## 1. What the PC needs

| | |
|---|---|
| **Windows** | 10 or 11, 64-bit, and some 6 GB free on the drive you build on |
| **[Git](https://git-scm.com/downloads/win)** | Any recent version |
| **[Python 3](https://www.python.org/downloads/)** | The one from python.org, with its `py` launcher |
| **[Visual Studio 2022](https://visualstudio.microsoft.com/vs/older-downloads/)** | Community is enough, and free. In its installer: the **WinUI application development** workload, and under **Individual components** the four below |
| **Your own dump** | Of the American version (`AXFE01`), unpacked: the game, its update 304 and, if you have it, the DLC. Each one is a folder with `code`, `content` and `meta` inside |

The four individual components, which its search box finds by name:

| Component | Identifier |
|---|---|
| MSVC v143 - VS 2022 C++ x64/x86 build tools (Latest) | `Microsoft.VisualStudio.Component.VC.Tools.x86.x64` |
| C++ Clang Compiler for Windows | `Microsoft.VisualStudio.Component.VC.Llvm.Clang` |
| Universal Windows Platform tools | `Microsoft.VisualStudio.ComponentGroup.UWP.Support` |
| Windows 11 SDK (10.0.26100) | `Microsoft.VisualStudio.Component.Windows11SDK.26100` |

**Every command on this page goes in the same place:**

> **Where to type this:** in **PowerShell** — press the **Windows** key, type `powershell` and press **Enter** — in a
> **normal** window, not “as administrator”. From the folder made for this, `C:\smash4`.

## 2. Download everything

> **Where to type this:** in **PowerShell** — press the **Windows** key, type `powershell` and press **Enter** — in a
> **normal** window, not “as administrator”. These lines make the folder, `C:\smash4`, and go into it.

```powershell
mkdir C:\smash4
cd C:\smash4
git clone https://github.com/jajdp/smash4-xbox
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\preparar.ps1
```

The folder can be another one, as long as its path is **short and has no spaces**: some of Mesa's paths are very long.

`preparar.ps1` brings Smash4PC, Mesa, SDL3 for UWP, the compilers and a few loose files, each in the exact version this was
tested with, and applies the two patches. About 330 MB. Nothing of the game: that part is yours.

**It worked if** it ends with a green line, `todo listo en C:\smash4`. If something is cut halfway, run it again: what is
already there is left alone.

## 3. Turn your dump into code

> **Where to type this:** in **PowerShell** — press the **Windows** key, type `powershell` and press **Enter** — in a
> **normal** window, not “as administrator”. From `C:\smash4` (type `cd C:\smash4` first).

```powershell
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\traducir.ps1 -Update 'D:\dumps\smash-update'
```

Put the folder of **your update** there, not the game's: the program that counts is the update's. It builds Smash4PC's
recompiler and runs it over that program. It takes about 7 minutes.

**It worked if** it ends with `listo: C:\smash4\generated\smash`. ⚠ That folder **is** the game, translated: do not share it.

> Want to play it on the PC too, or to make sure your dump is good before going on? Smash4PC's own script does that, from
> this same folder: `upstream\tools\windows\build-smash.ps1`. The console does not need it.

## 4. Build for the console

> **Where to type this:** in **PowerShell** — press the **Windows** key, type `powershell` and press **Enter** — in a
> **normal** window, not “as administrator”. From `C:\smash4` (type `cd C:\smash4` first).

```powershell
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\compilar-todo.ps1
```

Four scripts, one after another: the libraries, the Vulkan loader, Dozen and the game. About 7 minutes.
They run at low priority, so the PC stays usable.

**It worked if** the last line is `listo: C:\smash4\upstream\build-uwp\smash.exe`. When a step fails it stops there, shows
the lines that matter and says which file in `C:\smash4\registros` has the rest.

## 5. The certificate and the package

A console only installs signed packages, and the signature is yours. **Once and never again**, create a certificate:

> **Where to type this:** in **PowerShell** — press the **Windows** key, type `powershell` and press **Enter** — in a
> **normal** window, not “as administrator”. From any folder.

```powershell
New-SelfSignedCertificate -Type Custom -Subject 'CN=My Xbox packages' -FriendlyName 'My Xbox packages' `
    -KeyUsage DigitalSignature -CertStoreLocation 'Cert:\CurrentUser\My' -NotAfter (Get-Date).AddYears(5) `
    -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3', '2.5.29.19={text}')
```

It stays in your Windows user, and the console does not need a copy. Then, the package:

> **Where to type this:** in **PowerShell** — press the **Windows** key, type `powershell` and press **Enter** — in a
> **normal** window, not “as administrator”. From `C:\smash4` (type `cd C:\smash4` first).

```powershell
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\empaquetar.ps1 -Version 0.4.0.0
```

**It worked if** it ends with `listo: C:\smash4\paquetes\Smash4-Recomp-0.4.0.0.msix`, some 70 MB. If you already had
certificates of your own it stops and lists them: pick one with `-Certificado 'CN=My Xbox packages'`.

The tiles are placeholders drawn by a script. To use your own, see [ASSETS.md](ASSETS.md).

## 6. Install it

The console has to be in **Developer Mode** ([how to turn it on](https://learn.microsoft.com/windows/uwp/xbox-apps/devkit-activation)),
**with a profile signed in**, and with its portal enabled: in **Dev Home**, on the **Home** tab, **Remote Access Settings**,
tick **Enable Xbox Device Portal** and set a user name and a password. Dev Home shows the address there; put yours in the
first line:

> **Where to type this:** in **PowerShell** — press the **Windows** key, type `powershell` and press **Enter** — in a
> **normal** window, not “as administrator”. From `C:\smash4` (type `cd C:\smash4` first).

```powershell
$xbox = '192.0.2.10'
py smash4-xbox\tools\consola.py $xbox instalar paquetes\Smash4-Recomp-0.4.0.0.msix
```

The first time it asks for that user name and password, and keeps them in `%LOCALAPPDATA%\xbox-devportal`, outside these
folders. **It worked if** it says `instalado en … s`.

## 7. Upload your dump

The same window, so that `$xbox` is still set, and the console with some 12 GB free:

> **Where to type this:** in **PowerShell** — press the **Windows** key, type `powershell` and press **Enter** — in a
> **normal** window, not “as administrator”. From `C:\smash4`, in the window where you set `$xbox`.

```powershell
py smash4-xbox\tools\consola.py $xbox volcado --game 'D:\dumps\smash-game' --update 'D:\dumps\smash-update' --dlc 'D:\dumps\smash-dlc'
```

Without the DLC, leave out `--dlc` and its folder. ⚠ No backslash at the end of a path: before the closing quote,
Windows reads it as part of the name.

It opens the game once, so that it creates its folder, and uploads about 11 GB: everything but the videos, which are not
played. Files over 150 MB go up in pieces, because the portal does not take larger ones, and the game reads the pieces as one
file. About 8 minutes on a home network.

**It worked if** it ends with `está todo: … archivos comprobados`. If it is cut short, the same command goes on from where it was.

## 8. Play

Open **Smash 4 Recomp** from Dev Home with the controller, or from the PC:

> **Where to type this:** in **PowerShell** — press the **Windows** key, type `powershell` and press **Enter** — in a
> **normal** window, not “as administrator”. From `C:\smash4`, in the window where you set `$xbox`.

```powershell
py smash4-xbox\tools\consola.py $xbox abrir
```

**The very first session is the slowest one.** The console does not know yet which shaders the game uses: each one is
translated and compiled the first time it appears, so the first visits to a menu or a stage take longer and may show things
missing. From then on it remembers them and prepares them in the background, a few minutes in every session.

The buttons, the FPS counter and the port's menu are in the [README](../README.md#in-the-game).

⚠ In Developer Mode the console **closes** a game as soon as you leave it for Dev Home or the dashboard. What the game had
already saved is kept; a match in progress is not.

## 9. Optional

**The faces of the Miis.** They are not in the game but in the Wii U itself, in two files, `FFLResHigh.dat` and
`FFLResMiddle.dat`, of its system title `0005001b-10056000`. Without them Mii Fighters have a blank face, and everything else
works. If you have dumped them from your console:

> **Where to type this:** in **PowerShell** — press the **Windows** key, type `powershell` and press **Enter** — in a
> **normal** window, not “as administrator”. From `C:\smash4`, in the window where you set `$xbox`.

```powershell
foreach ($archivo in 'FFLResHigh.dat', 'FFLResMiddle.dat') {
    py smash4-xbox\tools\consola.py $xbox poner "D:\dumps\$archivo" save/storage_mlc01/sys/title/0005001b/10056000/content
}
```

**Settings.** They go in a text file, `entorno.txt`, one per line, and are read when the game opens. For example, to draw at
1920×1080 whatever the console:

> **Where to type this:** in **PowerShell** — press the **Windows** key, type `powershell` and press **Enter** — in a
> **normal** window, not “as administrator”. From `C:\smash4`, in the window where you set `$xbox`.

```powershell
'TTT2_SCALE=1' | Set-Content entorno.txt -Encoding ascii
py smash4-xbox\tools\consola.py $xbox poner entorno.txt
```

| Line | What it does |
|---|---|
| `TTT2_SCALE=1`, `2` or `3` | The picture: 1920×1080, 2560×1440 or 3840×2160. By default, 3 on a Series X, 2 on a Series S and 1 on anything else |
| `SMASH_COUNTER=0`, `1` or `2` | The FPS counter from the start: off, on or detailed |
| `SMASH_LANGUAGE=english`, `french` or `spanish` | The language, ahead of what the port's menu says |

To go back to the defaults, `py smash4-xbox\tools\consola.py $xbox quitar entorno.txt`. The switches for finding bugs are in
[HOW-IT-WORKS.md](HOW-IT-WORKS.md#finding-out-what-is-wrong).

## 10. Update it, or remove it

**A new version of this recipe.** With the version one higher each time: the console refuses a different package with the same
number, and a lower one.

> **Where to type this:** in **PowerShell** — press the **Windows** key, type `powershell` and press **Enter** — in a
> **normal** window, not “as administrator”. From `C:\smash4`, in the window where you set `$xbox`.

```powershell
git -C smash4-xbox pull
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\preparar.ps1
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\compilar-todo.ps1
powershell -ExecutionPolicy Bypass -File smash4-xbox\tools\empaquetar.ps1 -Version 0.4.1.0
py smash4-xbox\tools\consola.py $xbox instalar paquetes\Smash4-Recomp-0.4.1.0.msix
```

The dump, the saves and the settings stay on the console.

**Remove it from the console**: in Dev Home, on the game, the **View** button and **Uninstall**. ⚠ It takes everything with
it: the 11 GB of the dump and also **your saves**, which are in `LocalState\Smash4\save`.

**From the PC**: delete `C:\smash4`, and the certificate if you do not use it for anything else: in `certmgr.msc`, under **Personal**,
and the copy Windows leaves under **Intermediate Certification Authorities**.

## When it goes wrong

| What you see | What it is |
|---|---|
| `No contesta nadie en https://…:11443` | The console is off, out of Developer Mode or with the portal disabled; or the address is not that one |
| `La consola no lo abre: HTTP …`, or the console says **Sign in to start this app** | Nobody is signed in on it: it happens after every restart. Sign in with the controller |
| Installing for the first time fails with `There is not enough space on the disk` or `-2147024784`, and there is space | A program's first installation goes through a small area of its own, 5 GB for all of them. Get in with the **seed**: the same command as in step 5 with a **lower** version and `-Semilla`, install that file, and then the full package |
| It opens and closes at once | `py smash4-xbox\tools\consola.py $xbox bajar traza.txt` brings its first words. If it says `no game and update folders`, the dump is missing: step 7 |
| `vkCreateInstance` fails with `VK_ERROR_INITIALIZATION_FAILED` in `smash.log` | `dxil.dll` is missing from the package, or is not Microsoft's 1.8.2502: repeat step 2 |
| `C1083: Cannot open compiler generated file: ''` while building Dozen | The folder's path is too long |
| It closes on its own in the middle of a game | Most likely it ran out of memory. Try `TTT2_SCALE=1`, and [open an issue](../../../issues) with `smash.log` and `traza.txt` |
| It looks wrong, or slow | Before anything else, a second session: the first one is always the worst. If it is still there, an issue, with the stage, the fighters and `smash.log` |

`py smash4-xbox\tools\consola.py $xbox bajar smash.log` brings the log of the last session to the current folder.
