<#
.SYNOPSIS
  Export the 6 pure offline deterministic converter reference frames via
  headless `sico-runner --dump-frame` in two independent processes.

.DESCRIPTION
  Runs `converter.sico` with `-- --dump <state>` twice in separate headless
  `sico-runner` processes (no `--show-window`, no `PrintWindow`, no live DPI
  or system theme dependency), verifies byte-identical raw BGRA8 SHA-256
  digests across both runs, and saves `empty.png`, `ready.png`, `progress.png`,
  `success.png`, `error.png`, and `narrow-long-path.png` under
  `reference/converter/`.
#>
[CmdletBinding()]
param(
    [string]$OutDir = '',
    [string]$Toolchain = '1.100.0-x86_64-pc-windows-msvc'
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)
Add-Type -AssemblyName System.Drawing

$prismRoot = (Resolve-Path (Split-Path -Parent $PSScriptRoot)).Path
$sicoRoot = (Resolve-Path (Join-Path $prismRoot '..\sico')).Path
if (-not $OutDir) { $OutDir = Join-Path $prismRoot 'reference\converter' }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$sico = Join-Path $sicoRoot 'target\debug\sico.exe'
$runner = Join-Path $sicoRoot 'runner\sico-runner\target\debug\sico-runner.exe'
$appDir = Join-Path $prismRoot 'apps\converter'
$work = Join-Path $env:TEMP ("sico-prism-converter-offline-{0}" -f $PID)
if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force }
New-Item -ItemType Directory -Force -Path $work | Out-Null

function Invoke-HeadlessDump {
    param([string]$Wasm, [string]$Mode, [string]$DumpPath)
    $argsList = @(
        '--json', '--grant-ui', '--picker', '--dump-frame', $DumpPath,
        '--package', (Join-Path $appDir 'pkgs\image_codec.sapp'),
        '--fs-read-root', $appDir, '--fs-write-root', $appDir,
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

try {
    $wasm = Join-Path $work 'converter.component.wasm'
    & $sico build --profile script-v0 -o $wasm (Join-Path $appDir 'converter.sico')
    if ($LASTEXITCODE -ne 0) { throw "converter build failed: $LASTEXITCODE" }

    $head = (@(& git -C $sicoRoot rev-parse HEAD) -join '').Trim()
    $runnerHash = (Get-FileHash -LiteralPath $runner -Algorithm SHA256).Hash.ToLowerInvariant()
    $sicoHash = (Get-FileHash -LiteralPath $sico -Algorithm SHA256).Hash.ToLowerInvariant()
    $modes = @('empty', 'ready', 'progress', 'success', 'error', 'narrow-long-path')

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
            $png = Join-Path $OutDir "$mode.png"
            $bmp.Save($png, [System.Drawing.Imaging.ImageFormat]::Png)
            $pngHash = (Get-FileHash -LiteralPath $png -Algorithm SHA256).Hash.ToLowerInvariant()
            Write-Output ("OFFLINE_FRAME_OK mode={0} size={1}x{2} bgra_sha256={3} png_sha256={4} two_process_match=true" -f $mode, $width, $height, $hash1, $pngHash)
        }
        finally {
            $bmp.Dispose()
        }
    }
    Write-Output ("EXPORT_CONVERTER_OFFLINE_OK frames={0} host={1} toolchain={2} core_head={3} sico_sha256={4} runner_sha256={5}" -f $modes.Count, $env:COMPUTERNAME, $Toolchain, $head, $sicoHash, $runnerHash)
}
finally {
    if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force }
}
