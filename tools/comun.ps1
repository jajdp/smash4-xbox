# Lo que comparten los demás guiones: las rutas y el entorno de Visual Studio. No se ejecuta solo.
#
# Sin configurar nada, todo va en una misma carpeta, la que contiene a este repositorio:
#
#   <raíz>\smash4-xbox\   este repositorio
#   <raíz>\toolchain\     llvm-mingw, Ninja y CMake                       \
#   <raíz>\upstream\      Smash4PC con patches\smash4pc-xbox.patch         |
#   <raíz>\mesa\          Mesa con patches\mesa-dozen-xbox.patch           |  los pone preparar.ps1
#   <raíz>\uwp-dep\       la SDL3 de worleydl/uwp-dep, hecha para UWP      |
#   <raíz>\vkshim\        el cargador de Vulkan de emelin2004/rpcs3-xbox  /
#   <raíz>\generated\     el código traducido de tu volcado: lo escribe traducir.ps1
#   <raíz>\paquetes\      los .msix que salen
#
# Cualquiera de ellas puede estar en otro sitio: es la variable de entorno del primer argumento de cada Get-Ruta.
$ErrorActionPreference = 'Stop'
(Get-Process -Id $PID).PriorityClass = 'BelowNormal'       # compila con todos los núcleos sin estorbar a lo demás

$repo = Split-Path -Parent $PSScriptRoot
$raiz = if ($env:SMASH4_RAIZ) { $env:SMASH4_RAIZ } else { Split-Path -Parent $repo }

function Get-Ruta([string]$variable, [string]$porDefecto) {
    $v = [Environment]::GetEnvironmentVariable($variable)
    if ($v) { $v.TrimEnd('\') } else { Join-Path $raiz $porDefecto }
}
$upstream  = Get-Ruta 'SMASH4_UPSTREAM'  'upstream'
$toolchain = Get-Ruta 'SMASH4_TOOLCHAIN' 'toolchain'
$generado  = Get-Ruta 'SMASH4_GENERATED' 'generated\smash'
$mesa      = Get-Ruta 'SMASH4_MESA'      'mesa'
$uwpdep    = Get-Ruta 'SMASH4_UWP_DEP'   'uwp-dep\x64'
$vkshim    = Get-Ruta 'SMASH4_VKSHIM'    'vkshim'
$paquetes  = Get-Ruta 'SMASH4_PKG'       'paquetes'
$prefijo   = Join-Path $upstream 'build-deps-uwp\prefix'     # las dependencias, para UWP
$registros = Join-Path $raiz 'registros'                     # lo que dice cada compilación

function Confirm-Ruta([string]$ruta, [string]$que) {
    if (-not (Test-Path -LiteralPath $ruta)) { throw "No está $ruta`n   $que" }
}

# Trae a esta sesión el entorno de Visual Studio: «x64 store» para lo que va a la consola, «x64» para lo que se queda
# en el PC.
function Import-VisualStudio([string]$cual) {
    $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
    Confirm-Ruta $vswhere 'Falta Visual Studio.'
    $vs = & $vswhere -latest -products '*' -property installationPath `
        -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 Microsoft.VisualStudio.Component.VC.Llvm.Clang
    if (-not $vs) { throw 'A Visual Studio le falta «C++ Clang Compiler for Windows»: se añade con su instalador.' }
    $bat = Join-Path $vs 'VC\Auxiliary\Build\vcvarsall.bat'
    & cmd.exe /c "`"$bat`" $cual >nul 2>&1 && set" | ForEach-Object {
        if ($_ -match '^([^=]+)=(.*)$') { Set-Item -Path "Env:$($Matches[1])" -Value $Matches[2] -EA SilentlyContinue }
    }
    if (-not $env:VCToolsInstallDir) { throw "vcvarsall.bat $cual no ha dejado su entorno: ¿tiene Visual Studio lo de UWP?" }
    # Con un ccache en el PATH, Meson lo usa sin preguntar y los PDB de MSVC fallan:
    # «C1083: Cannot open compiler generated file: ''».
    $limpio = $env:PATH -split ';' | Where-Object {
        $_ -and -not (Test-Path -LiteralPath "$_\ccache.exe" -EA SilentlyContinue) }
    $env:PATH = (@("$toolchain\Ninja", "$toolchain\CMake\bin") + $limpio) -join ';'
}

# Python 3, sea por su lanzador («py») o por su nombre.
function Invoke-Python {
    if (Get-Command py -EA SilentlyContinue) { & py -3 @args } else { & python @args }
}

# Ejecuta un paso guardando todo lo que dice en registros\<nombre>.log. Si falla, enseña lo que importa y se detiene.
function Invoke-Paso([string]$nombre, [scriptblock]$orden) {
    New-Item -ItemType Directory -Force $registros | Out-Null
    $registro = Join-Path $registros "$nombre.log"
    Write-Host "== $nombre" -ForegroundColor Cyan
    $t = [Diagnostics.Stopwatch]::StartNew()
    $antes = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'     # para la PowerShell de Windows, un simple aviso por stderr es un error
    $global:LASTEXITCODE = 0
    & $orden *>&1 | ForEach-Object { "$_" } | Out-File -FilePath $registro -Encoding utf8
    $codigo = $LASTEXITCODE
    $ErrorActionPreference = $antes
    if ($codigo) {
        $malas = @(Select-String -LiteralPath $registro -Pattern 'error|FAILED|undefined symbol' | Select-Object -First 8)
        if ($malas) { $malas | ForEach-Object { Write-Host "   $($_.Line)" } }
        else { Get-Content -LiteralPath $registro -Tail 12 | ForEach-Object { Write-Host "   $_" } }
        throw "$nombre ha fallado (código $codigo). Entero, en $registro"
    }
    Write-Host ('   bien, {0:N0} s' -f $t.Elapsed.TotalSeconds) -ForegroundColor Green
}
