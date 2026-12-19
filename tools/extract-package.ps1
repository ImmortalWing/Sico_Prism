<#
.SYNOPSIS
  Extract the inner WebAssembly component from a signed Sico `.sapp` archive.

.DESCRIPTION
  A `.sapp` is a Sico package archive (see `crates/sico-package/src/lib.rs::parse_archive`
  in the sibling `sico` repository):

      magic 8 bytes "SAPP\r\n\x1a\n"
      u16 version (little-endian, must be 1)
      u32 entry count
      repeated: u16 path length + u64 content length + UTF-8 path + raw content

  The canonical archive stores `manifest.json` at index 0 and `app.component.wasm`
  at index 1. The `sico-runner --package` switch expects the raw component bytes,
  not the archive, so this tool extracts that entry and verifies its SHA-256
  against the value declared in the manifest before writing it out.

  The archive is parsed defensively: every offset/length is bounds-checked before
  a read, the entry count is capped, and the cursor must land exactly on EOF.
  Any violation is a typed error, never a partial write.

.PARAMETER Sapp
  Path to the `.sapp` archive.

.PARAMETER Out
  Destination path for the inner component. Parent directories are created.
  The file is replaced only after all validation and hashing succeed.

.PARAMETER ComponentPath
  Archive path of the component entry. Defaults to `app.component.wasm`.

.EXAMPLE
  .\tools\extract-package.ps1 `
    -Sapp .\apps\converter\pkgs\image_codec.sapp `
    -Out "$env:TEMP\image_codec_inner.wasm"
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Sapp,

    [Parameter(Mandatory = $true)]
    [string]$Out,

    [string]$ComponentPath = 'app.component.wasm'
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)

$sappPath = (Resolve-Path -LiteralPath $Sapp -ErrorAction Stop).Path
$magic = [byte[]]@(0x53, 0x41, 0x50, 0x50, 0x0D, 0x0A, 0x1A, 0x0A) # "SAPP\r\n\x1a\n"
$maxEntries = 64
$maxPathBytes = 4096

$stream = $null
$reader = $null
try {
    $stream = [System.IO.File]::OpenRead($sappPath)
    $reader = [System.IO.BinaryReader]::new($stream)
    $total = $stream.Length

    $header = $reader.ReadBytes(8)
    if ($header.Length -ne 8) { throw "Truncated SAPP magic in '$sappPath'." }
    for ($i = 0; $i -lt 8; $i++) {
        if ($header[$i] -ne $magic[$i]) { throw "Bad SAPP magic in '$sappPath'." }
    }

    $version = $reader.ReadUInt16()
    if ($version -ne 1) { throw "Unsupported SAPP version $version in '$sappPath'." }

    $count = $reader.ReadUInt32()
    if ($count -lt 2 -or $count -gt $maxEntries) {
        throw "Invalid SAPP entry count $count (expected 2..$maxEntries) in '$sappPath'."
    }

    $component = $null
    $manifest = $null
    $seen = @{}
    for ($i = 0; $i -lt $count; $i++) {
        $pathLen = $reader.ReadUInt16()
        if ($pathLen -eq 0 -or $pathLen -gt $maxPathBytes) {
            throw "Invalid entry path length $pathLen at entry $i in '$sappPath'."
        }
        $contentLen = $reader.ReadUInt64()
        if ($contentLen -gt [int]::MaxValue) {
            throw "Entry $i content length $contentLen exceeds the tool's in-memory limit."
        }
        $pathBytes = $reader.ReadBytes($pathLen)
        if ($pathBytes.Length -ne $pathLen) { throw "Truncated entry path at entry $i in '$sappPath'." }
        $entryPath = [System.Text.Encoding]::UTF8.GetString($pathBytes)
        $key = $entryPath.ToLowerInvariant()
        if ($seen.ContainsKey($key)) { throw "Duplicate SAPP entry '$entryPath' in '$sappPath'." }
        $seen[$key] = $true

        $content = $reader.ReadBytes([int]$contentLen)
        if ($content.Length -ne [int]$contentLen) {
            throw "Truncated content for '$entryPath' in '$sappPath'."
        }
        if ($entryPath -eq $ComponentPath) { $component = $content }
        if ($entryPath -eq 'manifest.json') { $manifest = $content }
    }

    if ($stream.Position -ne $total) {
        throw "Trailing bytes after SAPP entries in '$sappPath' (pos=$($stream.Position), size=$total)."
    }
    if ($null -eq $component) { throw "SAPP archive '$sappPath' has no '$ComponentPath' entry." }
    if ($null -eq $manifest) { throw "SAPP archive '$sappPath' has no 'manifest.json' entry." }

    $manifestText = [System.Text.Encoding]::UTF8.GetString($manifest)
    $manifestObj = $manifestText | ConvertFrom-Json
    # Accept both a top-level `component` object and a nested `manifest.component`
    # shape without strict-mode errors on absent properties.
    $expected = $null
    if ($manifestObj.PSObject.Properties.Name -contains 'component' -and
        $manifestObj.component.PSObject.Properties.Name -contains 'sha256') {
        $expected = $manifestObj.component.sha256
    }
    elseif ($manifestObj.PSObject.Properties.Name -contains 'manifest' -and
            $manifestObj.manifest.PSObject.Properties.Name -contains 'component' -and
            $manifestObj.manifest.component.PSObject.Properties.Name -contains 'sha256') {
        $expected = $manifestObj.manifest.component.sha256
    }
    if ([string]::IsNullOrWhiteSpace($expected)) {
        throw "Manifest in '$sappPath' declares no component SHA-256."
    }

    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $actual = -join ($sha.ComputeHash($component) | ForEach-Object { $_.ToString('x2') })
    }
    finally {
        $sha.Dispose()
    }
    if ($actual -ne $expected.ToLowerInvariant()) {
        throw "Component SHA-256 mismatch in '$sappPath': expected $expected, got $actual."
    }

    $outFull = [System.IO.Path]::GetFullPath($Out)
    $outParent = [System.IO.Path]::GetDirectoryName($outFull)
    if (-not [string]::IsNullOrWhiteSpace($outParent)) {
        [System.IO.Directory]::CreateDirectory($outParent) | Out-Null
    }
    [System.IO.File]::WriteAllBytes($outFull, $component)
    Write-Output ("extracted {0} -> {1} ({2} bytes, sha256={3})" -f $ComponentPath, $outFull, $component.Length, $actual)
}
finally {
    if ($reader) { $reader.Dispose() }
    elseif ($stream) { $stream.Dispose() }
}
