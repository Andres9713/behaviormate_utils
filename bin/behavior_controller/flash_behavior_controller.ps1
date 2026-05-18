param(
    [Parameter(Mandatory = $true)]
    [string]$Port,

    [switch]$SkipInstall,
    [switch]$SkipCompile,
    [switch]$SkipUpload
)

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$utilsDir = Resolve-Path (Join-Path $scriptDir "..\..")
$builder = Join-Path $scriptDir "build_behavior_controller.ps1"
$librariesDir = Join-Path $utilsDir "arduino_libraries"
$sketchDir = Join-Path $utilsDir "arduino_builds\behavior_controller"
$fqbn = "arduino:sam:arduino_due_x"

function Find-ArduinoCli {
    $cmd = Get-Command arduino-cli -ErrorAction SilentlyContinue
    if ($cmd -ne $null) {
        return $cmd.Source
    }

    $candidateRoots = @(
        (Join-Path $env:LOCALAPPDATA "Programs\Arduino IDE"),
        (Join-Path $env:ProgramFiles "Arduino IDE"),
        (Join-Path ${env:ProgramFiles(x86)} "Arduino IDE")
    )

    foreach ($root in $candidateRoots) {
        if (Test-Path -LiteralPath $root) {
            $match = Get-ChildItem -LiteralPath $root -Recurse -Filter "arduino-cli.exe" -ErrorAction SilentlyContinue |
                Select-Object -First 1
            if ($match -ne $null) {
                return $match.FullName
            }
        }
    }

    throw "arduino-cli was not found. Install it with 'winget install ArduinoSA.CLI' or install Arduino IDE 2.x."
}

$arduinoCli = Find-ArduinoCli
Write-Host "Using arduino-cli: $arduinoCli"
& $arduinoCli version

if (!$SkipInstall) {
    Write-Host "Updating Arduino core index..."
    & $arduinoCli core update-index

    Write-Host "Installing/checking Arduino Due core..."
    & $arduinoCli core install arduino:sam

    Write-Host "Installing/checking Ethernet library..."
    & $arduinoCli lib install Ethernet
}

Write-Host "Generating behavior_controller sketch..."
powershell -ExecutionPolicy Bypass -File $builder

if (!$SkipCompile) {
    Write-Host "Compiling behavior_controller..."
    & $arduinoCli compile `
        --fqbn $fqbn `
        --libraries $librariesDir `
        $sketchDir
}

if (!$SkipUpload) {
    Write-Host "Uploading behavior_controller to $Port..."
    & $arduinoCli upload `
        -p $Port `
        --fqbn $fqbn `
        $sketchDir
}

Write-Host "Done."
