<#
.SYNOPSIS
  Build and optionally run a Sico Prism reference app (gallery or converter).

.PARAMETER App
  Target app name under ./apps/: 'gallery' or 'converter'.

.PARAMETER BuildOnly
  Only compile the .sico source to .wasm without launching sico-runner.

.PARAMETER NoShow
  Do not automatically show the hidden Win32 window after launch (useful for headless scripts).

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
    [ValidateSet('gallery', 'converter')]
    [string]$App,

    [switch]$BuildOnly,

    [switch]$NoShow,

    [string]$Mode = '',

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

# Apps that declare `use pkg ... version N` need the runner to receive the
# package's inner component via --package (the runner compiles raw component
# bytes, not the .sapp archive). Detect pkgs/*.sapp next to the app source and
# extract the signed inner component into a temp file, verifying its manifest
# SHA-256. Gallery has no packages, so this is a no-op for it.
$packageArgs = @()
$sappFiles = @(Get-ChildItem -LiteralPath (Join-Path $appDir 'pkgs') -Filter '*.sapp' -File -ErrorAction SilentlyContinue)
$extractedPkg = $null
if ($sappFiles.Count -gt 0) {
    $extractTool = Join-Path $PSScriptRoot 'extract-package.ps1'
    if (-not (Test-Path -LiteralPath $extractTool)) {
        throw "App '$App' needs --package but the extraction tool is missing: $extractTool"
    }
    $extractedPkg = Join-Path $env:TEMP ("sico_prism_{0}_{1}_inner.wasm" -f $App, $PID)
    foreach ($sapp in $sappFiles) {
        & $extractTool -Sapp $sapp.FullName -Out $extractedPkg
        if ($LASTEXITCODE -ne 0) { throw "Failed to extract package component from '$($sapp.FullName)'." }
    }
    $packageArgs = @('--package', $extractedPkg)
}

if (-not $NoShow -and -not ('SicoPrismWindowShow' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class SicoPrismWindowShow {
  public delegate bool EnumProc(IntPtr h, IntPtr d);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr d);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern int GetWindowTextLength(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);

  public static IntPtr FindMainWindow(uint targetPid) {
    IntPtr found = IntPtr.Zero;
    EnumWindows((h, d) => {
      uint pid;
      GetWindowThreadProcessId(h, out pid);
      if (pid != targetPid) return true;
      int len = GetWindowTextLength(h);
      var sb = new StringBuilder(len + 1);
      if (len > 0) GetWindowText(h, sb, sb.Capacity);
      if (String.Equals(sb.ToString(), "Default IME", StringComparison.OrdinalIgnoreCase)) return true;
      found = h;
      return false;
    }, IntPtr.Zero);
    return found;
  }

  public static bool ShowByPid(uint targetPid) {
    IntPtr h = FindMainWindow(targetPid);
    if (h == IntPtr.Zero) return false;
    ShowWindow(h, 5); // SW_SHOW
    SetForegroundWindow(h);
    PostMessage(h, 0x000F, IntPtr.Zero, IntPtr.Zero); // WM_PAINT
    return true;
  }
}
'@
}

$argList = @('--json', '--grant-ui', '--fuel', "$Fuel") + $packageArgs + @($wasmPath)
if (-not [string]::IsNullOrWhiteSpace($Mode)) {
    $argList += @('--', $Mode)
}

# Start-Process on Windows receives a single command line string. Passing an
# array makes PowerShell 5.1 join tokens with spaces but does NOT quote paths
# containing spaces, so `...\Sico Prism\...` is split and the runner tries to
# read a directory (os error 5). Quote every token explicitly; -- separated
# values (app arguments) are quoted too so a path argument stays one token.
$quotedArgs = ($argList | ForEach-Object { '"' + ($_ -replace '"', '\"') + '"' }) -join ' '

Write-Output ("Running {0} via {1} (fuel={2}{3}) ..." -f $wasmPath, $runnerExe, $Fuel, $(if ($packageArgs.Count -gt 0) { ', package extracted' } else { '' }))
$emptyIn = Join-Path $env:TEMP ("sico_empty_stdin_{0}.tmp" -f $PID)
[System.IO.File]::WriteAllBytes($emptyIn, [byte[]]@())
try {
    $proc = Start-Process -FilePath $runnerExe -ArgumentList $quotedArgs -RedirectStandardInput $emptyIn -PassThru -NoNewWindow
    if (-not $NoShow) {
        $shown = $false
        for ($i = 0; $i -lt 50; $i++) {
            if ($proc.HasExited) { break }
            if ([SicoPrismWindowShow]::ShowByPid([uint32]$proc.Id)) {
                $shown = $true
                break
            }
            Start-Sleep -Milliseconds 100
        }
        if ($shown) {
            Write-Output ("Window shown (PID={0}). Close the window to exit." -f $proc.Id)
        }
    }
    $proc.WaitForExit()
    exit $proc.ExitCode
}
finally {
    Remove-Item -LiteralPath $emptyIn -ErrorAction SilentlyContinue
    if ($extractedPkg) { Remove-Item -LiteralPath $extractedPkg -ErrorAction SilentlyContinue }
}
