<#
.SYNOPSIS
  Build `apps/data-viewer/data-viewer.sico` against signed `csv_io.sapp` + `dataframe.sapp`,
  verify default-deny (no `--grant-ui` exits 121), and export 4 deterministic `960x640`
  reference PNGs under `reference/data-viewer/`.
#>
[CmdletBinding()]
param(
    [string]$OutDir = '',
    [string]$CompilerToolchain = '1.100.0-x86_64-pc-windows-gnu',
    [string]$RunnerToolchain = '1.100.0-x86_64-pc-windows-gnu'
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)
Add-Type -AssemblyName System.Drawing

$prismRoot = (Resolve-Path (Split-Path -Parent $PSScriptRoot)).Path
$sicoRoot = (Resolve-Path (Join-Path $prismRoot '..\sico')).Path
if (-not $OutDir) { $OutDir = Join-Path $prismRoot 'reference\data-viewer' }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$sico = Join-Path $sicoRoot 'target\debug\sico.exe'
$runner = Join-Path $sicoRoot 'runner\sico-runner\target\debug\sico-runner.exe'
foreach ($bin in @($sico, $runner)) {
    if (-not (Test-Path -LiteralPath $bin)) { throw "Required binary not found: $bin" }
}

$appDir = Join-Path $prismRoot 'apps\data-viewer'
$src = Join-Path $appDir 'data-viewer.sico'
$wasm = Join-Path $appDir 'data-viewer.wasm'
$csvSapp = Join-Path $appDir 'pkgs\csv_io.sapp'
$dfSapp = Join-Path $appDir 'pkgs\dataframe.sapp'
foreach ($p in @($src, $csvSapp, $dfSapp)) {
    if (-not (Test-Path -LiteralPath $p)) { throw "Required input not found: $p" }
}

$work = Join-Path $env:TEMP ("sico-prism-data-viewer-{0}" -f $PID)
if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force }
New-Item -ItemType Directory -Force -Path $work | Out-Null

function Invoke-Runner {
    param([string[]]$ArgList)
    $emptyIn = Join-Path $work 'empty.stdin'
    if (-not (Test-Path -LiteralPath $emptyIn)) {
        [System.IO.File]::WriteAllBytes($emptyIn, [byte[]]@())
    }
    $stamp = [Guid]::NewGuid().ToString('N')
    $stdout = Join-Path $work "$stamp.out"
    $stderr = Join-Path $work "$stamp.err"
    $quoted = $ArgList | ForEach-Object { '"' + ($_ -replace '"', '\"') + '"' }
    $proc = Start-Process -FilePath $runner -ArgumentList $quoted `
        -RedirectStandardInput $emptyIn -RedirectStandardOutput $stdout -RedirectStandardError $stderr `
        -Wait -PassThru -NoNewWindow
    $errText = if (Test-Path -LiteralPath $stderr) { Get-Content -Raw $stderr } else { '' }
    return [pscustomobject]@{ ExitCode = $proc.ExitCode; Stderr = $errText; Stdout = [IO.File]::ReadAllText($stdout) }
}

function Convert-BgraToPng {
    param([string]$BgraPath, [string]$PngPath, [int]$ExpectedW, [int]$ExpectedH)
    $raw = [System.IO.File]::ReadAllBytes($BgraPath)
    if ($raw.Length -lt 8) { throw "Truncated BGRA dump: $BgraPath" }
    $w = [System.BitConverter]::ToUInt32($raw, 0)
    $h = [System.BitConverter]::ToUInt32($raw, 4)
    if ($w -ne $ExpectedW -or $h -ne $ExpectedH) {
        throw "Unexpected frame size ${w}x${h} (expected ${ExpectedW}x${ExpectedH})"
    }
    $pixelLen = $raw.Length - 8
    if ($pixelLen -ne ($w * $h * 4)) { throw "Unexpected BGRA length $pixelLen" }
    $pixels = New-Object byte[] $pixelLen
    [System.Buffer]::BlockCopy($raw, 8, $pixels, 0, $pixelLen)
    $bmp = [System.Drawing.Bitmap]::new([int]$w, [int]$h, [System.Drawing.Imaging.PixelFormat]::Format32bppPArgb)
    try {
        $rect = [System.Drawing.Rectangle]::new(0, 0, [int]$w, [int]$h)
        $data = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::WriteOnly, $bmp.PixelFormat)
        try {
            [System.Runtime.InteropServices.Marshal]::Copy($pixels, 0, $data.Scan0, $pixels.Length)
        } finally {
            $bmp.UnlockBits($data)
        }
        $bmp.Save($PngPath, [System.Drawing.Imaging.ImageFormat]::Png)
    } finally {
        $bmp.Dispose()
    }
}

try {
    Push-Location $appDir
    try {
        if (Test-Path -LiteralPath $wasm) { Remove-Item -LiteralPath $wasm -Force }
        & $sico build --profile script-v0 'data-viewer.sico' -o 'data-viewer.wasm'
        if ($LASTEXITCODE -ne 0) { throw "data-viewer build failed: $LASTEXITCODE" }
    } finally {
        Pop-Location
    }

    # Default-deny check: without --grant-ui must exit 121.
    $deny = Invoke-Runner @('--json', '--package', $csvSapp, '--package', $dfSapp, $wasm)
    if ($deny.ExitCode -ne 121) {
        throw "DEFAULT_DENY_FAILED expected=121 got=$($deny.ExitCode) stderr=$($deny.Stderr)"
    }
    Write-Output "DATA_VIEWER_DEFAULT_DENY_OK exit=121"

    $frames = @(
        @{ File = 'tab0-overview-cobalt-mica.png';     Theme = 'cobalt-mica';     AppArgs = @('--dump-tab', '0'); Desc = 'Tab 0 数据概览（校验/有效行比例/高分排序）· Cobalt + Mica' },
        @{ File = 'tab1-grouped-cobalt-prism.png';     Theme = 'cobalt-prism';    AppArgs = @('--dump-tab', '1'); Desc = 'Tab 1 分组统计（count/sum/min/max）· Cobalt + Prism' },
        @{ File = 'tab2-raw-cobalt-mica.png'; Theme = 'cobalt-mica'; AppArgs = @('--dump-tab', '2'); Desc = 'Tab 2 原始与校验 · Cobalt + Mica' },
        @{ File = 'error-invalid-csv.png';             Theme = 'terracotta-mica'; AppArgs = @('--dump-error');    Desc = 'Fail-Closed 拒绝视图（csv.invalid-quote）· Terracotta + Mica' }
    )

    $sicoHead = (& git -C $sicoRoot rev-parse --short HEAD).Trim()
    $sicoHash = (Get-FileHash -LiteralPath $sico -Algorithm SHA256).Hash.ToLowerInvariant()
    $runnerHash = (Get-FileHash -LiteralPath $runner -Algorithm SHA256).Hash.ToLowerInvariant()
    $wasmHash = (Get-FileHash -LiteralPath $wasm -Algorithm SHA256).Hash.ToLowerInvariant()
    $csvHash = (Get-FileHash -LiteralPath $csvSapp -Algorithm SHA256).Hash.ToLowerInvariant()
    $dfHash = (Get-FileHash -LiteralPath $dfSapp -Algorithm SHA256).Hash.ToLowerInvariant()

    $rows = @()
    foreach ($f in $frames) {
        $d1 = Join-Path $work ($f.File + '.1.bgra')
        $d2 = Join-Path $work ($f.File + '.2.bgra')
        $expected = if ($f.AppArgs[0] -eq '--dump-error') { 'data-viewer-error-ok:csv.invalid-quote' } else { 'data-viewer-dump-ok' }
        $baseArgs = @('--json', '--grant-ui', '--theme', $f.Theme, '--fuel', '8000000000', '--package', $csvSapp, '--package', $dfSapp)
        $r1 = Invoke-Runner ($baseArgs + @('--dump-frame', $d1, $wasm, '--') + $f.AppArgs)
        if ($r1.ExitCode -ne 0) { throw "dump1 failed for $($f.File): exit=$($r1.ExitCode) $($r1.Stderr)" }
        $r2 = Invoke-Runner ($baseArgs + @('--dump-frame', $d2, $wasm, '--') + $f.AppArgs)
        if ($r2.ExitCode -ne 0) { throw "dump2 failed for $($f.File): exit=$($r2.ExitCode) $($r2.Stderr)" }

        if ($r1.Stdout -cne $expected -or $r2.Stdout -cne $expected) {
            throw "UNEXPECTED_VIEW file=$($f.File) expected=$expected actual=$($r1.Stdout),$($r2.Stdout)"
        }
        $h1 = (Get-FileHash -LiteralPath $d1 -Algorithm SHA256).Hash.ToLowerInvariant()
        $h2 = (Get-FileHash -LiteralPath $d2 -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($h1 -cne $h2) { throw "OFFLINE_NONDETERMINISTIC file=$($f.File) run1=$h1 run2=$h2" }

        $pngPath = Join-Path $OutDir $f.File
        Convert-BgraToPng -BgraPath $d1 -PngPath $pngPath -ExpectedW 960 -ExpectedH 640
        $pngHash = (Get-FileHash -LiteralPath $pngPath -Algorithm SHA256).Hash.ToLowerInvariant()
        Write-Output ("DATA_VIEWER_FRAME_OK file={0} theme={1} size=960x640 dpi=offline-96 bgra_sha256={2} png_sha256={3} two_process_match=true" -f $f.File, $f.Theme, $h1, $pngHash)
        $rows += "| ``$($f.File)`` | $($f.Desc) | ``960×640`` | ``offline-96`` | ``$($f.Theme)`` | ``$h1`` | ``$pngHash`` |"
    }

    $readmeLines = @(
        '# Data Viewer 参考帧（`csv-io@1.0.0` + `dataframe@1.0.0` + `ui@2.0.0`）',
        '',
        '本目录由 `tools/export-data-viewer.ps1` 通过双进程无头 `--dump-frame` 生成，每张帧均校验两次独立进程 BGRA8 逐字节一致。',
        '',
        ('- **证据主机**：`' + $env:COMPUTERNAME + '`（Windows x64，`offline-96` 确定性离屏帧）'),
        ('- **工具链**：编译器 `' + $CompilerToolchain + '` / runner `' + $RunnerToolchain + '`'),
        ('- **sico HEAD**：`' + $sicoHead + '`'),
        '- **二进制与包 SHA-256**：',
        ('  - `sico.exe`: `' + $sicoHash + '`'),
        ('  - `sico-runner.exe`: `' + $runnerHash + '`'),
        ('  - `apps/data-viewer/data-viewer.wasm`: `' + $wasmHash + '`'),
        ('  - `apps/data-viewer/pkgs/csv_io.sapp`: `' + $csvHash + '`'),
        ('  - `apps/data-viewer/pkgs/dataframe.sapp`: `' + $dfHash + '`'),
        '- **默认拒绝校验**：不传 `--grant-ui` 运行 `data-viewer.wasm` 实测 `exit=121`。',
        '',
        '## 生成命令',
        '',
        '```powershell',
        'pwsh -NoProfile -File tools/export-data-viewer.ps1',
        '```',
        '',
        '## 帧清单与哈希',
        '',
        '| 文件 | 状态 / 页签 | 尺寸 | DPI | 主题 | BGRA8 SHA-256 | PNG SHA-256 |',
        '|---|---|---|---|---|---|---|'
    ) + $rows + @(
        '',
        '## 目视审核',
        '',
        '- 待人工审核。'
    )
    $readmePath = Join-Path $OutDir 'README.md'
    [System.IO.File]::WriteAllText($readmePath, ($readmeLines -join "`n") + "`n", [System.Text.UTF8Encoding]::new($false))
    Write-Output ("EXPORT_DATA_VIEWER_OK frames={0} host={1} sico_head={2}" -f $frames.Count, $env:COMPUTERNAME, $sicoHead)
}
finally {
    if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
}
