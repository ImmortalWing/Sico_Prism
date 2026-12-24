[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Add-Type -AssemblyName System.Drawing

$prismRoot = Resolve-Path (Join-Path $PSScriptRoot '..')
$sicoRoot = Resolve-Path (Join-Path $prismRoot '..\sico')
$appDir = Join-Path $prismRoot 'apps\converter'
$testRoot = Join-Path $env:TEMP ("sico-prism-converter-test-{0}" -f $PID)

if (Test-Path -LiteralPath $testRoot) {
    Remove-Item -LiteralPath $testRoot -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $testRoot | Out-Null

try {
    $inputPng = Join-Path $testRoot 'input.png'
    $bitmap = [System.Drawing.Bitmap]::new(2, 1)
    try {
        $bitmap.SetPixel(0, 0, [System.Drawing.Color]::FromArgb(255, 10, 20, 30))
        $bitmap.SetPixel(1, 0, [System.Drawing.Color]::FromArgb(255, 200, 100, 50))
        $bitmap.Save($inputPng, [System.Drawing.Imaging.ImageFormat]::Png)
    }
    finally { $bitmap.Dispose() }

    $sico = Join-Path $sicoRoot 'target\debug\sico.exe'
    $runner = Join-Path $sicoRoot 'runner\sico-runner\target\debug\sico-runner.exe'
    $wasm = Join-Path $testRoot 'converter.component.wasm'
    & $sico build --profile script-v0 -o $wasm (Join-Path $appDir 'converter.sico')
    if ($LASTEXITCODE -ne 0) { throw "converter build failed: $LASTEXITCODE" }

    $common = @(
        '--json', '--grant-ui', '--picker',
        '--package', (Join-Path $appDir 'pkgs\image_codec.sapp'),
        '--fs-read-root', $testRoot,
        '--fs-write-root', $testRoot,
        $wasm
    )
    $output1 = Join-Path $testRoot 'output-1.png'
    $first = @("" | & $runner @common -- --convert 'input.png' 'output-1.png')
    if ($LASTEXITCODE -ne 0) { throw "first conversion failed: $($first -join "`n")" }
    if (-not (Test-Path -LiteralPath $output1 -PathType Leaf)) {
        throw "converter produced no output: $($first -join "`n")"
    }

    $output2 = Join-Path $testRoot 'output-2.png'
    $second = @("" | & $runner @common -- --convert 'input.png' 'output-2.png')
    if ($LASTEXITCODE -ne 0) { throw "second conversion failed: $($second -join "`n")" }
    $hash1 = (Get-FileHash -LiteralPath $output1 -Algorithm SHA256).Hash
    $hash2 = (Get-FileHash -LiteralPath $output2 -Algorithm SHA256).Hash
    if ($hash1 -cne $hash2) { throw "repeat conversion differed: $hash1 vs $hash2" }
    Write-Output "[PASS] real PNG re-encode and byte-stable repeat sha256=$($hash1.ToLowerInvariant())"

    $bad = Join-Path $testRoot 'bad.png'
    [System.IO.File]::WriteAllBytes($bad, [byte[]]@(0, 1, 2, 3, 4, 5, 6, 7))
    $badOutput = Join-Path $testRoot 'bad-output.png'
    $badResult = @("" | & $runner @common -- --convert 'bad.png' 'bad-output.png')
    if ($LASTEXITCODE -ne 1) { throw "bad signature should exit 1, got $LASTEXITCODE" }
    if (($badResult -join "`n") -notmatch 'decode:') {
        throw "bad signature did not return a typed decode status: $($badResult -join "`n")"
    }
    if (Test-Path -LiteralPath $badOutput) { throw 'bad signature left an output file' }
    $badRepeat = @("" | & $runner @common -- --convert 'bad.png' 'output-1.png')
    if ($LASTEXITCODE -ne 1 -or ($badRepeat -join '') -notmatch 'decode:' -or
        (Get-FileHash -LiteralPath $output1 -Algorithm SHA256).Hash -cne $hash1) {
        throw 'bad input must fail and preserve the existing destination'
    }
    Write-Output '[PASS] bad signature exits 1 without creating or replacing output'

    $uiResult = @("" | & $runner @common -- 'ui-smoke')
    if ($LASTEXITCODE -ne 0) { throw "UI smoke failed: $($uiResult -join "`n")" }
    if ([string]::IsNullOrWhiteSpace(($uiResult -join "`n"))) {
        throw 'UI smoke returned no guest status output'
    }
    Write-Output '[PASS] bounded real-window UI smoke; CJK state is covered by reference PNG visual audit'
    Write-Output 'CONVERTER_TESTS_OK'
}
finally {
    if (Test-Path -LiteralPath $testRoot) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
}
