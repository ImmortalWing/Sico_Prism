#requires -Version 7.0
# Builds only to a fresh temporary folder. No real clipboard, picker or guest filesystem grants.
[CmdletBinding()]
param([string]$SicoRoot = (Join-Path $PSScriptRoot "../../sico"))
$ErrorActionPreference = 'Stop'
$compiler = (Resolve-Path "$SicoRoot/target/debug/sico.exe").Path
$runner = (Resolve-Path "$SicoRoot/runner/sico-runner/target/debug/sico-runner.exe").Path
$app = (Resolve-Path "$PSScriptRoot/../apps/data-viewer").Path
$dir = New-Item -ItemType Directory -Path (Join-Path $env:TEMP ("sico-data-review-" + [guid]::NewGuid()))
$wasm = Join-Path $dir 'data-viewer.wasm'
try {
    & $compiler check "$app/data-viewer.sico"
    if ($LASTEXITCODE -ne 0) { throw 'check failed' }
    & $compiler build --profile script-v0 -o $wasm "$app/data-viewer.sico"
    if ($LASTEXITCODE -ne 0) { throw 'build failed' }
    $cases = @(
        @(768, 56, '8000000000'), @(1536, 56, '8000000000'),
        @(768, 86, '8000000000'), @(1536, 86, '8000000000'),
        @(1536, 86, '100000000000')
    )
    foreach ($case in $cases) {
        $rows, $minimum, $fuel = $case
        $data = "团队,成员,分数`n" + ((1..$rows | ForEach-Object { "组$($_%3),人$_,$($minimum+$_%14)" }) -join "`n")
        $psi = [System.Diagnostics.ProcessStartInfo]::new($runner)
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $psi.RedirectStandardInput = $true
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        foreach ($arg in @('--json','--grant-ui','--theme','cobalt-mica','--fuel',$fuel,
            '--package',"$app/pkgs/csv_io.sapp",'--package',"$app/pkgs/dataframe.sapp",
            $wasm,'--','--dump-tab','0')) { $psi.ArgumentList.Add($arg) }
        $proc = [System.Diagnostics.Process]::Start($psi)
        try {
            $stdout = $proc.StandardOutput.ReadToEndAsync()
            $stderr = $proc.StandardError.ReadToEndAsync()
            $proc.StandardInput.BaseStream.Write([Text.Encoding]::UTF8.GetBytes($data))
            $proc.StandardInput.Close()
            if (!$proc.WaitForExit(60000)) { $proc.Kill(); throw 'runner timeout' }
            [pscustomobject]@{
                rows=$rows; minScore=$minimum; fuel=$fuel; exit=$proc.ExitCode
                stdout=$stdout.Result.Trim(); stderr=$stderr.Result.Trim()
            } | ConvertTo-Json -Compress
        }
        finally { $proc.Dispose() }
    }
}
finally {
    if (Test-Path -LiteralPath $wasm) { Remove-Item -LiteralPath $wasm }
    if (@(Get-ChildItem -Force -LiteralPath $dir).Count -eq 0) { Remove-Item -LiteralPath $dir }
}
