param(
    [ValidateSet('auto', 'ps', 'xbox', 'generic')]
    [string]$Controller = 'auto',
    [string]$ConfigDir = ''
)

$ErrorActionPreference = 'Stop'
$taskName = 'JoyToKey TV Controller Auto Switch'

function Get-DefaultJoyToKeyConfigDir {
    return (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'JoyToKey')
}

function Resolve-ConfigDir {
    if (-not [string]::IsNullOrWhiteSpace($script:ConfigDir)) {
        return $script:ConfigDir.Trim('"')
    }

    if (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'JoyToKeyPath.txt')) {
        return $PSScriptRoot
    }

    $defaultConfigDir = Get-DefaultJoyToKeyConfigDir
    Write-Host ''
    Write-Host 'JoyToKey config folder'
    Write-Host "Press Enter for default: $defaultConfigDir"
    $inputConfigDir = Read-Host 'Config folder'
    if ([string]::IsNullOrWhiteSpace($inputConfigDir)) {
        return $defaultConfigDir
    }

    return $inputConfigDir.Trim('"')
}

$joyToKeyDir = Resolve-ConfigDir
if (-not (Test-Path -LiteralPath $joyToKeyDir)) {
    throw "JoyToKey config folder was not found: $joyToKeyDir"
}

$overridePath = Join-Path $joyToKeyDir 'ControllerOverride.txt'
if ($Controller -eq 'auto') {
    Remove-Item -LiteralPath $overridePath -Force -ErrorAction SilentlyContinue
} else {
    Set-Content -LiteralPath $overridePath -Value $Controller -Encoding ASCII
}

$task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
if ($null -ne $task) {
    Start-ScheduledTask -TaskName $taskName
} else {
    $launcher = Join-Path $joyToKeyDir 'StartJoyToKeyAll.ps1'
    if (Test-Path -LiteralPath $launcher) {
        Start-Process powershell.exe -ArgumentList @(
            '-NoProfile',
            '-ExecutionPolicy',
            'Bypass',
            '-WindowStyle',
            'Minimized',
            '-File',
            "`"$launcher`""
        ) -WindowStyle Minimized | Out-Null
    }
}

Write-Host ''
Write-Host "Controller mode set to: $Controller"
Write-Host "Config folder: $joyToKeyDir"
