[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$prismRoot = Resolve-Path (Join-Path $PSScriptRoot '..')
$designPath = Join-Path $prismRoot 'DESIGN.md'
$tokensPath = Join-Path $prismRoot '..\sico\crates\sico-ui-renderer-d2d\src\tokens.rs'
$design = Get-Content -Raw -LiteralPath $designPath
$tokens = Get-Content -Raw -LiteralPath $tokensPath

$expected = [ordered]@{
    'color.accent' = @{ Rust = 'ACCENT'; Hex = '#007C83' }
    'color.accent-border' = @{ Rust = 'ACCENT_BORDER'; Hex = '#006A70' }
    'color.accent-hover' = @{ Rust = 'ACCENT_HOVER'; Hex = '#006A70' }
    'color.accent-pressed' = @{ Rust = 'ACCENT_PRESSED'; Hex = '#00585E' }
    'color.accent-highlight' = @{ Rust = 'ACCENT_HIGHLIGHT'; Hex = '#18B7B0' }
    'color.background' = @{ Rust = 'BACKGROUND'; Hex = '#F5F4F0' }
    'color.surface' = @{ Rust = 'SURFACE'; Hex = '#FFFFFF' }
    'color.surface-subtle' = @{ Rust = 'SURFACE_SUBTLE'; Hex = '#ECEBE6' }
    'color.border' = @{ Rust = 'CONTROL_BORDER'; Hex = '#C9CDD0' }
    'color.border-strong' = @{ Rust = 'BORDER_STRONG'; Hex = '#858B91' }
    'color.text-primary' = @{ Rust = 'TEXT_PRIMARY'; Hex = '#1D232A' }
    'color.text-secondary' = @{ Rust = 'TEXT_SECONDARY'; Hex = '#56616C' }
    'color.on-accent' = @{ Rust = 'TEXT_ON_ACCENT'; Hex = '#FFFFFF' }
    'color.warning' = @{ Rust = 'WARNING'; Hex = '#8A4B00' }
    'color.error' = @{ Rust = 'ERROR'; Hex = '#B3261E' }
    'color.success' = @{ Rust = 'SUCCESS'; Hex = '#237A57' }
}

$failures = @()
foreach ($entry in $expected.GetEnumerator()) {
    $name = $entry.Key
    $rustName = $entry.Value.Rust
    $hex = $entry.Value.Hex
    $pattern = "pub const ${rustName}: u32 = 0x([0-9A-Fa-f_]+);"
    $match = [regex]::Match($tokens, $pattern)
    if (-not $match.Success) {
        $failures += "TOKEN_MISSING rust=$rustName design=$name"
        continue
    }
    $packed = [Convert]::ToInt32($match.Groups[1].Value.Replace('_', ''), 16)
    $actual = '#{0:X6}' -f ($packed -band 0xFFFFFF)
    if ($actual -cne $hex) {
        $failures += "TOKEN_VALUE_MISMATCH rust=$rustName expected=$hex actual=$actual"
    }
    if ($design -notmatch [regex]::Escape($name) -or $design -notmatch [regex]::Escape($hex)) {
        $failures += "DESIGN_TOKEN_MISSING design=$name value=$hex"
    }
}

if ($design -notmatch 'prism-v1\.1' -or $tokens -notmatch 'TOKEN_SET_VERSION: &str = "prism-v1\.1"') {
    $failures += 'TOKEN_VERSION_MISMATCH expected=prism-v1.1'
}
if ($failures.Count -gt 0) {
    $failures | ForEach-Object { Write-Output $_ }
    throw "Token parity failed ($($failures.Count) issue(s))"
}
Write-Output "PRISM_TOKEN_PARITY_OK colors=$($expected.Count) version=prism-v1.1"
