<#
.SYNOPSIS
  Verify all WCAG 2.1 contrast baselines frozen in DESIGN.md §3.2.

.DESCRIPTION
  Computes relative luminance and contrast ratio for every foreground/background
  token pair in DESIGN.md §3.2, asserts reproduction of the 7 frozen baseline
  ratios (to 2 decimal places) and enforces the >= 4.5:1 AA normal-text floor.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)

function Get-LinearChannel([int]$byteVal) {
    $c = $byteVal / 255.0
    if ($c -le 0.04045) { return $c / 12.92 }
    return [Math]::Pow(($c + 0.055) / 1.055, 2.4)
}

function Get-Luminance([string]$hex) {
    $h = $hex.TrimStart('#')
    $r = Get-LinearChannel ([Convert]::ToInt32($h.Substring(0, 2), 16))
    $g = Get-LinearChannel ([Convert]::ToInt32($h.Substring(2, 2), 16))
    $b = Get-LinearChannel ([Convert]::ToInt32($h.Substring(4, 2), 16))
    return 0.2126 * $r + 0.7152 * $g + 0.0722 * $b
}

function Get-ContrastRatio([string]$fg, [string]$bg) {
    $l1 = Get-Luminance $fg
    $l2 = Get-Luminance $bg
    $lighter = [Math]::Max($l1, $l2)
    $darker = [Math]::Min($l1, $l2)
    return ($lighter + 0.05) / ($darker + 0.05)
}

$pairs = @(
    @{ Name = 'text-primary / background';   Fg = '#1D232A'; Bg = '#F5F4F0'; Expected = 14.39; Min = 4.5 },
    @{ Name = 'text-secondary / background'; Fg = '#56616C'; Bg = '#F5F4F0'; Expected =  5.74; Min = 4.5 },
    @{ Name = 'on-accent / accent';          Fg = '#FFFFFF'; Bg = '#007C83'; Expected =  4.99; Min = 4.5 },
    @{ Name = 'accent / background';         Fg = '#007C83'; Bg = '#F5F4F0'; Expected =  4.53; Min = 4.5 },
    @{ Name = 'warning / background';        Fg = '#8A4B00'; Bg = '#F5F4F0'; Expected =  6.18; Min = 4.5 },
    @{ Name = 'error / background';          Fg = '#B3261E'; Bg = '#F5F4F0'; Expected =  5.94; Min = 4.5 },
    @{ Name = 'success / background';        Fg = '#237A57'; Bg = '#F5F4F0'; Expected =  4.78; Min = 4.5 }
)

$failed = 0
foreach ($p in $pairs) {
    $ratio = [Math]::Round((Get-ContrastRatio $p.Fg $p.Bg), 2)
    $matchExpected = [Math]::Abs($ratio - $p.Expected) -le 0.01
    $meetsMin = $ratio -ge $p.Min
    $status = if ($matchExpected -and $meetsMin) { 'PASS' } else { $failed++; 'FAIL' }
    Write-Output ("[{0}] {1,-30} {2} / {3} = {4:N2}:1 (expected {5:N2}:1, min {6:N1}:1)" -f $status, $p.Name, $p.Fg, $p.Bg, $ratio, $p.Expected, $p.Min)
}

if ($failed -gt 0) {
    throw "Contrast verification failed ($failed pair(s))."
}
Write-Output 'PRISM_CONTRAST_OK pairs=7'
