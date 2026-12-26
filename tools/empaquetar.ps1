# Arma y firma el paquete que se instala en la consola: paquetes\Smash4-Recomp-<version>.msix
#   empaquetar.ps1 -Version 0.4.0.0
#   empaquetar.ps1 -Version 0.4.0.0 -Semilla     el paquete mínimo de src\semilla.cpp; solo si la consola dice que no
#                                                hay sitio la primera vez
#
# La versión tiene que subir en cada paquete nuevo: la consola no acepta otro contenido con la misma, ni una más baja.
param(
    [Parameter(Mandatory)][ValidatePattern('^\d+\.\d+\.\d+\.\d+$')][string]$Version,
    # El certificado de firma: su asunto («CN=...») o su huella. Con uno solo para firmar código no hace falta decirlo.
    [string]$Certificado = $env:SMASH4_CERT,
    # La carpeta con el manifiesto y Assets\. Los mosaicos que falten los dibuja tools\mosaicos.py.
    [string]$Paquete,
    [switch]$Semilla
)
. (Join-Path $PSScriptRoot 'comun.ps1')
if (-not $Paquete) { $Paquete = Join-Path $repo 'package' }
Import-VisualStudio 'x64 store'

# --- con qué se firma ------------------------------------------------------------------------------------------------
$mios = @(Get-ChildItem Cert:\CurrentUser\My -CodeSigningCert | Where-Object { $_.HasPrivateKey -and $_.NotAfter -gt (Get-Date) })
if ($Certificado) { $mios = @($mios | Where-Object { $_.Subject -eq $Certificado -or $_.Thumbprint -eq $Certificado }) }
if ($mios.Count -eq 0) { throw 'No hay ningún certificado con el que firmar. La guía de instalación dice cómo se crea uno.' }
if ($mios.Count -gt 1) {
    $mios | ForEach-Object { Write-Host "   $($_.Subject)   $($_.Thumbprint)" }
    throw 'Hay varios certificados de firma: elige uno con -Certificado «CN=...» o con su huella.'
}
$cert = $mios[0]

# --- el ejecutable ---------------------------------------------------------------------------------------------------
if ($Semilla) {
    $obra = Join-Path $upstream 'build-deps-uwp\semilla'
    New-Item -ItemType Directory -Force $obra | Out-Null
    $exe = Join-Path $obra 'smash.exe'       # el nombre que pide el manifiesto
    # Compilar y enlazar por separado, nombrando las bibliotecas de UWP: clang-cl por su cuenta busca las de escritorio.
    Invoke-Paso 'semilla-1-compilar' {
        & clang-cl /c /O2 /MD /nologo /DWINAPI_FAMILY=WINAPI_FAMILY_APP "/Fo$obra\semilla.obj" (Join-Path $repo 'src\semilla.cpp') }
    Invoke-Paso 'semilla-2-enlazar' {
        & lld-link /nologo /machine:x64 '/subsystem:windows,10.0' /appcontainer /dynamicbase /nxcompat "/out:$exe" `
            "$obra\semilla.obj" WindowsApp.lib msvcrt.lib vcruntime.lib ucrt.lib }
    $archivos = @($exe)
} else {
    $exe = Join-Path $upstream 'build-uwp\smash.exe'
    # dxil.dll no la construye Mesa: es la de Microsoft. Sin ella, Dozen contesta VK_ERROR_INITIALIZATION_FAILED al
    # crear la instancia y no dice por qué. La del SDK de Windows no sirve en la consola: tiene que ser esta.
    $archivos = @($exe, (Join-Path $uwpdep 'bin\SDL3.dll'),
        (Join-Path $prefijo 'bin\shaderc_shared.dll'), (Join-Path $prefijo 'bin\SPIRV-Tools-shared.dll'),
        (Join-Path $mesa 'build-uwp\src\microsoft\vulkan\vulkan_dzn.dll'), (Join-Path $mesa 'uwp\dxil.dll'))
}
foreach ($a in $archivos) { Confirm-Ruta $a 'Falta una pieza del paquete: repasa los pasos anteriores.' }
# Un ejecutable sin ese bit da un paquete que no se instala, y la consola no dice que sea por eso.
if (-not (& dumpbin /HEADERS $exe | Select-String -Pattern 'App Container' -Quiet)) {
    throw "$exe no está enlazado con /APPCONTAINER"
}

# --- el montaje ------------------------------------------------------------------------------------------------------
$manifiesto = @('AppxManifest.xml', 'Package.appxmanifest' | ForEach-Object { Join-Path $Paquete $_ } |
    Where-Object { Test-Path -LiteralPath $_ })[0]
if (-not $manifiesto) { throw "No hay manifiesto en $Paquete" }
$nombre = "Smash4-Recomp-$Version" + $(if ($Semilla) { '-semilla' })
$montaje = Join-Path $paquetes "montaje\$nombre"
New-Item -ItemType Directory -Force (Join-Path $montaje 'Assets') | Out-Null
[xml]$x = Get-Content -LiteralPath $manifiesto -Raw -Encoding utf8
$x.Package.Identity.Version = $Version
$x.Package.Identity.Publisher = $cert.Subject
$x.Save((Join-Path $montaje 'AppxManifest.xml'))
Copy-Item (Join-Path $Paquete 'Assets\*.png') (Join-Path $montaje 'Assets') -Force
Invoke-Paso 'mosaicos' { Invoke-Python (Join-Path $PSScriptRoot 'mosaicos.py') (Join-Path $montaje 'Assets') }
Copy-Item -LiteralPath $archivos -Destination $montaje -Force

# --- empaquetar y firmar ---------------------------------------------------------------------------------------------
$msix = Join-Path $paquetes "$nombre.msix"
Invoke-Paso 'empaquetar' { & makeappx pack /o /d $montaje /p $msix }
Invoke-Paso 'firmar' { & signtool sign /fd SHA256 /sha1 $cert.Thumbprint $msix }
Write-Host ('listo: {0}  ({1:N1} MB), firmado por {2}' -f $msix, ((Get-Item -LiteralPath $msix).Length / 1MB), $cert.Subject) -ForegroundColor Green
