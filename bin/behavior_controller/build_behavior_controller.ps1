$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$outDir = Resolve-Path (Join-Path $scriptDir "..\..\arduino_builds") -ErrorAction SilentlyContinue
if ($null -eq $outDir) {
    $outDir = Join-Path $scriptDir "..\..\arduino_builds"
}
$outDir = Join-Path $outDir "behavior_controller"
$build = Join-Path $outDir "behavior_controller.ino"
$license = Join-Path $scriptDir "..\license_summary.txt"

$headers = @(
    "network_settings.h",
    "..\arduino_files\staticsimplelist.h",
    "..\arduino_files\simplearrayqueue.h",
    "..\arduino_files\netcomm_due.h",
    "..\arduino_files\communicator.h",
    "..\arduino_files\mprvalues.h",
    "..\arduino_files\valve.h",
    "..\arduino_files\dueTone.h",
    "..\arduino_files\tone.h",
    "..\arduino_files\inverted_valve.h",
    "..\arduino_files\valvemanager.h",
    "..\arduino_files\sensor.h",
    "..\arduino_files\rfidreader.h",
    "..\arduino_files\piezoport.h",
    "..\arduino_files\lickport.h",
    "..\arduino_files\irport.h",
    "..\arduino_files\cap1188.h",
    "..\arduino_files\cap1188_mapping.h",
    "..\arduino_files\sensormanager.h",
    "..\arduino_files\context.h",
    "..\arduino_files\constantcontext.h",
    "..\arduino_files\operantcontext.h",
    "..\arduino_files\pulsedcontext.h",
    "..\arduino_files\contextmanager.h"
)

$sources = @(
    "..\arduino_files\piezoport.cpp",
    "..\arduino_files\lickport.cpp",
    "..\arduino_files\irport.cpp",
    "..\arduino_files\cap1188.cpp",
    "..\arduino_files\cap1188_mapping.cpp",
    "..\arduino_files\rfidreader.cpp",
    "..\arduino_files\netcomm_due.cpp",
    "..\arduino_files\communicator.cpp",
    "..\arduino_files\dueTone.cpp",
    "..\arduino_files\valve.cpp",
    "..\arduino_files\tone.cpp",
    "..\arduino_files\inverted_valve.cpp",
    "..\arduino_files\valvemanager.cpp",
    "..\arduino_files\context.cpp",
    "..\arduino_files\operantcontext.cpp",
    "..\arduino_files\pulsedcontext.cpp",
    "..\arduino_files\contextmanager.cpp",
    "..\arduino_files\sensor.cpp",
    "..\arduino_files\sensormanager.cpp"
)

function Resolve-SourcePath($path) {
    return (Resolve-Path (Join-Path $scriptDir $path)).Path
}

function Invoke-GitText($arguments, $fallback) {
    try {
        $value = (& git @arguments 2>$null)
        if ($LASTEXITCODE -eq 0 -and $value) {
            return ($value -join "").Trim()
        }
    } catch {}
    return $fallback
}

New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$revision = Invoke-GitText @("rev-parse", "HEAD") "unknown"
$version = Invoke-GitText @("describe", "--tag") "unknown"

$allInputs = $headers + $sources + @("behavior_controller.ino")
$includeLines = New-Object System.Collections.Generic.List[string]
$seenIncludes = @{}
foreach ($inputPath in $allInputs) {
    $fullPath = Resolve-SourcePath $inputPath
    foreach ($line in Get-Content -LiteralPath $fullPath) {
        if ($line -match '^\s*#include\s+<.*>') {
            $trimmed = $line.Trim()
            if (!$seenIncludes.ContainsKey($trimmed)) {
                $seenIncludes[$trimmed] = $true
                $includeLines.Add($trimmed)
            }
        }
    }
}

$output = New-Object System.Collections.Generic.List[string]
if (Test-Path -LiteralPath $license) {
    foreach ($line in Get-Content -LiteralPath $license) {
        $output.Add($line)
    }
}
$output.Add("")
$output.Add("")
$output.Add("#define GIT_REVISION `"$revision`"")
$output.Add("#define VERSION `"$version`"")
$output.Add("")
foreach ($line in $includeLines) {
    $output.Add($line)
}

foreach ($inputPath in $allInputs) {
    $fullPath = Resolve-SourcePath $inputPath
    foreach ($line in Get-Content -LiteralPath $fullPath) {
        if ($line -notmatch '^\s*#include\s+') {
            $output.Add($line)
        }
    }
}

Set-Content -LiteralPath $build -Value $output -Encoding ASCII
Write-Host "Generated $build"
