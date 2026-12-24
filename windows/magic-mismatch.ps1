[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$Path = "",
    [switch]$Recursive,
    [switch]$Quiet,
    [switch]$Help
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Show-Help {
    @"
Uso: .\windows\magic-mismatch.ps1 [opciones] <archivo_o_directorio>

Opciones:
  -Recursive        Escanea subdirectorios
  -Quiet            Salida minima (OK / WARN)
  -Help             Muestra esta ayuda

Codigos de salida:
  0  Sin discrepancias
  1  Error de uso o ruta invalida
  2  Discrepancia detectada
"@
}

if ($Help) {
    Show-Help
    exit 0
}

if ([string]::IsNullOrWhiteSpace($Path)) {
    [Console]::Error.WriteLine("Error: falta archivo o directorio.")
    exit 1
}

if (-not (Test-Path -LiteralPath $Path)) {
    [Console]::Error.WriteLine("Error: no existe $Path")
    exit 1
}

function Read-MagicHex {
    param([string]$FilePath)
    $buffer = New-Object byte[] 16
    $stream = [System.IO.File]::OpenRead($FilePath)
    try {
        $read = $stream.Read($buffer, 0, 16)
        if ($read -le 0) { return "" }
        $bytes = $buffer[0..($read - 1)]
        return ([System.BitConverter]::ToString($bytes) -replace "-", "").ToLowerInvariant()
    }
    finally {
        $stream.Dispose()
    }
}

function Get-DetectedType {
    param([string]$Hex)
    if ($Hex -like "7f454c46*") { return "elf" }
    if ($Hex -like "4d5a*") { return "pe-exe" }
    if ($Hex -like "25504446*") { return "pdf" }
    if ($Hex -like "89504e470d0a1a0a*") { return "png" }
    if ($Hex -like "ffd8ff*") { return "jpg" }
    if ($Hex -like "504b0304*") { return "zip-container" }
    if ($Hex -like "2321*") { return "script" }
    return "unknown"
}

function Test-Mismatch {
    param(
        [string]$Ext,
        [string]$Detected
    )
    if ($Detected -eq "unknown") { return $false }

    switch ($Ext) {
        "pdf"              { return ($Detected -ne "pdf") }
        "png"              { return ($Detected -ne "png") }
        { $_ -in @("jpg", "jpeg") } { return ($Detected -ne "jpg") }
        { $_ -in @("zip", "docx") } { return ($Detected -ne "zip-container") }
        { $_ -in @("exe", "dll") }  { return ($Detected -ne "pe-exe") }
        { $_ -in @("sh", "py") }    { return ($Detected -ne "script") }
        { $_ -in @("txt", "log") }  { return ($Detected -in @("elf", "pe-exe", "pdf", "zip-container")) }
        default            { return $false }
    }
}

$targetItem = Get-Item -LiteralPath $Path -Force
$files = New-Object System.Collections.Generic.List[System.IO.FileInfo]

if (-not $targetItem.PSIsContainer) {
    $files.Add($targetItem)
}
else {
    $searchOption = if ($Recursive) { [System.IO.SearchOption]::AllDirectories } else { [System.IO.SearchOption]::TopDirectoryOnly }
    try {
        foreach ($f in [System.IO.Directory]::EnumerateFiles($targetItem.FullName, "*", $searchOption)) {
            $files.Add((New-Object System.IO.FileInfo($f)))
        }
    }
    catch {
        [Console]::Error.WriteLine("Error al enumerar archivos: $($_.Exception.Message)")
        exit 1
    }
}

$scanned = 0
$mismatches = New-Object System.Collections.Generic.List[string]

foreach ($file in $files) {
    if ($file.Length -le 0) { continue }
    $ext = $file.Extension.TrimStart(".").ToLowerInvariant()
    if ([string]::IsNullOrEmpty($ext)) { continue }

    try {
        $hex = Read-MagicHex -FilePath $file.FullName
    }
    catch {
        continue
    }

    $detected = Get-DetectedType -Hex $hex
    $scanned++

    if (Test-Mismatch -Ext $ext -Detected $detected) {
        $mismatches.Add("$($file.FullName) (.$ext -> $detected)")
    }
}

if ($Quiet) {
    if ($mismatches.Count -gt 0) {
        Write-Output "WARN"
        exit 2
    }
    Write-Output "OK"
    exit 0
}

Write-Output "Revisados: $scanned | Discrepancias: $($mismatches.Count)"
foreach ($m in $mismatches) {
    Write-Output "  [!] $m"
}

if ($mismatches.Count -gt 0) {
    exit 2
}
exit 0
