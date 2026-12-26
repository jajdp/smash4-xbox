# Compila el sustituto del cargador de Vulkan: vkshim.lib. Una sola vez, después de las dependencias.
#
# En una consola no hay vulkan-1.dll, y el cargador de Khronos busca los controladores en el registro de Windows, que
# un programa empaquetado no puede leer. El de rpcs3-xbox (GPL-2.0) carga Dozen del propio paquete y le pasa cada
# llamada. Se usa tal cual lo baja preparar.ps1: aquí no hay ni una línea suya.
. (Join-Path $PSScriptRoot 'comun.ps1')
Confirm-Ruta (Join-Path $vkshim 'vkshim.cpp') 'Antes va preparar.ps1.'
$cabeceras = Join-Path $prefijo 'include'
Confirm-Ruta (Join-Path $cabeceras 'vulkan\vulkan_core.h') 'Antes va compilar-dependencias.ps1.'
Import-VisualStudio 'x64 store'

$obra = Join-Path $upstream 'build-deps-uwp\vkshim'
New-Item -ItemType Directory -Force $obra | Out-Null
Invoke-Paso 'vkshim-1-generar' {
    Invoke-Python (Join-Path $vkshim 'gen_vkshim.py') "$obra\vkshim_thunks.c" "$cabeceras\vulkan\vulkan_core.h" }
# Los saltos van en ensamblador AT&T, que es el que supone clang; clang-cl supone el de Intel y se planta en «%rip».
Invoke-Paso 'vkshim-2-saltos' {
    & clang --target=x86_64-pc-windows-msvc -O2 -c "$obra\vkshim_thunks.c" -o "$obra\vkshim_thunks.obj" }
Invoke-Paso 'vkshim-3-cargador' {
    & clang-cl /c /O2 /MD /EHsc /nologo "/I$cabeceras" "/Fo$obra\vkshim.obj" (Join-Path $vkshim 'vkshim.cpp') }
Invoke-Paso 'vkshim-4-biblioteca' {
    & llvm-lib /nologo "/out:$obra\vkshim.lib" "$obra\vkshim_thunks.obj" "$obra\vkshim.obj" }
Write-Host "lista: $obra\vkshim.lib" -ForegroundColor Green
