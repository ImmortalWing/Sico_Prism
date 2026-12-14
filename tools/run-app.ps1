<#
.SYNOPSIS
  Build and optionally run a Sico Prism reference app (gallery or converter).

.PARAMETER App
  Target app name under ./apps/: 'gallery' or 'converter'.

.PARAMETER BuildOnly
  Only compile the .sico source to .wasm without launching sico-runner.

.PARAMETER Fuel
  Fuel budget passed to sico-runner. Defaults to 8000000000 (~100s interactive window).

.PARAMETER SicoRoot
  Path to the sibling sico repository. Defaults to ../sico.

.EXAMPLE
  .\tools\run-app.ps1 -App gallery
  .\tools\run-app.ps1 -App converter -BuildOnly
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('gallery', 'converter')]
    [string]$App,

    [switch]$BuildOnly,

    [long]$Fuel = 8000000000,

    [string]$SicoRoot = ''
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)

$prismRoot = (Resolve-Path (Split-Path -Parent $PSScriptRoot)).Path
if ([string]::IsNullOrWhiteSpace($SicoRoot)) {
    $SicoRoot = Join-Path (Split-Path -Parent $prismRoot) 'sico'
}
$sicoRootPath = (Resolve-Path -LiteralPath $SicoRoot).Path

$sicoExe = Join-Path $sicoRootPath 'target\release\sico.exe'
if (-not (Test-Path -LiteralPath $sicoExe)) {
    $sicoExe = Join-Path $sicoRootPath 'target\debug\sico.exe'
}
if (-not (Test-Path -LiteralPath $sicoExe)) {
    throw "sico.exe not found under '$sicoRootPath\target\{release,debug}'. Build sico-cli first."
}

$appDir = Join-Path $prismRoot "apps\$App"
$srcPath = Join-Path $appDir "$App.sico"
$wasmPath = Join-Path $appDir "$App.wasm"
if (-not (Test-Path -LiteralPath $srcPath)) {
    throw "App source not found: $srcPath"
}

Remove-Item -LiteralPath $wasmPath -ErrorAction SilentlyContinue
Write-Output ("Building {0} via {1} ..." -f $srcPath, $sicoExe)
$prevEap = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
try {
    & $sicoExe build --profile script-v0 -o $wasmPath $srcPath
    $buildExit = $LASTEXITCODE
}
finally {
    $ErrorActionPreference = $prevEap
}
if ($buildExit -ne 0) { exit $buildExit }

if ($BuildOnly) {
    Write-Output ("Built {0}" -f $wasmPath)
    exit 0
}

$runnerExe = Join-Path $sicoRootPath 'runner\sico-runner\target\debug\sico-runner.exe'
if (-not (Test-Path -LiteralPath $runnerExe)) {
    $runnerExe = Join-Path $sicoRootPath 'runner\sico-runner\target\release\sico-runner.exe'
}
if (-not (Test-Path -LiteralPath $runnerExe)) {
    throw "sico-runner.exe not found under '$sicoRootPath\runner\sico-runner\target\{debug,release}'."
}

Write-Output ("Running {0} via {1} (fuel={2}) ..." -f $wasmPath, $runnerExe, $Fuel)
$prevEap = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
try {
    "" | & $runnerExe --json --grant-ui --fuel $Fuel $wasmPath
    exit $LASTEXITCODE
}
finally {
    $ErrorActionPreference = $prevEap
}
