# Convierte el programa de tu volcado en código C++, que es lo que luego se compila para la consola.
#   traducir.ps1 -Update <la carpeta de tu actualización>
#
# Lo hace Smash4PC con sus propios guiones: construye en el PC sus bibliotecas y su traductor, y lo pasa por el
# programa del juego. No compila el juego para el PC: para jugarlo también ahí está su build-smash.ps1.
param([Parameter(Mandatory)][string]$Update)
. (Join-Path $PSScriptRoot 'comun.ps1')
$Update = $Update.TrimEnd('\', '"')           # la barra que deja el tabulador se come la comilla de cierre
Confirm-Ruta (Join-Path $upstream 'tools\windows\build-recomp.ps1') 'Antes va preparar.ps1.'
$rpx = Join-Path $Update 'code\cross_f.rpx'
Confirm-Ruta $rpx 'La actualización va descomprimida: una carpeta con code, content y meta dentro.'
if (-not (Select-String -LiteralPath (Join-Path $Update 'code\app.xml') -Pattern '0005000E10144F00' -Quiet)) {
    throw 'Esa no es la actualización de la versión americana (0005000E10144F00), que es la única con la que funciona.'
}
# Sus guiones llaman a Python por su nombre, y ese nombre puede no estar o ser el atajo a la tienda de Windows.
$python = Invoke-Python -c 'import sys; print(sys.executable)'
$env:PATH = "$(Split-Path -Parent $python);$env:PATH"

function Invoke-Smash4PC([string]$guion) {      # en su propio proceso, porque cambian el PATH
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$upstream\tools\windows\$guion.ps1"
}
if (-not (Test-Path -LiteralPath (Join-Path $upstream 'build-deps\prefix\lib\libvulkan-1.a'))) {
    Invoke-Paso 'traducir-1-bibliotecas' { Invoke-Smash4PC 'build-deps' }
}
Invoke-Paso 'traducir-2-traductor' { Invoke-Smash4PC 'build-recomp' }
$env:PATH = "$toolchain\llvm-mingw\bin;$toolchain\Ninja;$toolchain\CMake\bin;$env:PATH"
# Pasa a SPIR-V los sombreadores del propio Smash4PC. Para la consola se usa este, porque el suyo no se podría ejecutar.
Invoke-Paso 'traducir-3-sombreadores' { & ninja -C "$upstream\build" spirv_embed }
Invoke-Paso 'traducir-4-juego' { & "$upstream\build\recomp\cafe-recomp.exe" $rpx $generado --any-rpx }
Write-Host "listo: $generado" -ForegroundColor Green
