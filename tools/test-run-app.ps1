[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$prismRoot = Resolve-Path (Join-Path $PSScriptRoot '..')
$runApp = Join-Path $prismRoot 'tools\run-app.ps1'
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
    $appDir = Join-Path $prismRoot 'apps\converter'
    $releaseDir = Join-Path $sicoRoot 'target\release'
    $runnerDir = Join-Path $sicoRoot 'runner\sico-runner\target\debug'
    New-Item -ItemType Directory -Force -Path $releaseDir, $runnerDir, $appDir | Out-Null
    $sourcePath = Join-Path $appDir 'converter.sico'
    if (-not (Test-Path -LiteralPath $sourcePath)) {
        Set-Content -LiteralPath $sourcePath -Value '// test fixture' -NoNewline
    }
    $packagePath = Join-Path $appDir 'pkgs\image_codec.sapp'
    if (-not (Test-Path -LiteralPath $packagePath)) {
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $packagePath) | Out-Null
        Set-Content -LiteralPath $packagePath -Value 'fixture' -NoNewline
    }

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
    $innerComponent = $runnerArgs[$packageIndex + 1]
    if ($innerComponent -notmatch 'sico_prism_converter_\d+_inner\.wasm$') {
        throw "converter did not pass the extracted inner component: $innerComponent"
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
    Write-Output 'RUN_APP_TESTS_OK'
}
finally {
    Remove-Item Env:\SICO_TEST_RUNNER_EXIT -ErrorAction SilentlyContinue
    Remove-Item Env:\SICO_TEST_RUNNER_ARGS -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $testRoot) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
}
