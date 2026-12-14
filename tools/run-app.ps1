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

$argList = @('--json', '--grant-ui', '--fuel', "$Fuel", $wasmPath)
if (-not [string]::IsNullOrWhiteSpace($Mode)) {
    $argList += @('--', $Mode)
}

Write-Output ("Running {0} via {1} (fuel={2}) ..." -f $wasmPath, $runnerExe, $Fuel)
$emptyIn = Join-Path $env:TEMP ("sico_empty_stdin_{0}.tmp" -f $PID)
[System.IO.File]::WriteAllBytes($emptyIn, [byte[]]@())
try {
    $proc = Start-Process -FilePath $runnerExe -ArgumentList $argList -RedirectStandardInput $emptyIn -PassThru -NoNewWindow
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
}
