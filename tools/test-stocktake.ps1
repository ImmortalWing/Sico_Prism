#requires -Version 7.0
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$prism = Split-Path -Parent $PSScriptRoot
$root = (Resolve-Path "$prism/../sico").Path
$app = Join-Path $prism 'apps/data-viewer'
$source = Join-Path $app 'stocktake.sico'
$compiler = "$root/target/debug/sico.exe"
$runner = "$root/runner/sico-runner/target/debug/sico-runner.exe"
$wasm = Join-Path $env:TEMP ("stocktake-{0}.wasm" -f [guid]::NewGuid())
$header = 'sku,book,counted'
$script:passed = 0

function Test-StocktakeCase {
    param([string]$Name, [byte[]]$Bytes, [int]$ExitCode, [string]$Expected)
    $psi = [Diagnostics.ProcessStartInfo]::new($runner)
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardInput = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    foreach ($arg in @('--json','--fuel','8000000000','--package',"$app/pkgs/csv_io.sapp",$wasm)) {
        $psi.ArgumentList.Add($arg)
    }
    $proc = [Diagnostics.Process]::Start($psi)
    try {
        $out = $proc.StandardOutput.ReadToEndAsync()
        $err = $proc.StandardError.ReadToEndAsync()
        $proc.StandardInput.BaseStream.Write($Bytes)
        $proc.StandardInput.Close()
        if (-not $proc.WaitForExit(30000)) { $proc.Kill(); throw "$Name timed out" }
        $actual = if ($ExitCode -eq 0) { $out.Result } else { $err.Result }
        $other = if ($ExitCode -eq 0) { $err.Result } else { $out.Result }
        if ($proc.ExitCode -ne $ExitCode -or $actual -cne $Expected -or $other.Length) {
            throw "$Name exit=$($proc.ExitCode) stdout=[$($out.Result)] stderr=[$($err.Result)] expected=[$Expected]"
        }
        $script:passed++
        Write-Output "[PASS] $Name"
    }
    finally { $proc.Dispose() }
}

try {
    & $compiler check $source
    if ($LASTEXITCODE) { throw 'stocktake check failed' }
    & $compiler build --profile script-v0 -o $wasm $source
    if ($LASTEXITCODE) { throw 'stocktake build failed' }
    $sample = [IO.File]::ReadAllBytes("$app/stocktake.csv")
    $expected = "sku,delta,status|101,-3,short|102,0,match|103,5,over".Replace('|', [char]10)
    Test-StocktakeCase 'sample' $sample 0 $expected
    Test-StocktakeCase 'repeat' $sample 0 $expected
    $lf = [char]10
    $csv = "$header$lf" + ((1..32 | ForEach-Object { "$_,0,999999999" }) -join $lf)
    $full = "sku,delta,status$lf" + ((1..32 | ForEach-Object { "$_,999999999,over" }) -join $lf)
    Test-StocktakeCase '32 rows' ([Text.Encoding]::UTF8.GetBytes($csv)) 0 $full
    $cases = [ordered]@{
        '33 rows' = @(("$csv$lf" + '33,0,0'), 'stocktake.limit')
        'byte cap' = @(('x' * 4097), 'stocktake.limit')
        'no items' = @($header, 'stocktake.empty')
        'wrong header' = @(("sku,book,actual$lf" + '1,2,3'), 'stocktake.schema')
        'extra column' = @(("sku,book,counted,other$lf" + '1,2,3,4'), 'stocktake.schema')
        'duplicate' = @(("$header$lf" + "1,0,1$lf" + '1,1,0'), 'stocktake.duplicate')
        'fraction' = @(("$header$lf" + '1,2,3.5'), 'stocktake.number')
        'negative' = @(("$header$lf" + '1,-2,3'), 'stocktake.number')
        'missing' = @(("$header$lf" + '1,,3'), 'stocktake.number')
        'too large' = @(("$header$lf" + '1,0,1000000000'), 'stocktake.number')
        'malformed CSV' = @(("$header$lf" + '1,0,"3'), 'csv.invalid-quote')
    }
    foreach ($pair in $cases.GetEnumerator()) {
        Test-StocktakeCase $pair.Key ([Text.Encoding]::UTF8.GetBytes($pair.Value[0])) 1 $pair.Value[1]
    }
    Write-Output "STOCKTAKE_OK cases=$script:passed"
}
finally { Remove-Item -LiteralPath $wasm -ErrorAction SilentlyContinue }
