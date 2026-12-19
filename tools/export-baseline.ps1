<#
.SYNOPSIS
  Verify cross-process frame_digest determinism and export baseline prism-v1 PNGs.

.DESCRIPTION
  Runs `cargo run -p sico-ui-renderer-d2d --example frame_digest --locked --offline`
  in two independent processes inside ../sico, asserts identical SHA-256 digests,
  and converts the emitted premultiplied BGRA8 frames under ../sico/target/prism-v1/
  into PNG files under ./reference/baseline/.

.PARAMETER SicoRoot
  Path to the sibling sico repository. Defaults to ../sico.

.PARAMETER OutDir
  Output directory for baseline PNGs. Defaults to ./reference/baseline.
#>
[CmdletBinding()]
param(
    [string]$SicoRoot = '',
    [string]$OutDir = '',
    [string]$Toolchain = '1.100.0-x86_64-pc-windows-gnu'
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)
Add-Type -AssemblyName System.Drawing

$prismRoot = (Resolve-Path (Split-Path -Parent $PSScriptRoot)).Path
if ([string]::IsNullOrWhiteSpace($SicoRoot)) {
    $SicoRoot = Join-Path (Split-Path -Parent $prismRoot) 'sico'
}
$sicoRootPath = (Resolve-Path -LiteralPath $SicoRoot).Path
if ([string]::IsNullOrWhiteSpace($OutDir)) {
    $OutDir = Join-Path $prismRoot 'reference\baseline'
}

$cargo = Join-Path $env:USERPROFILE '.cargo\bin\cargo.exe'
if (-not (Test-Path -LiteralPath $cargo)) {
    $cmd = Get-Command cargo -ErrorAction Stop
    $cargo = $cmd.Source
}

if ([string]::IsNullOrWhiteSpace($Toolchain)) { throw 'Toolchain must not be empty' }
$env:RUSTUP_TOOLCHAIN = $Toolchain
$sourceDir = Join-Path $sicoRootPath 'target\prism-v1'
New-Item -ItemType Directory -Force -Path $sourceDir | Out-Null
Get-ChildItem -LiteralPath $sourceDir -Filter '*.bgra' -File | Remove-Item -Force

Push-Location $sicoRootPath
$prevEap = $ErrorActionPreference
try {
    $ErrorActionPreference = 'Continue'
    $first = @(& $cargo run -q -p sico-ui-renderer-d2d --example frame_digest --locked --offline)
    if ($LASTEXITCODE -ne 0) { throw "frame_digest run #1 failed (exit=$LASTEXITCODE)" }
    $second = @(& $cargo run -q -p sico-ui-renderer-d2d --example frame_digest --locked --offline)
    if ($LASTEXITCODE -ne 0) { throw "frame_digest run #2 failed (exit=$LASTEXITCODE)" }
}
finally {
    $ErrorActionPreference = $prevEap
    Pop-Location
}

if ($first.Count -eq 0) { throw 'frame_digest produced no output' }
$diff = Compare-Object -ReferenceObject $first -DifferenceObject $second
if ($diff) {
    throw "Frame digests differed across two independent processes:`n$($diff | Out-String)"
}

Write-Output 'CROSS_PROCESS_FRAME_DIGEST_OK'
$first | ForEach-Object { Write-Output ("  " + $_) }

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$bgraFiles = @(Get-ChildItem -LiteralPath $sourceDir -Filter '*.bgra')
if ($bgraFiles.Count -eq 0) { throw "No .bgra frames found in $sourceDir" }
$expectedDigests = @{}
foreach ($line in $first) {
    if ($line -match '^(\S+) (\d+)x(\d+) ([0-9a-f]{64})$') {
        $expectedDigests["$($Matches[1])-$($Matches[2])x$($Matches[3])"] = $Matches[4]
    }
}

foreach ($file in $bgraFiles) {
    if ($file.BaseName -notmatch '^(.*)-(\d+)x(\d+)$') {
        throw "Unexpected frame filename: $($file.Name)"
    }
    $width = [int]$Matches[2]
    $height = [int]$Matches[3]
    $bytes = [System.IO.File]::ReadAllBytes($file.FullName)
    if ($bytes.Length -ne $width * $height * 4) {
        throw "Unexpected byte length for $($file.Name): $($bytes.Length)"
    }
    $expectedDigest = $expectedDigests[$file.BaseName]
    if (-not $expectedDigest) { throw "frame_digest did not declare $($file.BaseName)" }
    $actualDigest = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actualDigest -cne $expectedDigest) {
        throw "BGRA digest mismatch for $($file.Name): expected $expectedDigest actual $actualDigest"
    }
    Write-Output "BGRA_DIGEST_OK file=$($file.Name) sha256=$actualDigest"
    $bitmap = [System.Drawing.Bitmap]::new($width, $height, [System.Drawing.Imaging.PixelFormat]::Format32bppPArgb)
    try {
        $rect = [System.Drawing.Rectangle]::new(0, 0, $width, $height)
        $data = $bitmap.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::WriteOnly, $bitmap.PixelFormat)
        try {
            [System.Runtime.InteropServices.Marshal]::Copy($bytes, 0, $data.Scan0, $bytes.Length)
        }
        finally {
            $bitmap.UnlockBits($data)
        }
        $target = Join-Path $OutDir ($file.BaseName + '.png')
        $bitmap.Save($target, [System.Drawing.Imaging.ImageFormat]::Png)
        Write-Output ("exported {0} ({1}x{2})" -f $target, $width, $height)
    }
    finally {
        $bitmap.Dispose()
    }
}
