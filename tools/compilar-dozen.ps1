# Compila Dozen, el controlador de Mesa que traduce Vulkan a Direct3D 12.
#   compilar-dozen.ps1               para la consola, desde cero
#   compilar-dozen.ps1 -Escritorio   para el PC: sirve para buscar aquí un fallo de dibujo sin ir y volver a la consola
#   ... -SoloNinja                   solo lo que haya cambiado
#
# La idea de compilarlo así para la consola es de rpcs3-xbox, que lo hace desde Linux con un compilador cruzado: NO se
# marca el código como de la familia APP. Mesa se compila como código normal de Windows, y lo que mantiene las DLL
# prohibidas (user32, gdi32, shell32) fuera de su tabla de importaciones es src\mesa_sysstubs.c. Cuenta esa tabla.
param([switch]$SoloNinja, [switch]$Escritorio)
. (Join-Path $PSScriptRoot 'comun.ps1')
Confirm-Ruta (Join-Path $mesa 'meson.build') 'Antes va preparar.ps1.'
$obra = Join-Path $mesa $(if ($Escritorio) { 'build-pc' } else { 'build-uwp' })
$mias = Join-Path $mesa 'uwp'
New-Item -ItemType Directory -Force $mias | Out-Null

# «x64 store» y no «x64»: es lo que enlaza el CRT del contenedor (VCRUNTIME140_APP.dll). Con el de escritorio la DLL
# sale igual, pero en la consola LoadPackagedLibrary contesta 126, «no se encuentra el módulo», y no dice cuál.
Import-VisualStudio $(if ($Escritorio) { 'x64' } else { 'x64 store' })
# El de «store» deja fuera de LIB la carpeta um\x64 del SDK, y ahí vive d3d12.lib.
$sdk = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\Lib\*\um\x64\d3d12.lib" -EA SilentlyContinue |
    Sort-Object FullName | Select-Object -Last 1
if (-not $sdk) { throw 'No encuentro d3d12.lib: falta el Windows SDK.' }
$env:LIB = "$($sdk.Directory.FullName);$env:LIB"

# Meson y lo que piden los generadores de Mesa, en un entorno de Python propio.
$venv = Join-Path $mias 'venv-meson'
if (-not (Test-Path -LiteralPath "$venv\Scripts\meson.exe")) {
    Invoke-Paso 'dozen-0-meson' {
        Invoke-Python -m venv $venv
        if ($LASTEXITCODE -eq 0) {
            & "$venv\Scripts\python.exe" -m pip install meson==1.12.1 mako==1.4.3 packaging==26.3 pyyaml==6.0.3
        }
    }
}
$env:PATH = "$venv\Scripts;$env:PATH"
$env:CC = $env:CXX = if ($Escritorio) { 'cl' } else { 'clang-cl' }

if (-not $SoloNinja) {
    $opciones = @('--buildtype=release',
        '-Dvulkan-drivers=microsoft-experimental', '-Dgallium-drivers=', '-Dopengl=false',
        '-Dgles1=disabled', '-Dgles2=disabled', '-Degl=disabled', '-Dglx=disabled', '-Dplatforms=windows',
        '-Dllvm=disabled', '-Dzlib=disabled', '-Dzstd=disabled', '-Dexpat=disabled', '-Dbuild-tests=false',
        '-Dmicrosoft-clc=disabled', '-Dspirv-to-dxil=false', '-Dvideo-codecs=',
        # La caché de Mesa en disco usa CreateFileW, que no se puede llevar a un paquete. El juego guarda la suya.
        '-Dshader-cache=disabled')
    if (-not $Escritorio) {
        Copy-Item -LiteralPath (Join-Path $repo 'src\mesa_sysstubs.c'), (Join-Path $repo 'src\mesa_uwp_compat.h') -Destination $mias -Force
        # /MD: sin él, el objeto pide el CRT estático, que en UWP no existe («LNK1104: libcmt.lib»).
        Invoke-Paso 'dozen-1-sustitutos' { & clang-cl /c /O2 /MD /nologo "/Fo$mias\mesa_sysstubs.obj" "$mias\mesa_sysstubs.c" }

        # Tiene que ser un «cross file»: un programa de UWP no se puede lanzar desde el escritorio, y con un «native file»
        # Meson lo intenta para probar el compilador («Executables created by c compiler clang-cl are not runnable»).
        $m = $mias -replace '\\', '/'
        @"
# Lo escribe compilar-dozen.ps1 en cada configuracion.
[binaries]
c = 'clang-cl'
cpp = 'clang-cl'
ar = 'llvm-lib'
windres = 'rc'
pkg-config = 'false'

[built-in options]
# mesa_uwp_compat.h entra a la fuerza en todos: Mesa usa intrinsecos _Interlocked* que clang-cl no declara.
c_args = ['-DNOMINMAX', '-Wno-error', '/FI$m/mesa_uwp_compat.h']
cpp_args = ['-DNOMINMAX', '-Wno-error', '/FI$m/mesa_uwp_compat.h']
# WindowsApp.lib trae las funciones de sistema en UWP. Si falta, Meson dice que no encuentra d3d12.
c_link_args = ['$m/mesa_sysstubs.obj', 'WindowsApp.lib']
cpp_link_args = ['$m/mesa_sysstubs.obj', 'WindowsApp.lib']
b_vscrt = 'md'

[host_machine]
system = 'windows'
cpu_family = 'x86_64'
cpu = 'x86_64'
endian = 'little'
"@ | Set-Content -LiteralPath (Join-Path $mias 'cross-uwp.ini') -Encoding ascii
        $opciones += "--cross-file=$mias\cross-uwp.ini"
    }
    if (Test-Path -LiteralPath $obra) { $opciones = @('--wipe') + $opciones }
    Push-Location $mesa
    try { Invoke-Paso 'dozen-2-configurar' { & meson setup (Split-Path -Leaf $obra) @opciones } } finally { Pop-Location }
}
Invoke-Paso 'dozen-3-compilar' { & ninja -C $obra }
$dll = "$obra\src\microsoft\vulkan"
Write-Host "lista: $dll\vulkan_dzn.dll" -ForegroundColor Green
if ($Escritorio) {
    Copy-Item -LiteralPath (Join-Path $mias 'dxil.dll') -Destination $dll -Force     # la busca a su lado
    Write-Host "Para que un programa la use: `$env:VK_DRIVER_FILES = '$dll\dzn_devenv_icd.x86_64.json'"
}
