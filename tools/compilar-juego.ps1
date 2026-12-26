# Compila el juego para la consola: upstream\build-uwp\smash.exe.
#   compilar-juego.ps1              desde cero (casi todo el tiempo se va en el código del juego)
#   compilar-juego.ps1 -SoloNinja   solo lo que haya cambiado
param([switch]$SoloNinja)
. (Join-Path $PSScriptRoot 'comun.ps1')
Confirm-Ruta (Join-Path $generado 'sources.cmake') 'Antes va traducir.ps1.'
$embebedor = Join-Path $upstream 'build\runtime\spirv_embed.exe'
Confirm-Ruta $embebedor 'Antes va traducir.ps1.'
Confirm-Ruta (Join-Path $upstream 'build-deps-uwp\vkshim\vkshim.lib') 'Antes van compilar-dependencias.ps1 y compilar-vkshim.ps1.'
Confirm-Ruta (Join-Path $uwpdep 'lib\SDL3.lib') 'Antes va preparar.ps1.'
Import-VisualStudio 'x64 store'

$obra = Join-Path $upstream 'build-uwp'
if (-not $SoloNinja) {
    $u = $upstream -replace '\\', '/'
    $s = $uwpdep -replace '\\', '/'
    $opciones = @('-S', $upstream, '-B', $obra, '-G', 'Ninja',
        '-DCMAKE_SYSTEM_NAME=WindowsStore', '-DCMAKE_SYSTEM_VERSION=10.0', '-DCMAKE_BUILD_TYPE=Release',
        '-DCMAKE_C_COMPILER=clang-cl', '-DCMAKE_CXX_COMPILER=clang-cl',
        '-DCMAKE_POLICY_DEFAULT_CMP0091=NEW', '-DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreadedDLL',
        # WINAPI_FAMILY_APP: con clang-cl y Ninja, CMake no lo define solo; sin él, el código se compila como de
        # escritorio y es el enlazado el que muere pidiendo MessageBoxA. NOMINMAX: por std::min y std::max.
        # /EHsc: clang-cl trae las excepciones apagadas.
        '-DCMAKE_C_FLAGS=-DNOMINMAX -DWINAPI_FAMILY=WINAPI_FAMILY_APP',
        '-DCMAKE_CXX_FLAGS=-DNOMINMAX -DWINAPI_FAMILY=WINAPI_FAMILY_APP /EHsc',
        # /APPCONTAINER: sin ese bit en la cabecera, el paquete no se instala.
        '-DCMAKE_EXE_LINKER_FLAGS=/APPCONTAINER',
        "-DCAFE_DEPS_PREFIX=$u/build-deps-uwp/prefix", "-DCMAKE_PREFIX_PATH=$u/build-deps-uwp/prefix;$s",
        "-DCMAKE_INCLUDE_PATH=$s/include", "-DCMAKE_LIBRARY_PATH=$s/lib",
        # El SDL3 de uwp-dep viene sin los archivos de CMake: los pone este repositorio.
        "-DSDL3_DIR=$($repo -replace '\\', '/')/cmake/SDL3", "-DSDL3_UWP_DIR=$s",
        "-DVulkan_INCLUDE_DIR=$u/build-deps-uwp/prefix/include", "-DVulkan_LIBRARY=$u/build-deps-uwp/vkshim/vkshim.lib",
        "-DSMASH_GENERATED_DIR=$($generado -replace '\\', '/')",
        # Un programa de UWP no se puede ejecutar durante la compilación: se toma el que se hizo para el PC.
        "-DSPIRV_EMBED_HOST=$($embebedor -replace '\\', '/')")
    Invoke-Paso 'juego-1-configurar' { & cmake @opciones }
}
Invoke-Paso 'juego-2-compilar' { & ninja -C $obra smash }
Write-Host "listo: $obra\smash.exe" -ForegroundColor Green
