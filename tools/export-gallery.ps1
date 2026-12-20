<#
.SYNOPSIS
  Export the 4 gallery reference frames (`default`, `palette`, `states`, `spectrum`)
  with two-process offline `--dump-frame` determinism and real-window `--show-window`
  verification at 880x560.

.DESCRIPTION
  Builds `apps/gallery/gallery.sico` via `../sico/target/debug/sico.exe` (`--profile script-v0`),
  runs two independent headless `sico-runner.exe --dump-frame` processes for each of the
  four views (`default`, `palette`, `states`, `spectrum`), asserts byte-identical raw BGRA8
  SHA-256 digests, writes the PNGs under `reference/gallery/`, and (unless
  `-SkipInteractiveVerify` is passed) verifies each view in a real `--show-window
  --disable-motion` window via `tools/show-capture.ps1` at 880x560 (DPI 96).
#>
[CmdletBinding()]
param(
    [string]$OutDir = '',
    [string]$CompilerToolchain = '1.100.0-x86_64-pc-windows-gnu',
    [string]$RunnerToolchain = '1.100.0-x86_64-pc-windows-msvc',
    [switch]$SkipInteractiveVerify
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)
Add-Type -AssemblyName System.Drawing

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
$sicoRoot = (Resolve-Path (Join-Path $prismRoot '..\sico')).Path
if (-not $OutDir) { $OutDir = Join-Path $prismRoot 'reference\gallery' }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$sico = Join-Path $sicoRoot 'target\debug\sico.exe'
if (-not (Test-Path -LiteralPath $sico)) {
    $sico = Join-Path $sicoRoot 'target\release\sico.exe'
}
if (-not (Test-Path -LiteralPath $sico)) {
    throw "sico.exe not found under '$sicoRoot\target\{debug,release}'."
}
$runner = Join-Path $sicoRoot 'runner\sico-runner\target\debug\sico-runner.exe'
if (-not (Test-Path -LiteralPath $runner)) {
    throw "sico-runner.exe not found at '$runner'."
}

$appDir = Join-Path $prismRoot 'apps\gallery'
$work = Join-Path $env:TEMP ("sico-prism-gallery-export-{0}" -f $PID)
if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force }
New-Item -ItemType Directory -Force -Path $work | Out-Null

function Invoke-HeadlessDump {
    param([string]$Wasm, [string]$Mode, [string]$DumpPath)
    $argsList = @(
        '--json', '--grant-ui', '--fuel', '8000000000',
        '--dump-frame', $DumpPath,
        $Wasm, '--', '--dump', $Mode
    )
    $emptyIn = Join-Path $work 'empty.stdin'
    if (-not (Test-Path -LiteralPath $emptyIn)) {
        [System.IO.File]::WriteAllBytes($emptyIn, [byte[]]@())
    }
    $stdout = Join-Path $work ("$Mode-" + [Guid]::NewGuid().ToString('N') + '.out')
    $stderr = Join-Path $work ("$Mode-" + [Guid]::NewGuid().ToString('N') + '.err')
    $proc = Start-Process -FilePath $runner -ArgumentList ($argsList | ForEach-Object { '"' + ($_ -replace '"', '\"') + '"' }) `
        -RedirectStandardInput $emptyIn -RedirectStandardOutput $stdout -RedirectStandardError $stderr -Wait -PassThru -NoNewWindow
    if ($proc.ExitCode -ne 0) {
        $errText = if (Test-Path -LiteralPath $stderr) { Get-Content -Raw $stderr } else { '' }
        throw "offline dump failed for mode=$Mode exit=$($proc.ExitCode): $errText"
    }
    if (-not (Test-Path -LiteralPath $DumpPath)) {
        throw "offline dump did not create $DumpPath for mode=$Mode"
    }
}

function Invoke-WindowCapture {
    param([string]$Wasm, [string]$Mode, [string]$OutPng)
    $emptyIn = Join-Path $work 'empty.stdin'
    if (-not (Test-Path -LiteralPath $emptyIn)) {
        [System.IO.File]::WriteAllBytes($emptyIn, [byte[]]@())
    }
    $stdout = Join-Path $work ("$Mode-win.out")
    $stderr = Join-Path $work ("$Mode-win.err")
    $argsList = @(
        '--json', '--grant-ui', '--show-window', '--disable-motion', '--fuel', '8000000000',
        $Wasm, '--', $Mode
    )
    $proc = Start-Process -FilePath $runner -ArgumentList ($argsList | ForEach-Object { '"' + ($_ -replace '"', '\"') + '"' }) `
        -RedirectStandardInput $emptyIn -RedirectStandardOutput $stdout -RedirectStandardError $stderr -PassThru -NoNewWindow
    try {
        Start-Sleep -Milliseconds 1500
        if ($proc.HasExited) {
            $errText = if (Test-Path -LiteralPath $stderr) { Get-Content -Raw $stderr } else { '' }
            throw "interactive window exited early for mode=${Mode}: $errText"
        }
        $captureArgs = @(
            '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $prismRoot 'tools\show-capture.ps1'),
            '-ProcessId', $proc.Id, '-ExpectedWidth', 880, '-ExpectedHeight', 560,
            '-DelayMs', 500, '-Out', $OutPng
        )
        $capture = @(& powershell @captureArgs)
        if ($LASTEXITCODE -ne 0) { throw "window capture failed for mode=${Mode}: $($capture -join "`n")" }
        $captureText = $capture -join "`n"
        $dpi = [regex]::Match($captureText, 'dpi=(\d+)').Groups[1].Value
        $winHash = (Get-FileHash -LiteralPath $OutPng -Algorithm SHA256).Hash.ToLowerInvariant()
        return [pscustomobject]@{ Dpi = $dpi; Hash = $winHash }
    }
    finally {
        if (-not $proc.HasExited) {
            $null = $proc.CloseMainWindow()
            if (-not $proc.WaitForExit(3000)) {
                $proc.Kill()
                $proc.WaitForExit()
            }
        }
    }
}

try {
    $wasm = Join-Path $work 'gallery.component.wasm'
    & $sico build --profile script-v0 -o $wasm (Join-Path $appDir 'gallery.sico')
    if ($LASTEXITCODE -ne 0) { throw "gallery build failed: $LASTEXITCODE" }

    $head = (@(& git -C $sicoRoot rev-parse HEAD) -join '').Trim()
    $runnerHash = (Get-FileHash -LiteralPath $runner -Algorithm SHA256).Hash.ToLowerInvariant()
    $sicoHash = (Get-FileHash -LiteralPath $sico -Algorithm SHA256).Hash.ToLowerInvariant()
    $modes = @('default', 'palette', 'states', 'spectrum')

    foreach ($mode in $modes) {
        $dump1 = Join-Path $work "$mode-1.bgra"
        $dump2 = Join-Path $work "$mode-2.bgra"
        Invoke-HeadlessDump -Wasm $wasm -Mode $mode -DumpPath $dump1
        Invoke-HeadlessDump -Wasm $wasm -Mode $mode -DumpPath $dump2

        $hash1 = (Get-FileHash -LiteralPath $dump1 -Algorithm SHA256).Hash.ToLowerInvariant()
        $hash2 = (Get-FileHash -LiteralPath $dump2 -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($hash1 -cne $hash2) {
            throw "OFFLINE_NONDETERMINISTIC mode=$mode run1=$hash1 run2=$hash2"
        }

        $raw = [System.IO.File]::ReadAllBytes($dump1)
        if ($raw.Length -lt 8) { throw "Truncated frame dump for $mode" }
        $width = [System.BitConverter]::ToUInt32($raw, 0)
        $height = [System.BitConverter]::ToUInt32($raw, 4)
        $pixelLen = $raw.Length - 8
        if ($width -ne 880 -or $height -ne 560) {
            throw "Unexpected frame size for ${mode}: ${width}x${height} (expected 880x560)"
        }
        if ($pixelLen -ne ($width * $height * 4)) {
            throw "Unexpected BGRA length for ${mode}: $pixelLen"
        }

        $pixels = New-Object byte[] $pixelLen
        [System.Buffer]::BlockCopy($raw, 8, $pixels, 0, $pixelLen)

        $png = Join-Path $OutDir "$mode.png"
        $bmp = [System.Drawing.Bitmap]::new([int]$width, [int]$height, [System.Drawing.Imaging.PixelFormat]::Format32bppPArgb)
        try {
            $rect = [System.Drawing.Rectangle]::new(0, 0, [int]$width, [int]$height)
            $data = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::WriteOnly, $bmp.PixelFormat)
            try {
                [System.Runtime.InteropServices.Marshal]::Copy($pixels, 0, $data.Scan0, $pixels.Length)
            }
            finally {
                $bmp.UnlockBits($data)
            }
            $bmp.Save($png, [System.Drawing.Imaging.ImageFormat]::Png)
        }
        finally {
            $bmp.Dispose()
        }
        $pngHash = (Get-FileHash -LiteralPath $png -Algorithm SHA256).Hash.ToLowerInvariant()

        $dpi = 'N/A'
        $winMatch = 'skipped'
        if (-not $SkipInteractiveVerify) {
            $winPng = Join-Path $work "$mode-win.png"
            $winResult = Invoke-WindowCapture -Wasm $wasm -Mode $mode -OutPng $winPng
            $dpi = $winResult.Dpi
            $winMatch = if ($winResult.Hash -ceq $pngHash) { 'true' } else { 'false' }
            if ($winMatch -cne 'true') {
                throw "WINDOW_CAPTURE_MISMATCH mode=$mode offline=$pngHash window=$($winResult.Hash)"
            }
        }

        Write-Output ("GALLERY_FRAME_OK mode={0} size={1}x{2} dpi={3} bgra_sha256={4} png_sha256={5} two_process_match=true window_match={6}" -f $mode, $width, $height, $dpi, $hash1, $pngHash, $winMatch)
    }
    Write-Output ("EXPORT_GALLERY_OK frames={0} host={1} compiler_toolchain={2} runner_toolchain={3} core_head={4} sico_sha256={5} runner_sha256={6}" -f $modes.Count, $env:COMPUTERNAME, $CompilerToolchain, $RunnerToolchain, $head, $sicoHash, $runnerHash)
}
finally {
    if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force }
}
