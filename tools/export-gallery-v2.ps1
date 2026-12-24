<#
.SYNOPSIS
  Export the 11 deterministic Gallery v2 (`ui@2.0.0`) reference frames under
  `reference/gallery-v2/` with two-process offline `--dump-frame` SHA-256 verification.

.DESCRIPTION
  Builds `apps/gallery-v2/gallery-v2.sico` via `../sico/target/debug/sico.exe`
  (`--profile script-v0`), verifies default-deny (no `--grant-ui` exits 121),
  checks a temporary rebuild of `apps/gallery-v2/gallery-v2.sapp` via `sico-app.exe pack --script --dev-sign`,
  runs two independent headless `sico-runner.exe --dump-frame` processes per frame
  at 960x640 (offline-96), asserts byte-identical raw BGRA8 SHA-256 digests, writes
  PNGs and `reference/gallery-v2/README.md`.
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
if (-not $OutDir) { $OutDir = Join-Path $prismRoot 'reference\gallery-v2' }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$sico = Join-Path $sicoRoot 'target\debug\sico.exe'
$sicoApp = Join-Path $sicoRoot 'target\debug\sico-app.exe'
$runner = Join-Path $sicoRoot 'runner\sico-runner\target\debug\sico-runner.exe'
foreach ($bin in @($sico, $sicoApp, $runner)) {
    if (-not (Test-Path -LiteralPath $bin)) {
        throw "Required binary not found: $bin"
    }
}

$appDir = Join-Path $prismRoot 'apps\gallery-v2'
$src = Join-Path $appDir 'gallery-v2.sico'
$wasm = Join-Path $appDir 'gallery-v2.wasm'
$packageFile = Join-Path $appDir 'gallery-v2.sapp'
$work = Join-Path $env:TEMP ("sico-prism-gallery-v2-{0}" -f $PID)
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
    if ($pixelLen -ne ($w * $h * 4)) {
        throw "Unexpected BGRA length $pixelLen for ${w}x${h}"
    }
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
    if (Test-Path -LiteralPath $wasm) { Remove-Item -LiteralPath $wasm -Force }
    $sapp = Join-Path $work 'gallery-v2.sapp'
    & $sico build --profile script-v0 $src -o $wasm
    if ($LASTEXITCODE -ne 0) { throw "gallery-v2 build failed: $LASTEXITCODE" }

    & $sicoApp pack --script --fuel 10000000 --app-id dev.sico.gallery-v2 --app-version 0.2.0 --dev-sign $wasm -o $sapp
    if ($LASTEXITCODE -ne 0) { throw "gallery-v2 pack failed: $LASTEXITCODE" }

    if ((Get-FileHash $sapp).Hash -cne (Get-FileHash $packageFile).Hash) {
        throw 'Rebuilt gallery-v2.sapp differs from the checked-in application. Review the package before exporting.'
    }
    $inspectOut = (& $sicoApp inspect $sapp | Out-String).Trim()
    if ($LASTEXITCODE -ne 0) { throw "gallery-v2 inspect failed: $LASTEXITCODE" }
    Write-Output "GALLERY_V2_INSPECT_OK"
    Write-Output $inspectOut

    # Default-deny check: without --grant-ui must exit 121.
    $deny = Invoke-Runner @('--json', $wasm)
    if ($deny.ExitCode -ne 121) {
        throw "DEFAULT_DENY_FAILED expected=121 got=$($deny.ExitCode) stderr=$($deny.Stderr)"
    }
    Write-Output "GALLERY_V2_DEFAULT_DENY_OK exit=121"

    $frames = @(
        @{ File = 'tab0-overview-cobalt-mica.png';      Theme = 'cobalt-mica';      Tab = '0'; Desc = 'Tab 0 总览 · Cobalt + Mica' },
        @{ File = 'tab0-overview-cobalt-prism.png';     Theme = 'cobalt-prism';     Tab = '0'; Desc = 'Tab 0 总览 · Cobalt + Prism' },
        @{ File = 'tab0-overview-cobalt-glass.png';     Theme = 'cobalt-glass';     Tab = '0'; Desc = 'Tab 0 总览 · Cobalt + Glass' },
        @{ File = 'tab0-overview-terracotta-mica.png';  Theme = 'terracotta-mica';  Tab = '0'; Desc = 'Tab 0 总览 · Terracotta + Mica' },
        @{ File = 'tab0-overview-terracotta-glass.png'; Theme = 'terracotta-glass'; Tab = '0'; Desc = 'Tab 0 总览 · Terracotta + Glass' },
        @{ File = 'tab1-controls.png';                  Theme = 'cobalt-mica';      Tab = '1'; Desc = 'Tab 1 基础控件 · Cobalt + Mica' },
        @{ File = 'tab2-layout.png';                    Theme = 'cobalt-mica';      Tab = '2'; Desc = 'Tab 2 布局与滚动 · Cobalt + Mica' },
        @{ File = 'tab3-feedback.png';                  Theme = 'cobalt-mica';      Tab = '3'; Desc = 'Tab 3 反馈与媒体 · Cobalt + Mica' },
        @{ File = 'tab4-tokens.png';                    Theme = 'cobalt-mica';      Tab = '4'; Desc = 'Tab 4 设计令牌 · Cobalt + Mica' },
        @{ File = 'desktop-controls-cobalt-mica.png'; Theme = 'cobalt-mica'; Tab = '--dump-desktop'; Desc = '桌面控件 · Cobalt + Mica' },
        @{ File = 'overlay-modal-menu-cobalt-prism.png'; Theme = 'cobalt-prism'; Tab = '--dump-overlays'; Desc = '浮层 · Cobalt + Prism' }
    )

    $sicoHead = (& git -C $sicoRoot rev-parse --short HEAD).Trim()
    $sicoHash = (Get-FileHash -LiteralPath $sico -Algorithm SHA256).Hash.ToLowerInvariant()
    $runnerHash = (Get-FileHash -LiteralPath $runner -Algorithm SHA256).Hash.ToLowerInvariant()
    $wasmHash = (Get-FileHash -LiteralPath $wasm -Algorithm SHA256).Hash.ToLowerInvariant()
    $sappHash = (Get-FileHash -LiteralPath $sapp -Algorithm SHA256).Hash.ToLowerInvariant()

    $rows = @()
    foreach ($f in $frames) {
        $d1 = Join-Path $work ($f.File + '.1.bgra')
        $d2 = Join-Path $work ($f.File + '.2.bgra')
        $desktop = $f.Tab.StartsWith('--dump-')
        $expected = if ($desktop) { 'gallery-v2-desktop-dump-ok' } else { 'gallery-v2-dump-ok' }
        $appArgs = if ($desktop) { $f.Tab } elseif ($f.Tab -eq '0') { '--dump-theme'; $f.Theme } else { '--dump-tab'; $f.Tab }
        $r1 = Invoke-Runner (@('--json', '--grant-ui', '--theme', $f.Theme, '--fuel', '8000000000', '--dump-frame', $d1, $wasm, '--') + $appArgs)
        if ($r1.ExitCode -ne 0) { throw "dump1 failed for $($f.File): exit=$($r1.ExitCode) $($r1.Stderr)" }
        $r2 = Invoke-Runner (@('--json', '--grant-ui', '--theme', $f.Theme, '--fuel', '8000000000', '--dump-frame', $d2, $wasm, '--') + $appArgs)
        if ($r2.ExitCode -ne 0) { throw "dump2 failed for $($f.File): exit=$($r2.ExitCode) $($r2.Stderr)" }

        if ($r1.Stdout -cne $expected -or $r2.Stdout -cne $expected) {
            throw "UNEXPECTED_VIEW file=$($f.File) expected=$expected actual=$($r1.Stdout),$($r2.Stdout)"
        }
        $h1 = (Get-FileHash -LiteralPath $d1 -Algorithm SHA256).Hash.ToLowerInvariant()
        $h2 = (Get-FileHash -LiteralPath $d2 -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($h1 -cne $h2) {
            throw "OFFLINE_NONDETERMINISTIC file=$($f.File) run1=$h1 run2=$h2"
        }

        $pngPath = Join-Path $OutDir $f.File
        Convert-BgraToPng -BgraPath $d1 -PngPath $pngPath -ExpectedW 960 -ExpectedH 640
        $pngHash = (Get-FileHash -LiteralPath $pngPath -Algorithm SHA256).Hash.ToLowerInvariant()
        Write-Output ("GALLERY_V2_FRAME_OK file={0} theme={1} tab={2} size=960x640 dpi=offline-96 bgra_sha256={3} png_sha256={4} two_process_match=true" -f $f.File, $f.Theme, $f.Tab, $h1, $pngHash)
        $rows += "| ``$($f.File)`` | $($f.Desc) | ``960×640`` | ``offline-96`` | ``$($f.Theme)`` | ``$h1`` | ``$pngHash`` |"
    }

    $readmeLines = @(
        '# Gallery v2 参考帧（`ui@2.0.0` · `prism-v2-draft`）',
        '',
        '本目录由 `tools/export-gallery-v2.ps1` 通过双进程无头 `--dump-frame` 生成，每张帧均校验两次独立进程 BGRA8 逐字节一致。',
        '',
        ('- **证据主机**：`' + $env:COMPUTERNAME + '`（Windows x64，`offline-96` 确定性离屏帧）'),
        ('- **工具链**：编译器 `' + $CompilerToolchain + '` / runner `' + $RunnerToolchain + '`'),
        ('- **sico HEAD**：`' + $sicoHead + '`'),
        '- **二进制 SHA-256**：',
        ('  - `sico.exe`: `' + $sicoHash + '`'),
        ('  - `sico-runner.exe`: `' + $runnerHash + '`'),
        ('  - `apps/gallery-v2/gallery-v2.wasm`: `' + $wasmHash + '`'),
        ('  - `apps/gallery-v2/gallery-v2.sapp`: `' + $sappHash + '`'),
        '- **默认拒绝校验**：不传 `--grant-ui` 运行 `gallery-v2.wasm` 实测 `exit=121`。',
        '',
        '## 生成命令',
        '',
        '```powershell',
        'pwsh -NoProfile -File tools/export-gallery-v2.ps1',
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
    Write-Output ("EXPORT_GALLERY_V2_OK frames={0} host={1} sico_head={2}" -f $frames.Count, $env:COMPUTERNAME, $sicoHead)
}
finally {
    if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }
}
