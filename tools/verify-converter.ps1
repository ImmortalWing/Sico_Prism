[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Add-Type -AssemblyName System.Drawing

$prismRoot = Resolve-Path (Join-Path $PSScriptRoot '..')
$sicoRoot = Resolve-Path (Join-Path $prismRoot '..\sico')
$appDir = Join-Path $prismRoot 'apps\converter'
$testRoot = Join-Path $env:TEMP ("sico-prism-converter-acceptance-{0}" -f $PID)
$script:Runner = Join-Path $sicoRoot 'runner\sico-runner\target\debug\sico-runner.exe'
$script:Common = @()

Add-Type -TypeDefinition @'
using System;
public static class PngCrc32 {
    public static uint Compute(byte[] bytes, int start, int length) {
        uint crc = 0xFFFFFFFF;
        for (int offset = start; offset < start + length; offset++) {
            crc ^= bytes[offset];
            for (int bit = 0; bit < 8; bit++) {
                crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
            }
        }
        return crc ^ 0xFFFFFFFF;
    }
}
'@

function Get-Crc32 {
    param([byte[]]$Bytes, [int]$Start, [int]$Length)
    return [PngCrc32]::Compute($Bytes, $Start, $Length)
}

function Set-BigEndian {
    param([byte[]]$Bytes, [int]$Offset, [uint32]$Value)
    $Bytes[$Offset] = [byte](($Value -shr 24) -band 0xFF)
    $Bytes[$Offset + 1] = [byte](($Value -shr 16) -band 0xFF)
    $Bytes[$Offset + 2] = [byte](($Value -shr 8) -band 0xFF)
    $Bytes[$Offset + 3] = [byte]($Value -band 0xFF)
}

function Repair-IhdrCrc {
    param([byte[]]$Bytes)
    $crc = Get-Crc32 -Bytes $Bytes -Start 12 -Length 17
    Set-BigEndian -Bytes $Bytes -Offset 29 -Value $crc
}

function Invoke-Convert {
    param([string]$InputName, [string]$OutputName, [switch]$Cancel)
    $arguments = @($script:Common)
    if ($Cancel) {
        $arguments = @($script:Common[0..($script:Common.Count - 2)]) + @('--cancel-after-ms', '1', $script:Common[-1])
    }
    $previousEap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $text = @("" | & $script:Runner @arguments -- --convert $InputName $OutputName 2>&1)
    $exitCode = $LASTEXITCODE
    $ErrorActionPreference = $previousEap
    return [pscustomobject]@{
        Exit = $exitCode
        Text = $text -join "`n"
        Output = Join-Path $testRoot $OutputName
    }
}

function Assert-NoOutput {
    param([string]$Name, [string]$ExpectedText, [string]$InputName, [string]$OutputName, [switch]$Cancel)
    $result = Invoke-Convert -InputName $InputName -OutputName $OutputName -Cancel:$Cancel
    if ($result.Exit -ne 1 -or $result.Text -notmatch $ExpectedText) {
        throw "$Name missing typed outcome '$ExpectedText': exit=$($result.Exit) $($result.Text)"
    }
    if (Test-Path -LiteralPath $result.Output) {
        throw "$Name left an output file: $($result.Output)"
    }
    Write-Output "CONVERTER_CASE_OK name=$Name outcome=typed-no-output"
}

if (Test-Path -LiteralPath $testRoot) {
    Remove-Item -LiteralPath $testRoot -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $testRoot | Out-Null

try {
    $inputPng = Join-Path $testRoot 'input.png'
    $bitmap = [System.Drawing.Bitmap]::new(16, 16)
    try {
        for ($y = 0; $y -lt 16; $y++) {
            for ($x = 0; $x -lt 16; $x++) {
                $bitmap.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(255, ($x * 13) % 256, ($y * 17) % 256, (($x + $y) * 9) % 256))
            }
        }
        $bitmap.Save($inputPng, [System.Drawing.Imaging.ImageFormat]::Png)
    }
    finally { $bitmap.Dispose() }

    $sico = Join-Path $sicoRoot 'target\debug\sico.exe'
    $wasm = Join-Path $testRoot 'converter.component.wasm'
    & $sico build --profile script-v0 -o $wasm (Join-Path $appDir 'converter.sico')
    if ($LASTEXITCODE -ne 0) { throw "converter build failed: $LASTEXITCODE" }
    $script:Common = @(
        '--json', '--grant-ui', '--picker',
        '--package', (Join-Path $appDir 'pkgs\image_codec.sapp'),
        '--fs-read-root', $testRoot,
        '--fs-write-root', $testRoot,
        $wasm
    )

    [System.IO.File]::WriteAllBytes((Join-Path $testRoot 'bad.png'), [byte[]]@(0, 1, 2, 3, 4, 5, 6, 7))
    Assert-NoOutput -Name 'bad-signature' -ExpectedText 'decode:' -InputName 'bad.png' -OutputName 'bad-output.png'

    $valid = [System.IO.File]::ReadAllBytes($inputPng)
    [System.IO.File]::WriteAllBytes((Join-Path $testRoot 'truncated.png'), $valid[0..19])
    Assert-NoOutput -Name 'truncated' -ExpectedText 'decode:' -InputName 'truncated.png' -OutputName 'truncated-output.png'

    $trailing = New-Object byte[] ($valid.Length + 4)
    [Array]::Copy($valid, $trailing, $valid.Length)
    $trailing[$valid.Length] = 0xDE
    $trailing[$valid.Length + 1] = 0xAD
    $trailing[$valid.Length + 2] = 0xBE
    $trailing[$valid.Length + 3] = 0xEF
    [System.IO.File]::WriteAllBytes((Join-Path $testRoot 'trailing.png'), $trailing)
    Assert-NoOutput -Name 'trailing-data' -ExpectedText 'decode:' -InputName 'trailing.png' -OutputName 'trailing-output.png'

    $oversized = [byte[]]$valid.Clone()
    Set-BigEndian -Bytes $oversized -Offset 16 -Value ([uint32]100000)
    Set-BigEndian -Bytes $oversized -Offset 20 -Value ([uint32]100000)
    Repair-IhdrCrc -Bytes $oversized
    [System.IO.File]::WriteAllBytes((Join-Path $testRoot 'oversized.png'), $oversized)
    Assert-NoOutput -Name 'oversized-dimensions' -ExpectedText 'decode:' -InputName 'oversized.png' -OutputName 'oversized-output.png'

    $unsupported = [byte[]]$valid.Clone()
    $unsupported[25] = 7
    Repair-IhdrCrc -Bytes $unsupported
    [System.IO.File]::WriteAllBytes((Join-Path $testRoot 'unsupported.png'), $unsupported)
    Assert-NoOutput -Name 'unsupported-color-type' -ExpectedText 'decode:' -InputName 'unsupported.png' -OutputName 'unsupported-output.png'

    $cancel = Invoke-Convert -InputName 'input.png' -OutputName 'cancel-output.png' -Cancel
    if ($cancel.Text -notmatch 'cancel|Cancel') {
        throw "cancellation missing typed outcome: $($cancel.Text)"
    }
    $cancelState = 'none'
    if (Test-Path -LiteralPath $cancel.Output) {
        try {
            $committed = [System.Drawing.Image]::FromFile($cancel.Output)
            $committed.Dispose()
            $cancelState = 'complete'
        } catch {
            throw "cancellation left a partial/corrupt output: $($cancel.Output)"
        }
    }
    Write-Output "CONVERTER_CASE_OK name=cancellation outcome=typed output=$cancelState"

    $saveFailure = Invoke-Convert -InputName 'input.png' -OutputName 'missing\out.png'
    if ($saveFailure.Exit -ne 1 -or $saveFailure.Text -notmatch 'write:') {
        throw "save-path failure missing typed write outcome: $($saveFailure.Text)"
    }
    if (Test-Path -LiteralPath $saveFailure.Output) { throw 'save-path failure produced output' }
    Write-Output 'CONVERTER_CASE_OK name=save-path-failure outcome=typed-no-output'

    $repeat1 = Invoke-Convert -InputName 'input.png' -OutputName 'repeat-1.png'
    $repeat2 = Invoke-Convert -InputName 'input.png' -OutputName 'repeat-2.png'
    if ($repeat1.Exit -ne 0 -or $repeat2.Exit -ne 0 -or $repeat1.Text -notmatch 'saved:' -or $repeat2.Text -notmatch 'saved:') {
        throw "repeat conversion failed: $($repeat1.Text) / $($repeat2.Text)"
    }
    $hash1 = (Get-FileHash -LiteralPath $repeat1.Output -Algorithm SHA256).Hash
    $hash2 = (Get-FileHash -LiteralPath $repeat2.Output -Algorithm SHA256).Hash
    if ($hash1 -cne $hash2) { throw 'repeat conversion was not byte stable' }
    Write-Output 'CONVERTER_CASE_OK name=byte-stable-repeat outcome=saved-identical'

    for ($sample = 0; $sample -lt 3; $sample++) {
        $name = "batch-$sample.png"
        $batch = Invoke-Convert -InputName 'input.png' -OutputName $name
        if ($batch.Exit -ne 0 -or $batch.Text -notmatch 'saved:' -or -not (Test-Path -LiteralPath $batch.Output)) {
            throw "batch sample $sample failed: $($batch.Text)"
        }
        $actual = (Get-FileHash -LiteralPath $batch.Output -Algorithm SHA256).Hash
        if ($actual -cne $hash1) { throw "batch sample $sample digest differed" }
    }
    Write-Output 'CONVERTER_CASE_OK name=bounded-batch-sampling samples=3'
    Write-Output 'VERIFY_CONVERTER_OK cases=9 evidence=clean-room-consumer'
}
finally {
    if (Test-Path -LiteralPath $testRoot) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
}
