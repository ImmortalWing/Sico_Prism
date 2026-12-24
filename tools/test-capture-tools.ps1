[CmdletBinding()]
param()

# Add-Type can emit standalone fixture EXEs only in Windows PowerShell.
if ($PSVersionTable.PSEdition -eq 'Core') {
    $desktop = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    Write-Output 'Using Windows PowerShell for Add-Type executable fixtures.'
    & $desktop -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath
    exit $LASTEXITCODE
}

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Add-Type -AssemblyName System.Drawing

$prismRoot = Resolve-Path (Join-Path $PSScriptRoot '..')
$sicoRoot = Resolve-Path (Join-Path $prismRoot '..\sico')
$testRoot = Join-Path $env:TEMP ("sico-prism-capture-test-{0}" -f $PID)
$windowProcess = $null

$windowSource = @'
using System;
using System.Drawing;
using System.Windows.Forms;
public static class CaptureWindowFixture {
    [STAThread]
    public static void Main() {
        Application.EnableVisualStyles();
        Form form = new Form();
        form.Text = "SicoPrismCaptureFixture";
        form.ClientSize = new Size(320, 200);
        form.FormBorderStyle = FormBorderStyle.FixedSingle;
        form.Show();
        Application.Run(form);
    }
}
'@
$topmostSource = @'
using System;
using System.Runtime.InteropServices;
public static class CaptureWindowState {
    [DllImport("user32.dll")] private static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] private static extern IntPtr FindWindow(string cls, string title);
    [DllImport("user32.dll", EntryPoint="GetWindowLongPtrW")] private static extern IntPtr GetWindowLongPtr(IntPtr h, int index);
    public static bool IsTopmost(string title) {
        IntPtr h = FindWindow(null, title);
        if (h == IntPtr.Zero) throw new Exception("capture fixture window not found");
        long style = GetWindowLongPtr(h, -20).ToInt64();
        return (style & 0x8) != 0;
    }
}
'@

if (Test-Path -LiteralPath $testRoot) {
    Remove-Item -LiteralPath $testRoot -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $testRoot | Out-Null

try {
    $windowExe = Join-Path $testRoot 'capture-window.exe'
    Add-Type -TypeDefinition $windowSource -ReferencedAssemblies @(
        'System.Windows.Forms.dll', 'System.Drawing.dll'
    ) -OutputAssembly $windowExe -OutputType WindowsApplication
    Add-Type -TypeDefinition $topmostSource -Language CSharp
    $windowProcess = Start-Process -FilePath $windowExe -PassThru
    Start-Sleep -Milliseconds 800

    $png = Join-Path $testRoot 'capture.png'
    $captureOutput = @(& powershell -NoProfile -ExecutionPolicy Bypass -File `
        (Join-Path $prismRoot 'tools\show-capture.ps1') `
        -ProcessId $windowProcess.Id -ExpectedWidth 320 -ExpectedHeight 200 -Out $png)
    if ($LASTEXITCODE -ne 0) { throw "show-capture failed: $($captureOutput -join "`n")" }
    $captureText = $captureOutput -join "`n"
    if ($captureText -notmatch 'dpi=\d+' -or $captureText -notmatch 'repeat_match=true' -or $captureText -notmatch 'sha256=[0-9a-f]{64}') {
        throw "capture metadata incomplete: $captureText"
    }
    $image = [System.Drawing.Image]::FromFile($png)
    try {
        if ($image.Width -ne 320 -or $image.Height -ne 200) {
            throw "capture dimensions were $($image.Width)x$($image.Height), expected 320x200"
        }
    }
    finally { $image.Dispose() }
    if ([CaptureWindowState]::IsTopmost('SicoPrismCaptureFixture')) {
        throw 'capture left the fixture window TOPMOST'
    }
    Write-Output '[PASS] real-window capture dimensions, DPI, repeat hash, and TOPMOST restoration'

    $frameDir = Join-Path $sicoRoot 'target\prism-v1'
    New-Item -ItemType Directory -Force -Path $frameDir | Out-Null
    $stale = Join-Path $frameDir 'stale-999x999.bgra'
    [System.IO.File]::WriteAllBytes($stale, [byte[]]@(1))
    $baselineOut = Join-Path $testRoot 'baseline'
    $exportOutput = @(& powershell -NoProfile -ExecutionPolicy Bypass -File `
        (Join-Path $prismRoot 'tools\export-baseline.ps1') `
        -Toolchain '1.100.0-x86_64-pc-windows-gnu' -OutDir $baselineOut)
    if ($LASTEXITCODE -ne 0) { throw "export-baseline failed: $($exportOutput -join "`n")" }
    if (Test-Path -LiteralPath $stale) { throw 'stale BGRA survived export' }
    $exported = @(Get-ChildItem -LiteralPath $baselineOut -Filter '*.png')
    if ($exported.Count -eq 0) { throw 'no baseline PNGs exported' }
    if (($exportOutput -join "`n") -notmatch 'BGRA_DIGEST_OK') {
        throw "per-file BGRA digest proof missing: $($exportOutput -join "`n")"
    }
    Write-Output "[PASS] fresh baseline export count=$($exported.Count)"
    Write-Output 'CAPTURE_TOOLS_TESTS_OK'
}
finally {
    if ($windowProcess -and -not $windowProcess.HasExited) {
        $windowProcess.Kill()
        $windowProcess.WaitForExit()
    }
    $stale = Join-Path $sicoRoot 'target\prism-v1\stale-999x999.bgra'
    Remove-Item -LiteralPath $stale -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $testRoot) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
}
