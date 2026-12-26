# Baja todo lo que la receta necesita y no está en este repositorio, en las versiones con las que está probada, y
# aplica los dos parches. Son unos 330 MB de descarga y 3 GB en el disco. Se puede repetir: lo que ya está hecho lo
# deja como está. No baja nada del juego.
. (Join-Path $PSScriptRoot 'comun.ps1')
if (-not (Get-Command git -EA SilentlyContinue)) { throw 'Falta Git: https://git-scm.com/downloads/win' }
$descargas = Join-Path $raiz 'descargas'

# Un archivo, comprobado por su SHA-256.
function Get-Archivo([string]$url, [string]$destino, [string]$huella) {
    if (-not (Test-Path -LiteralPath $destino)) {
        New-Item -ItemType Directory -Force (Split-Path -Parent $destino) | Out-Null
        & curl.exe --fail -sSL -o "$destino.parte" $url
        if ($LASTEXITCODE) { throw "No se ha podido bajar $url" }
        Move-Item -LiteralPath "$destino.parte" $destino -Force
    }
    $es = (Get-FileHash -LiteralPath $destino -Algorithm SHA256).Hash
    if ($es -ne $huella) { throw "$destino no es el archivo que se esperaba (SHA-256 $es): apártalo y repite." }
}

# Un .zip, descomprimido en su sitio. $dentro es la carpeta que trae por dentro, si trae una.
function Get-Herramienta([string]$nombre, [string]$url, [string]$huella, [string]$dentro) {
    $destino = Join-Path $toolchain $nombre
    if (Test-Path -LiteralPath $destino) { Write-Host "$nombre ya estaba"; return }
    Get-Archivo $url "$descargas\$nombre.zip" $huella
    New-Item -ItemType Directory -Force "$descargas\$nombre", $toolchain | Out-Null
    & "$env:SystemRoot\System32\tar.exe" -xf "$descargas\$nombre.zip" -C "$descargas\$nombre"
    if ($LASTEXITCODE) { throw "No se ha podido descomprimir $nombre.zip" }
    Move-Item -LiteralPath "$descargas\$nombre$dentro" $destino
    Write-Host "$nombre listo"
}

# Un repositorio en un commit concreto, sin su historia, y con nuestro parche si lo lleva. Guarda una copia del parche
# aplicado: si una versión nueva de la receta trae otro, quita aquel y pone este, sin volver a bajar nada.
function Get-Arbol([string]$destino, [string]$url, [string]$commit, [string]$parche) {
    $nombre = Split-Path -Leaf $destino
    $nuevo = if ($parche) { Join-Path $repo "patches\$parche" }
    if (Test-Path -LiteralPath $destino) {
        if ((& git -C $destino rev-parse HEAD) -ne $commit) { throw "$destino ya existe y no es la versión que se espera ($commit): apártala y repite." }
        $aplicado = "$destino\.git\parche-aplicado.patch"
        if ($nuevo -and (Get-FileHash -LiteralPath $aplicado).Hash -ne (Get-FileHash -LiteralPath $nuevo).Hash) {
            Invoke-Paso "actualizar-$nombre" {
                & git -C $destino apply --reverse --whitespace=nowarn $aplicado
                if ($LASTEXITCODE -eq 0) { & git -C $destino apply --whitespace=nowarn $nuevo }
            }
            Copy-Item -LiteralPath $nuevo $aplicado -Force
        } else { Write-Host "$nombre ya estaba" }
        return
    }
    $previo = "$destino.a-medias"          # hasta que no está entero no se llama como debe
    if (Test-Path -LiteralPath $previo) { throw "Quedó a medias $previo de otra vez: apártala y repite." }
    Invoke-Paso "preparar-$nombre" {
        & git init -q $previo
        & git -C $previo fetch -q --depth 1 $url $commit
        if ($LASTEXITCODE -eq 0) { & git -C $previo -c advice.detachedHead=false checkout -q FETCH_HEAD }
        if ($LASTEXITCODE -eq 0 -and $nuevo) { & git -C $previo apply --whitespace=nowarn $nuevo }
    }
    if ($nuevo) { Copy-Item -LiteralPath $nuevo "$previo\.git\parche-aplicado.patch" }
    Move-Item -LiteralPath $previo $destino
}

Get-Herramienta 'llvm-mingw' 'https://github.com/mstorsjo/llvm-mingw/releases/download/20260616/llvm-mingw-20260616-ucrt-x86_64.zip' `
    'B9B68A4D276E16FA25802AABA458E4638F64B3884C290AACCDC2D87083B6CA35' '\llvm-mingw-20260616-ucrt-x86_64'
Get-Herramienta 'Ninja' 'https://github.com/ninja-build/ninja/releases/download/v1.13.2/ninja-win.zip' `
    '07FC8261B42B20E71D1720B39068C2E14FFCEE6396B76FB7A795FB460B78DC65' ''
Get-Herramienta 'CMake' 'https://github.com/Kitware/CMake/releases/download/v4.3.3/cmake-4.3.3-windows-x86_64.zip' `
    '935ADE9E5E8723583C07F44C5592CEA2A1C8F65C56CA7E07B34C025C880E0BD6' '\cmake-4.3.3-windows-x86_64'

Get-Arbol $upstream 'https://github.com/josiahg2502-glitch/Smash4PC' '760bd35d77da7dc428effe4a7dd058ba173571e5' 'smash4pc-xbox.patch'
Get-Arbol $mesa 'https://gitlab.freedesktop.org/mesa/mesa.git' 'a44c011e2d745b7b0aa9eca84c4fe545c2888231' 'mesa-dozen-xbox.patch'
# La rama «dawn-dev» de uwp-dep: es la que trae SDL3. La principal solo tiene SDL2.
Get-Arbol (Split-Path -Parent $uwpdep) 'https://github.com/worleydl/uwp-dep' 'efa294f8a18094f283174e5bc9b7813d2d5ec077' ''

# Dos cabeceras que Smash4PC usa y no trae (https://github.com/josiahg2502-glitch/Smash4PC/issues/11).
$stb = 'https://raw.githubusercontent.com/nothings/stb/f0569113c93ad095470c54bf34a17b36646bbbb5'
Get-Archivo "$stb/stb_image.h" "$upstream\third_party\stb\stb_image.h" '594C2FE35D49488B4382DBFAEC8F98366DEFCA819D916AC95BECF3E75F4200B3'
Get-Archivo "$stb/stb_truetype.h" "$upstream\third_party\stb\stb_truetype.h" 'ECD30B05E0DD4FEA3A13C26810DD9E1992DC379049482C393D5A19E6B5090AAB'

# El sustituto del cargador de Vulkan, de rpcs3-xbox (GPL-2.0).
$shim = 'https://raw.githubusercontent.com/emelin2004/rpcs3-xbox/b151468b435f3d06b475fe9c4264904dd0670868/uwp/vkshim'
Get-Archivo "$shim/gen_vkshim.py" "$vkshim\gen_vkshim.py" 'F020D261CD81D2FB35CA10C113F00B5D8452390E1483169E36FC6F77DC3EA392'
Get-Archivo "$shim/vkshim.cpp" "$vkshim\vkshim.cpp" '31D236E5C6B61DD452AA4660F621EDC33F3770A19A0A74CBAD71D86009E8E6BA'

# dxil.dll, de Microsoft: Dozen la pide para firmar cada sombreador.
if (-not (Test-Path -LiteralPath "$mesa\uwp\dxil.dll")) {
    Get-Archivo 'https://github.com/microsoft/DirectXShaderCompiler/releases/download/v1.8.2502/dxc_2025_02_20.zip' `
        "$descargas\dxc.zip" '70B1913A1BFCE4A3E1A5311D16246F4ECDF3A3E613ABEC8AA529E57668426F85'
    New-Item -ItemType Directory -Force "$descargas\dxc", "$mesa\uwp" | Out-Null
    & "$env:SystemRoot\System32\tar.exe" -xf "$descargas\dxc.zip" -C "$descargas\dxc"
    if ($LASTEXITCODE) { throw 'No se ha podido descomprimir dxc.zip' }
    Copy-Item -LiteralPath "$descargas\dxc\bin\x64\dxil.dll" "$mesa\uwp\dxil.dll"
}
Write-Host "todo listo en $raiz. La carpeta «descargas» ya no hace falta." -ForegroundColor Green
