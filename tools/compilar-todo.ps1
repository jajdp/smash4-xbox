# Los cuatro pasos de compilar para la consola, en su orden. Antes van preparar.ps1 y traducir.ps1.
# Cada uno en su propia PowerShell: el entorno de Visual Studio de uno no debe llegar al siguiente.
foreach ($paso in 'compilar-dependencias', 'compilar-vkshim', 'compilar-dozen', 'compilar-juego') {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot\$paso.ps1"
    if ($LASTEXITCODE) { exit $LASTEXITCODE }
}
