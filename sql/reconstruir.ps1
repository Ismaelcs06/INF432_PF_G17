# Reconstrucción inicial de OlistDW en una instancia sin esa base.
# No toca la base existente. Ejecútalo en PowerShell desde cualquier carpeta:
# .\sql\reconstruir.ps1 -Servidor 'EQUIPO\INSTANCIA'
param(
    [Parameter(Mandatory=$true)]
    [string]$Servidor,
    [switch]$Existente
)
$ErrorActionPreference = 'Stop'
$SqlDir = $PSScriptRoot
$RepoDir = Split-Path -Parent $SqlDir
$CsvDir = Join-Path $RepoDir 'data\source\staging\list'
$ZipFile = Join-Path $RepoDir 'data\raw\archive.zip'
$JsonFile = Join-Path $RepoDir 'data\raw\ibge_states.json'

if (-not (Get-Command sqlcmd -ErrorAction SilentlyContinue)) {
    throw 'Falta sqlcmd. Instala las herramientas de línea de comandos de SQL Server.'
}
$required = @('olist_orders_dataset.csv','olist_order_items_dataset.csv','olist_customers_dataset.csv',
    'olist_products_dataset.csv','olist_sellers_dataset.csv','product_category_name_translation.csv')
if (-not (Test-Path -LiteralPath $JsonFile -PathType Leaf)) {
    throw "Falta $JsonFile."
}
if (-not (Test-Path -LiteralPath $ZipFile -PathType Leaf)) {
    throw "Falta $ZipFile. Comprueba que el ZIP original esté en data\raw."
}

# Extraer únicamente los seis CSV utilizados si faltan. Los archivos existentes
# no se sobrescriben y se verifican frente al ZIP para evitar cargar otra versión.
Add-Type -AssemblyName System.IO.Compression.FileSystem
if (-not (Test-Path -LiteralPath $CsvDir -PathType Container)) {
    New-Item -ItemType Directory -Path $CsvDir -Force | Out-Null
}
$zip = [System.IO.Compression.ZipFile]::OpenRead($ZipFile)
try {
    foreach ($file in $required) {
        $entry = $zip.GetEntry($file)
        if ($null -eq $entry) { throw "El ZIP no contiene $file." }
        $destino = Join-Path $CsvDir $file
        if (-not (Test-Path -LiteralPath $destino -PathType Leaf)) {
            Write-Host "Extrayendo $file"
            [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $destino, $false)
        }
        $hash = [System.Security.Cryptography.SHA256]::Create()
        $streamZip = $null
        $streamArchivo = $null
        try {
            $streamZip = $entry.Open()
            $hashZip = [BitConverter]::ToString($hash.ComputeHash($streamZip))
            $streamArchivo = [System.IO.File]::OpenRead($destino)
            $hashArchivo = [BitConverter]::ToString($hash.ComputeHash($streamArchivo))
        }
        finally {
            if ($null -ne $streamZip) { $streamZip.Dispose() }
            if ($null -ne $streamArchivo) { $streamArchivo.Dispose() }
            $hash.Dispose()
        }
        if ($hashZip -ne $hashArchivo) {
            throw "El CSV $destino difiere del ZIP. Muévelo fuera de staging y vuelve a ejecutar."
        }
    }
}
finally {
    $zip.Dispose()
}
Write-Host 'Fuentes preparadas y verificadas.'

# Por defecto se instala en una instancia sin OlistDW. -Existente actualiza el modelo G17.
$csvLiteral = $CsvDir.Replace("'", "''")
$jsonLiteral = $JsonFile.Replace("'", "''")
$archivoSql = if ($Existente) { 'instalar_y_cargar.sql' } else { 'ejecutar_todo.sql' }
$rutaCsvAnterior = [Environment]::GetEnvironmentVariable('G17RutaCSV', 'Process')
$rutaJsonAnterior = [Environment]::GetEnvironmentVariable('G17RutaJSON', 'Process')
Push-Location $SqlDir
try {
    # sqlcmd hereda estas variables sin tener que escapar espacios en argumentos -v.
    [Environment]::SetEnvironmentVariable('G17RutaCSV', $csvLiteral, 'Process')
    [Environment]::SetEnvironmentVariable('G17RutaJSON', $jsonLiteral, 'Process')
    & sqlcmd -S $Servidor -E -b -f 65001 -i $archivoSql
    if ($LASTEXITCODE -ne 0) { throw 'Falló la carga. Revisa el mensaje anterior.' }
}
finally {
    [Environment]::SetEnvironmentVariable('G17RutaCSV', $rutaCsvAnterior, 'Process')
    [Environment]::SetEnvironmentVariable('G17RutaJSON', $rutaJsonAnterior, 'Process')
    Pop-Location
}
Write-Host 'Carga terminada. Verifica los conteos con sql/04_consultas/20_verificacion.sql.'
