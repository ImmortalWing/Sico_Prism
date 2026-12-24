<#
.SYNOPSIS
  Build and optionally run a Sico Prism reference app.

.PARAMETER App
  Target app under ./apps/: gallery, gallery-v2, converter or data-viewer.

.PARAMETER BuildOnly
  Only compile the .sico source to .wasm without launching sico-runner.

.PARAMETER NoShow
  Run without --show-window for headless automation. Interactive launches pass it explicitly.

.PARAMETER Mode
  Optional initial view argument passed to the app after '--' (e.g. gallery: palette, states, spectrum, complete).

.PARAMETER Fuel
  Fuel budget passed to sico-runner. Defaults to 100000000000 (100B, sufficient for interactive inspection).

.PARAMETER SicoRoot
  Path to the sibling sico repository. Defaults to ../sico.

.EXAMPLE
  .\tools\run-app.ps1 -App gallery
  .\tools\run-app.ps1 -App gallery -Mode palette
  .\tools\run-app.ps1 -App converter -BuildOnly
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('gallery', 'converter', 'gallery-v2', 'data-viewer')]
    [string]$App,

    [switch]$BuildOnly,

    [switch]$NoShow,

    [string]$Mode = '',

    [string]$Theme = '',

    [long]$Fuel = 100000000000,

    [string]$SicoRoot = ''
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)

# PowerShell 5.1 builds a case-insensitive environment dictionary when spawning
# a child process. If the host defines the same variable twice with different
# casing (e.g. HTTPS_PROXY and https_proxy), Start-Process throws an
# ArgumentException before the runner ever starts. De-duplicate those pairs in
# this script's own process (children inherit one canonical spelling) so launch
# is stable on such hosts. This does not mutate the parent shell environment.
$seenEnv = @{}
foreach ($envName in @([System.Environment]::GetEnvironmentVariables().Keys)) {
    $lower = $envName.ToLowerInvariant()
    if ($seenEnv.ContainsKey($lower)) {
        Remove-Item -LiteralPath ("Env:\" + $envName) -ErrorAction SilentlyContinue
    }
    else {
        $seenEnv[$lower] = $envName
    }
}

$prismRoot = (Resolve-Path (Split-Path -Parent $PSScriptRoot)).Path
if ([string]::IsNullOrWhiteSpace($SicoRoot)) {
    $SicoRoot = Join-Path (Split-Path -Parent $prismRoot) 'sico'
}
$sicoRootPath = (Resolve-Path -LiteralPath $SicoRoot).Path

function Get-SicoHead {
    if (-not (Test-Path -LiteralPath (Join-Path $sicoRootPath '.git'))) { return 'unknown' }
    $git = Get-Command git -ErrorAction SilentlyContinue
    if (-not $git) { return 'unknown' }
    $head = @(& $git.Source -C $sicoRootPath rev-parse HEAD 2>$null)
    if ($LASTEXITCODE -ne 0 -or $head.Count -ne 1) { return 'unknown' }
    return [string]$head[0]
}

function Write-BinaryIdentity {
    param([string]$Name, [string]$Path, [string]$Head)
    $hash = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
    Write-Output ("SICO_PRISM_BINARY name={0} path={1} sha256={2} sico_head={3}" -f $Name, $Path, $hash, $Head)
}

function Assert-FreshBinary {
    param([string]$Name, [string]$Path, [string[]]$SourceRoots)
    $binaryTime = (Get-Item -LiteralPath $Path).LastWriteTimeUtc
    $latestSource = $null
    foreach ($sourceRoot in $SourceRoots) {
        if (-not (Test-Path -LiteralPath $sourceRoot -PathType Container)) { continue }
        $candidate = Get-ChildItem -LiteralPath $sourceRoot -Recurse -File -Include '*.rs', '*.toml' |
            Sort-Object LastWriteTimeUtc -Descending | Select-Object -First 1
        if ($candidate -and (-not $latestSource -or $candidate.LastWriteTimeUtc -gt $latestSource.LastWriteTimeUtc)) {
            $latestSource = $candidate
        }
    }
    if ($latestSource -and $binaryTime -lt $latestSource.LastWriteTimeUtc) {
        throw ("STALE_BINARY name={0} binary={1} binary_utc={2:o} source={3} source_utc={4:o}; rebuild the sibling tool before collecting evidence" -f
            $Name, $Path, $binaryTime, $latestSource.FullName, $latestSource.LastWriteTimeUtc)
    }
}

$sicoHead = Get-SicoHead
$sicoExe = Join-Path $sicoRootPath 'target\release\sico.exe'
if (-not (Test-Path -LiteralPath $sicoExe)) {
    $sicoExe = Join-Path $sicoRootPath 'target\debug\sico.exe'
}
if (-not (Test-Path -LiteralPath $sicoExe)) {
    throw "sico.exe not found under '$sicoRootPath\target\{release,debug}'. Build sico-cli first."
}
Assert-FreshBinary -Name 'sico' -Path $sicoExe -SourceRoots @((Join-Path $sicoRootPath 'crates'))
Write-BinaryIdentity -Name 'sico' -Path $sicoExe -Head $sicoHead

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
Assert-FreshBinary -Name 'sico-runner' -Path $runnerExe -SourceRoots @(
    (Join-Path $sicoRootPath 'runner\sico-runner\src'),
    (Join-Path $sicoRootPath 'runner\sico-runner\Cargo.toml'),
    (Join-Path $sicoRootPath 'crates\sico-ui-renderer-d2d\src')
)
Write-BinaryIdentity -Name 'sico-runner' -Path $runnerExe -Head $sicoHead

# The compiler verifies the source lock at build time. Forward only the
# declared packages to the runner for SAPP verification, never loose files.
$packageArgs = @()
$packages = switch ($App) {
    'converter' { 'image_codec' }
    'data-viewer' { 'csv_io'; 'dataframe' }
}
foreach ($name in $packages) {
    $sapp = Join-Path $appDir "pkgs\$name.sapp"
    if (-not (Test-Path -LiteralPath $sapp -PathType Leaf)) { throw "Missing package: $sapp" }
    $packageArgs += @('--package', $sapp)
}

$argList = @('--json', '--grant-ui', '--fuel', "$Fuel") + $packageArgs
if (-not [string]::IsNullOrWhiteSpace($Theme)) {
    $argList += @('--theme', $Theme)
}
if (-not $NoShow) {
    $argList += '--show-window'
}
if ($App -eq 'converter') {
    $argList += @('--picker', '--fs-read-root', $appDir, '--fs-write-root', $appDir)
}
$argList += $wasmPath
if (-not [string]::IsNullOrWhiteSpace($Mode)) {
    $argList += @('--', $Mode)
} elseif ($App -eq 'gallery-v2' -and $Theme -in @('cobalt-mica', 'cobalt-prism', 'cobalt-glass', 'terracotta-mica', 'terracotta-prism', 'terracotta-glass')) {
    $argList += @('--', '--initial-theme', $Theme)
}

$quotedArgs = ($argList | ForEach-Object { '"' + ($_ -replace '"', '\"') + '"' }) -join ' '
Write-Output ("Running {0} via {1} (fuel={2}) ..." -f $wasmPath, $runnerExe, $Fuel)
if ($NoShow) {
    & $runnerExe @argList
    exit $LASTEXITCODE
}

$emptyIn = Join-Path $env:TEMP ("sico_empty_stdin_{0}.tmp" -f $PID)
[System.IO.File]::WriteAllBytes($emptyIn, [byte[]]@())
try {
    $proc = Start-Process -FilePath $runnerExe -ArgumentList $quotedArgs -RedirectStandardInput $emptyIn -PassThru -NoNewWindow
    $processHandle = $proc.Handle
    if (-not $processHandle) { throw 'runner process handle was unavailable; cannot guarantee a readable exit code' }
    Write-Output ("Window visibility requested (PID={0}). Close the window to exit." -f $proc.Id)
    $proc.WaitForExit()
    $runnerExit = $proc.ExitCode
    if ($null -eq $runnerExit) { throw 'runner process exited without a readable exit code' }
    exit $runnerExit
}
finally {
    Remove-Item -LiteralPath $emptyIn -ErrorAction SilentlyContinue
}
