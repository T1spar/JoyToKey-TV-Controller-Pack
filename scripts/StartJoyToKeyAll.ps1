$ErrorActionPreference = 'SilentlyContinue'

$taskName = 'JoyToKey TV Controller Auto Switch'

function Test-IsAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-IsAdmin)) {
    schtasks /run /tn $taskName | Out-Null
    exit 0
}

$joyToKeyPathFile = Join-Path $PSScriptRoot 'JoyToKeyPath.txt'
$joyToKeyExeCandidates = @(
    'C:\Program Files (x86)\JoyToKey\JoyToKey.exe',
    'C:\Program Files\JoyToKey\JoyToKey.exe'
)

if (Test-Path -LiteralPath $joyToKeyPathFile) {
    $configuredJoyToKeyExe = (Get-Content -LiteralPath $joyToKeyPathFile -Raw).Trim()
    if (-not [string]::IsNullOrWhiteSpace($configuredJoyToKeyExe)) {
        $joyToKeyExeCandidates = @($configuredJoyToKeyExe) + $joyToKeyExeCandidates
    }
}

$joyToKeyExe = $joyToKeyExeCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if ([string]::IsNullOrWhiteSpace($joyToKeyExe)) {
    Add-Type -AssemblyName System.Windows.Forms
    [System.Windows.Forms.MessageBox]::Show('JoyToKey.exe was not found. Install JoyToKey first.', 'JoyToKey TV Controller Pack') | Out-Null
    exit 1
}

$joyToKeyProfile = 'DesktopMouse'
$autoSwitchScript = Join-Path $PSScriptRoot 'AutoSwitchJoyToKey.ps1'
$controllerOverridePath = Join-Path $PSScriptRoot 'ControllerOverride.txt'

function Get-ControllerOverride {
    if (-not (Test-Path -LiteralPath $controllerOverridePath)) {
        return ''
    }

    $override = (Get-Content -LiteralPath $controllerOverridePath -Raw).Trim().ToLowerInvariant()
    if ($override -in @('ps', 'xbox', 'generic')) {
        return $override
    }

    return ''
}

function Get-ConnectedController {
    $override = Get-ControllerOverride
    if (-not [string]::IsNullOrWhiteSpace($override)) {
        return $override
    }

    $deviceNames = @(
        Get-CimInstance Win32_PnPEntity |
            Where-Object { $_.Name } |
            ForEach-Object { $_.Name.ToLowerInvariant() }
        Get-CimInstance Win32_GameController |
            Where-Object { $_.Name } |
            ForEach-Object { $_.Name.ToLowerInvariant() }
        Get-CimInstance Win32_GameController |
            Where-Object { $_.Caption } |
            ForEach-Object { $_.Caption.ToLowerInvariant() }
    )

    $hasXbox = ($deviceNames | Where-Object { $_ -match 'xbox|xinput' } | Select-Object -First 1)
    $hasPs = ($deviceNames | Where-Object { $_ -match 'dualsense|dualshock|playstation|wireless controller' } | Select-Object -First 1)
    $hasGenericController = ($deviceNames | Where-Object { $_ -match 'game controller|gamepad|joystick|controller|hid-compliant game controller' } | Select-Object -First 1)

    if ($hasPs -and -not $hasXbox) {
        return 'ps'
    }

    if ($hasXbox) {
        return 'xbox'
    }

    if ($hasPs) {
        return 'ps'
    }

    if ($hasGenericController) {
        return 'generic'
    }

    return 'ps'
}

function Get-DesktopProfile {
    if ((Get-ConnectedController) -in @('ps', 'generic')) {
        return 'DesktopMouse-PS'
    }

    return 'DesktopMouse-Xbox'
}

$joyToKeyProfile = Get-DesktopProfile
$existingJoyToKey = Get-Process -Name 'JoyToKey' -ErrorAction SilentlyContinue
if ($null -eq $existingJoyToKey) {
    Start-Process -FilePath $joyToKeyExe -ArgumentList "`"$joyToKeyProfile`"" -WindowStyle Hidden | Out-Null
    Start-Sleep -Seconds 1
} else {
    $existingJoyToKey | Stop-Process -Force
    Start-Sleep -Milliseconds 500
    Start-Process -FilePath $joyToKeyExe -ArgumentList "`"$joyToKeyProfile`"" -WindowStyle Hidden | Out-Null
}

$scriptPath = (Resolve-Path -LiteralPath $autoSwitchScript).Path
$scriptPathPattern = "*$scriptPath*"
$alreadyRunning = Get-CimInstance Win32_Process |
    Where-Object {
        $_.Name -ieq 'powershell.exe' -and
        $_.CommandLine -like $scriptPathPattern
    }

if ($null -ne $alreadyRunning) {
    $alreadyRunning | ForEach-Object {
        Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
    }
    Start-Sleep -Milliseconds 300
}

Start-Process powershell.exe -ArgumentList @(
    '-NoProfile',
    '-ExecutionPolicy',
    'Bypass',
    '-WindowStyle',
    'Minimized',
    '-File',
    "`"$scriptPath`""
) -WindowStyle Minimized | Out-Null
