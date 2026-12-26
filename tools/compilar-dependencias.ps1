# Construye para UWP las bibliotecas de terceros del juego, en upstream\build-deps-uwp\prefix. Una sola vez.
# Es la variante para la consola de tools\windows\build-deps.ps1 de Smash4PC, que las hace para el escritorio.
#
# En qué se diferencia, y por qué:
#  - CMAKE_SYSTEM_NAME=WindowsStore: la forma de CMake de compilar para UWP.
#  - clang-cl en vez de mingw: hace falta el ABI de MSVC, y las cabeceras de mingw traen <unistd.h> y compañía,
#    que es justo lo que no debe haber.
#  - MultiThreadedDLL en todas: en UWP no existe el CRT estático («lld-link: could not open 'libcmt.lib'») y no se
#    pueden mezclar los dos en un mismo enlazado. shaderc fija el suyo por su cuenta: SHADERC_ENABLE_SHARED_CRT.
#  - SDL no se compila: el de UWP viene hecho en worleydl/uwp-dep.
. (Join-Path $PSScriptRoot 'comun.ps1')
$tercero = Join-Path $upstream 'third_party'
Confirm-Ruta (Join-Path $tercero 'shaderc\CMakeLists.txt') 'Antes va traducir.ps1, que es cuando se descargan.'
Import-VisualStudio 'x64 store'

function Build-Dependencia([string]$nombre, [string]$fuente, [string[]]$opciones) {
    $obra = Join-Path $upstream "build-deps-uwp\$nombre"
    Invoke-Paso "dependencia-$nombre" {
        & cmake -S $fuente -B $obra -G Ninja -DCMAKE_SYSTEM_NAME=WindowsStore '-DCMAKE_SYSTEM_VERSION=10.0' `
            -DCMAKE_BUILD_TYPE=Release "-DCMAKE_INSTALL_PREFIX=$prefijo" "-DCMAKE_PREFIX_PATH=$prefijo" `
            -DCMAKE_C_COMPILER=clang-cl -DCMAKE_CXX_COMPILER=clang-cl `
            -DCMAKE_C_FLAGS=-DNOMINMAX -DCMAKE_CXX_FLAGS=-DNOMINMAX `
            -DCMAKE_POLICY_DEFAULT_CMP0091=NEW -DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreadedDLL @opciones
        if ($LASTEXITCODE -eq 0) { & cmake --build $obra --target install }
    }
}

Build-Dependencia 'zlib' (Join-Path $tercero 'zlib') @('-DZLIB_BUILD_EXAMPLES=OFF')
Build-Dependencia 'zstd' (Join-Path $tercero 'zstd\build\cmake') @('-DZSTD_BUILD_PROGRAMS=OFF', '-DZSTD_BUILD_TESTS=OFF',
    '-DZSTD_BUILD_SHARED=OFF')
Build-Dependencia 'Vulkan-Headers' (Join-Path $tercero 'Vulkan-Headers') @()
Build-Dependencia 'shaderc' (Join-Path $tercero 'shaderc') @('-DSHADERC_ENABLE_SHARED_CRT=ON',
    '-DSHADERC_SKIP_TESTS=ON', '-DSHADERC_SKIP_EXAMPLES=ON', '-DSHADERC_SKIP_EXECUTABLES=ON',
    '-DSHADERC_SKIP_COPYRIGHT_CHECK=ON', '-DSHADERC_ENABLE_WERROR_COMPILE=OFF',
    "-DSHADERC_GLSLANG_DIR=$tercero\glslang", "-DSHADERC_SPIRV_HEADERS_DIR=$tercero\spirv-headers",
    "-DSHADERC_SPIRV_TOOLS_DIR=$tercero\spirv-tools", '-DSPIRV_SKIP_TESTS=ON', '-DSPIRV_SKIP_EXECUTABLES=ON',
    '-DSPIRV_WERROR=OFF', '-DENABLE_GLSLANG_BINARIES=OFF')
Write-Host "listas en $prefijo" -ForegroundColor Green
