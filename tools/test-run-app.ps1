[CmdletBinding()]
param()

# Add-Type can emit standalone fixture EXEs only in Windows PowerShell.
if ($PSVersionTable.PSEdition -eq 'Core') {
    $desktop = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    Write-Output 'Using Windows PowerShell for Add-Type executable fixtures.'
    & $desktop -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath
    exit $LASTEXITCODE
}

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$testRoot = Join-Path $env:TEMP ("sico-prism-run-app-test-{0}" -f $PID)

function Assert-Equal {
    param([int]$Expected, [int]$Actual, [string]$Name)
    if ($Actual -ne $Expected) {
        throw "$Name expected exit $Expected but got $Actual"
    }
    Write-Output "[PASS] $Name exit=$Actual"
}

function New-ConsoleFixture {
    param([string]$Path, [string]$Source)
    Add-Type -TypeDefinition $Source -OutputAssembly $Path -OutputType ConsoleApplication
}

if (Test-Path -LiteralPath $testRoot) {
    Remove-Item -LiteralPath $testRoot -Recurse -Force
}

try {
    $sicoRoot = Join-Path $testRoot 'sico'
    # Keep fake 1-byte builds out of the real applications.
    $prismRoot = Join-Path $testRoot 'prism'
    $runApp = Join-Path $prismRoot 'tools\run-app.ps1'
    New-Item -ItemType Directory -Path (Split-Path -Parent $runApp) -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'run-app.ps1') -Destination $runApp
    foreach ($app in 'converter','data-viewer','gallery-v2') {
        $fixture = Join-Path $prismRoot "apps\$app"
        New-Item -ItemType Directory -Path "$fixture\pkgs" -Force | Out-Null
        Set-Content -LiteralPath "$fixture\$app.sico" -Value '// test fixture'
        Set-Content -LiteralPath "$fixture\pkgs\unused.sapp" -Value 'unrelated'
    }
    foreach ($name in 'csv_io','dataframe') {
        Set-Content -LiteralPath "$prismRoot\apps\data-viewer\pkgs\$name.sapp" -Value 'fixture'
    }
    $appDir = Join-Path $prismRoot 'apps\converter'
    $releaseDir = Join-Path $sicoRoot 'target\release'
    $runnerDir = Join-Path $sicoRoot 'runner\sico-runner\target\debug'
    New-Item -ItemType Directory -Force -Path $releaseDir, $runnerDir, $appDir | Out-Null
    $packagePath = Join-Path $appDir 'pkgs\image_codec.sapp'
    Set-Content -LiteralPath $packagePath -Value 'fixture'

    $sicoSource = @'
using System;
using System.IO;
public static class SicoFixture {
    public static int Main(string[] args) {
        for (int i = 0; i < args.Length - 1; i++) {
            if (args[i] == "-o" || args[i] == "--output") {
                File.WriteAllBytes(args[i + 1], new byte[] { 0 });
                return 0;
            }
        }
        return 2;
    }
}
'@
    $runnerSource = @'
using System;
using System.IO;
public static class RunnerFixture {
    public static int Main(string[] args) {
        string record = Environment.GetEnvironmentVariable("SICO_TEST_RUNNER_ARGS");
        if (!String.IsNullOrEmpty(record)) {
            File.WriteAllLines(record, args);
        }
        string code = Environment.GetEnvironmentVariable("SICO_TEST_RUNNER_EXIT");
        return String.IsNullOrEmpty(code) ? 0 : Int32.Parse(code);
    }
}
'@
    New-ConsoleFixture -Path (Join-Path $releaseDir 'sico.exe') -Source $sicoSource
    $runnerExe = Join-Path $runnerDir 'sico-runner.exe'
    New-ConsoleFixture -Path $runnerExe -Source $runnerSource

    $env:SICO_TEST_RUNNER_EXIT = '3'
    & powershell -NoProfile -ExecutionPolicy Bypass -File $runApp -App converter -NoShow -SicoRoot $sicoRoot | Out-Null
    Assert-Equal -Expected 3 -Actual $LASTEXITCODE -Name 'nonzero child propagation'

    $env:SICO_TEST_RUNNER_EXIT = '126'
    & powershell -NoProfile -ExecutionPolicy Bypass -File $runApp -App converter -NoShow -SicoRoot $sicoRoot | Out-Null
    Assert-Equal -Expected 126 -Actual $LASTEXITCODE -Name 'launch failure propagation'

    $argsPath = Join-Path $testRoot 'runner-args.txt'
    $env:SICO_TEST_RUNNER_ARGS = $argsPath
    $env:SICO_TEST_RUNNER_EXIT = '0'
    & powershell -NoProfile -ExecutionPolicy Bypass -File $runApp -App converter -NoShow -SicoRoot $sicoRoot | Out-Null
    Assert-Equal -Expected 0 -Actual $LASTEXITCODE -Name 'successful fixture launch'
    $runnerArgs = @(Get-Content -LiteralPath $argsPath)
    if ($runnerArgs -notcontains '--picker') {
        throw "converter picker grant missing: $($runnerArgs -join ' ')"
    }
    $packageIndex = [Array]::IndexOf($runnerArgs, '--package')
    if ($packageIndex -lt 0 -or $packageIndex + 1 -ge $runnerArgs.Count) {
        throw "converter package argument missing: $($runnerArgs -join ' ')"
    }
    if ($runnerArgs[$packageIndex + 1] -ne $packagePath) {
        throw "converter must pass the pinned .sapp to the runner: $($runnerArgs[$packageIndex + 1])"
    }
    if ($runnerArgs -notcontains '--fs-read-root' -or $runnerArgs -notcontains '--fs-write-root') {
        throw "converter filesystem grants missing: $($runnerArgs -join ' ')"
    }
    if ($runnerArgs -contains '--show-window') {
        throw "headless launch unexpectedly requested a visible window: $($runnerArgs -join ' ')"
    }
    Write-Output '[PASS] converter package and filesystem arguments'

    & powershell -NoProfile -ExecutionPolicy Bypass -File $runApp -App converter -SicoRoot $sicoRoot | Out-Null
    Assert-Equal -Expected 0 -Actual $LASTEXITCODE -Name 'interactive fixture launch'
    $interactiveArgs = @(Get-Content -LiteralPath $argsPath)
    if ($interactiveArgs -notcontains '--show-window') {
        throw "interactive launch did not request explicit window visibility: $($interactiveArgs -join ' ')"
    }
    Write-Output '[PASS] explicit interactive window visibility'

    $runnerSourceDir = Join-Path $sicoRoot 'runner\sico-runner\src'
    New-Item -ItemType Directory -Force -Path $runnerSourceDir | Out-Null
    $newerSource = Join-Path $runnerSourceDir 'ui.rs'
    Set-Content -LiteralPath $newerSource -Value '// newer than runner' -NoNewline
    $runnerExeItem = Get-Item -LiteralPath $runnerExe
    $runnerExeItem.LastWriteTime = (Get-Date).AddDays(-2)
    (Get-Item -LiteralPath $newerSource).LastWriteTime = Get-Date
    $previousEap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $staleText = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $runApp -App converter -NoShow -SicoRoot $sicoRoot 2>&1)
    $staleExit = $LASTEXITCODE
    $ErrorActionPreference = $previousEap
    if ($staleExit -eq 0) {
        throw 'stale runner was accepted'
    }
    if (($staleText -join "`n") -notmatch 'STALE_BINARY') {
        throw "stale runner failure lacked STALE_BINARY: $($staleText -join "`n")"
    }
    Write-Output '[PASS] stale runner rejection'

    # Restore runner timestamp and test gallery-v2 / data-viewer theme & package identity.
    $runnerExeItem.LastWriteTime = (Get-Date).AddMinutes(1)
    & powershell -NoProfile -ExecutionPolicy Bypass -File $runApp -App gallery-v2 -Theme cobalt-glass -NoShow -SicoRoot $sicoRoot | Out-Null
    Assert-Equal -Expected 0 -Actual $LASTEXITCODE -Name 'gallery-v2 fixture launch'
    $gv2Args = @(Get-Content -LiteralPath $argsPath)
    $gv2ThemeIdx = [Array]::IndexOf($gv2Args, '--theme')
    if ($gv2Args -contains '--package') { throw 'unrelated gallery package forwarded' }
    if ($gv2ThemeIdx -lt 0 -or $gv2ThemeIdx + 1 -ge $gv2Args.Count -or $gv2Args[$gv2ThemeIdx + 1] -cne 'cobalt-glass') {
        throw "gallery-v2 --theme cobalt-glass missing: $($gv2Args -join ' ')"
    }
    if (($gv2Args[-3..-1] -join ' ') -cne '-- --initial-theme cobalt-glass') {
        throw "gallery-v2 selection does not match the host theme: $($gv2Args -join ' ')"
    }
    Write-Output '[PASS] gallery-v2 --theme forwarding and guest selection'

    & powershell -NoProfile -ExecutionPolicy Bypass -File $runApp -App data-viewer -Theme cobalt-mica -NoShow -SicoRoot $sicoRoot | Out-Null
    Assert-Equal -Expected 0 -Actual $LASTEXITCODE -Name 'data-viewer fixture launch'
    $dvArgs = @(Get-Content -LiteralPath $argsPath)
    $dvThemeIdx = [Array]::IndexOf($dvArgs, '--theme')
    if ($dvThemeIdx -lt 0 -or $dvThemeIdx + 1 -ge $dvArgs.Count -or $dvArgs[$dvThemeIdx + 1] -cne 'cobalt-mica') {
        throw "data-viewer --theme cobalt-mica missing: $($dvArgs -join ' ')"
    }
    $dvPkgPaths = @()
    for ($i = 0; $i -lt $dvArgs.Count - 1; $i++) {
        if ($dvArgs[$i] -eq '--package') { $dvPkgPaths += $dvArgs[$i + 1] }
    }
    $expectedPkgs = @('csv_io', 'dataframe') | ForEach-Object { Join-Path $prismRoot "apps\data-viewer\pkgs\$_.sapp" }
    if ($dvPkgPaths.Count -ne 2 -or (Compare-Object $expectedPkgs $dvPkgPaths)) {
        throw "data-viewer did not forward two distinct --package paths: $($dvArgs -join ' ')"
    }
    Write-Output '[PASS] data-viewer --theme and multi-.sapp --package forwarding'

    Write-Output 'RUN_APP_TESTS_OK'
}
finally {
    Remove-Item Env:\SICO_TEST_RUNNER_EXIT -ErrorAction SilentlyContinue
    Remove-Item Env:\SICO_TEST_RUNNER_ARGS -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $testRoot) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
}
