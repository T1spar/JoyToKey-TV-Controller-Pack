param(
    [ValidateSet('auto', 'ps', 'xbox', 'generic')]
    [string]$Controller = 'auto',
    [string]$ConfigDir = '',
    [string]$JoyToKeyExe = ''
)

$ErrorActionPreference = 'Stop'

function Test-IsAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-IsAdmin)) {
    Start-Process powershell.exe -Verb RunAs -ArgumentList @(
        '-NoProfile',
        '-ExecutionPolicy',
        'Bypass',
        '-File',
        "`"$PSCommandPath`"",
        '-Controller',
        $Controller,
        '-ConfigDir',
        "`"$ConfigDir`"",
        '-JoyToKeyExe',
        "`"$JoyToKeyExe`""
    ) | Out-Null
    exit
}

$taskName = 'JoyToKey TV Controller Auto Switch'
$legacyTaskNames = @(
    'JoyToKey Desktop Steam Auto Switch'
)
$sourceRoot = Split-Path -Parent $PSScriptRoot
$logDir = Join-Path $sourceRoot 'logs'
$logPath = Join-Path $logDir 'install.log'

function Get-DefaultJoyToKeyConfigDir {
    return (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'JoyToKey')
}

function Get-DefaultJoyToKeyExe {
    $candidates = @(
        'C:\Program Files (x86)\JoyToKey\JoyToKey.exe',
        'C:\Program Files\JoyToKey\JoyToKey.exe'
    )

    return ($candidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1)
}

function Resolve-InstallPathInputs {
    if ([string]::IsNullOrWhiteSpace($script:ConfigDir)) {
        $defaultConfigDir = Get-DefaultJoyToKeyConfigDir
        Write-Host ''
        Write-Host 'JoyToKey config folder'
        Write-Host 'This is where JoyToKey stores profiles (*.cfg).'
        Write-Host "Press Enter for default: $defaultConfigDir"
        $inputConfigDir = Read-Host 'Config folder'
        if ([string]::IsNullOrWhiteSpace($inputConfigDir)) {
            $script:ConfigDir = $defaultConfigDir
        } else {
            $script:ConfigDir = $inputConfigDir.Trim('"')
        }
    }

    if ([string]::IsNullOrWhiteSpace($script:JoyToKeyExe)) {
        $defaultJoyToKeyExe = Get-DefaultJoyToKeyExe
        Write-Host ''
        Write-Host 'JoyToKey.exe path'
        if ([string]::IsNullOrWhiteSpace($defaultJoyToKeyExe)) {
            Write-Host 'Default JoyToKey.exe was not found. Paste the full path.'
        } else {
            Write-Host "Press Enter for detected path: $defaultJoyToKeyExe"
        }
        $inputJoyToKeyExe = Read-Host 'JoyToKey.exe'
        if ([string]::IsNullOrWhiteSpace($inputJoyToKeyExe)) {
            $script:JoyToKeyExe = $defaultJoyToKeyExe
        } else {
            $script:JoyToKeyExe = $inputJoyToKeyExe.Trim('"')
        }
    }
}

New-Item -ItemType Directory -Path $logDir -Force | Out-Null
Start-Transcript -Path $logPath -Force | Out-Null

try {
    Resolve-InstallPathInputs

    if ([string]::IsNullOrWhiteSpace($ConfigDir)) {
        throw 'Config folder was not provided.'
    }

    if ([string]::IsNullOrWhiteSpace($JoyToKeyExe) -or -not (Test-Path -LiteralPath $JoyToKeyExe)) {
        throw "JoyToKey.exe was not found: $JoyToKeyExe"
    }

    $joyToKeyDir = $ConfigDir

    foreach ($legacyTaskName in $legacyTaskNames) {
        $legacyTask = Get-ScheduledTask -TaskName $legacyTaskName -ErrorAction SilentlyContinue
        if ($null -ne $legacyTask) {
            Unregister-ScheduledTask -TaskName $legacyTaskName -Confirm:$false
        }
    }

    $profileSources = @{
        PS = Join-Path $sourceRoot 'profiles\ps'
        Xbox = Join-Path $sourceRoot 'profiles\xbox'
    }

    foreach ($profileSource in $profileSources.Values) {
        if (-not (Test-Path -LiteralPath $profileSource)) {
            throw "Controller profile folder was not found: $profileSource"
        }
    }

    New-Item -ItemType Directory -Path $joyToKeyDir -Force | Out-Null

    Copy-Item -LiteralPath (Join-Path $profileSources.PS 'DesktopMouse.cfg') -Destination (Join-Path $joyToKeyDir 'DesktopMouse-PS.cfg') -Force
    Copy-Item -LiteralPath (Join-Path $profileSources.PS 'NativeController.cfg') -Destination (Join-Path $joyToKeyDir 'NativeController-PS.cfg') -Force
    Copy-Item -LiteralPath (Join-Path $profileSources.PS 'SteamGameController.cfg') -Destination (Join-Path $joyToKeyDir 'SteamGameController-PS.cfg') -Force
    Copy-Item -LiteralPath (Join-Path $profileSources.Xbox 'DesktopMouse.cfg') -Destination (Join-Path $joyToKeyDir 'DesktopMouse-Xbox.cfg') -Force
    Copy-Item -LiteralPath (Join-Path $profileSources.Xbox 'NativeController.cfg') -Destination (Join-Path $joyToKeyDir 'NativeController-Xbox.cfg') -Force
    Copy-Item -LiteralPath (Join-Path $profileSources.Xbox 'SteamGameController.cfg') -Destination (Join-Path $joyToKeyDir 'SteamGameController-Xbox.cfg') -Force
    Copy-Item -LiteralPath (Join-Path $sourceRoot 'scripts\AutoSwitchJoyToKey.ps1') -Destination $joyToKeyDir -Force
    Copy-Item -LiteralPath (Join-Path $sourceRoot 'scripts\StartJoyToKeyAll.ps1') -Destination $joyToKeyDir -Force
    Copy-Item -LiteralPath (Join-Path $sourceRoot 'scripts\SetControllerMode.ps1') -Destination $joyToKeyDir -Force
    Copy-Item -LiteralPath (Join-Path $sourceRoot 'config\apps.json') -Destination $joyToKeyDir -Force
    Set-Content -LiteralPath (Join-Path $joyToKeyDir 'JoyToKeyPath.txt') -Value $JoyToKeyExe -Encoding ASCII
    $controllerOverridePath = Join-Path $joyToKeyDir 'ControllerOverride.txt'
    if ($Controller -eq 'auto') {
        Remove-Item -LiteralPath $controllerOverridePath -Force -ErrorAction SilentlyContinue
    } else {
        Set-Content -LiteralPath $controllerOverridePath -Value $Controller -Encoding ASCII
    }

    $launcher = Join-Path $joyToKeyDir 'StartJoyToKeyAll.ps1'
    $userId = [Security.Principal.WindowsIdentity]::GetCurrent().Name

    $action = New-ScheduledTaskAction `
        -Execute 'powershell.exe' `
        -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Minimized -File `"$launcher`""

    $trigger = New-ScheduledTaskTrigger -AtLogOn -User $userId

    $principal = New-ScheduledTaskPrincipal `
        -UserId $userId `
        -LogonType Interactive `
        -RunLevel Highest

    $settings = New-ScheduledTaskSettingsSet `
        -AllowStartIfOnBatteries `
        -DontStopIfGoingOnBatteries `
        -MultipleInstances IgnoreNew `
        -ExecutionTimeLimit (New-TimeSpan -Hours 0)

    Register-ScheduledTask `
        -TaskName $taskName `
        -Action $action `
        -Trigger $trigger `
        -Principal $principal `
        -Settings $settings `
        -Force | Out-Null

    Start-ScheduledTask -TaskName $taskName

    Write-Host ''
    Write-Host 'Installed JoyToKey TV Controller Pack.'
    Write-Host "Controller mode: $Controller"
    Write-Host "Config folder: $joyToKeyDir"
    Write-Host "Scheduled task: $taskName"
    Write-Host "Log: $logPath"
    Write-Host ''
    Write-Host 'It will run automatically when this Windows user logs in.'
    Write-Host 'Press Enter to close this window.'
    Read-Host | Out-Null
} catch {
    Write-Host ''
    Write-Host 'Install failed.'
    Write-Host $_.Exception.Message
    Write-Host "Log: $logPath"
    Write-Host ''
    Write-Host 'Press Enter to close this window.'
    Read-Host | Out-Null
    throw
} finally {
    Stop-Transcript | Out-Null
}
