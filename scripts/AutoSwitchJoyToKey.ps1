$ErrorActionPreference = 'SilentlyContinue'

$joyToKeyPathFile = Join-Path $PSScriptRoot 'JoyToKeyPath.txt'
$joyToKeyExeCandidates = @(
    'C:\Program Files (x86)\JoyToKey\JoyToKey.exe',
    'C:\Program Files\JoyToKey\JoyToKey.exe'
)

$configuredJoyToKeyExe = ''
if (Test-Path -LiteralPath $joyToKeyPathFile) {
    $configuredJoyToKeyExe = (Get-Content -LiteralPath $joyToKeyPathFile -Raw).Trim()
}
if (-not [string]::IsNullOrWhiteSpace($configuredJoyToKeyExe)) {
    $joyToKeyExeCandidates = @($configuredJoyToKeyExe) + $joyToKeyExeCandidates
}

$joyToKeyExe = $joyToKeyExeCandidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if ([string]::IsNullOrWhiteSpace($joyToKeyExe)) {
    exit 1
}

$rulesPath = Join-Path $PSScriptRoot 'apps.json'
$controllerOverridePath = Join-Path $PSScriptRoot 'ControllerOverride.txt'
$defaultController = 'ps'

Add-Type @'
using System;
using System.Runtime.InteropServices;

public static class ForegroundWindow {
    [DllImport("user32.dll")]
    public static extern IntPtr GetForegroundWindow();

    [DllImport("user32.dll")]
    public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint processId);

    [DllImport("user32.dll")]
    public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern int GetClassName(IntPtr hWnd, System.Text.StringBuilder lpClassName, int nMaxCount);

    [DllImport("user32.dll")]
    public static extern IntPtr MonitorFromWindow(IntPtr hwnd, uint dwFlags);

    [DllImport("user32.dll")]
    public static extern bool GetMonitorInfo(IntPtr hMonitor, ref MONITORINFO lpmi);
}

[StructLayout(LayoutKind.Sequential)]
public struct RECT {
    public int Left;
    public int Top;
    public int Right;
    public int Bottom;
}

[StructLayout(LayoutKind.Sequential)]
public struct MONITORINFO {
    public int cbSize;
    public RECT rcMonitor;
    public RECT rcWork;
    public uint dwFlags;
}
'@

function Switch-JoyToKeyProfile {
    param([string]$Profile)

    Start-Process -FilePath $joyToKeyExe -ArgumentList "`"$Profile`"" -WindowStyle Hidden | Out-Null
}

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

    return $defaultController
}

function Get-ControllerSuffix {
    param([string]$Controller)

    if ($Controller -in @('ps', 'generic')) {
        return 'PS'
    }

    return 'Xbox'
}

function Resolve-JoyToKeyProfile {
    param(
        [string]$Profile,
        [string]$Controller
    )

    if ([string]::IsNullOrWhiteSpace($Profile)) {
        $Profile = 'DesktopMouse'
    }

    if ($Profile -match '-(PS|Xbox)$') {
        return $Profile
    }

    return "$Profile-$(Get-ControllerSuffix $Controller)"
}

function Get-ForegroundWindowInfo {
    $hwnd = [ForegroundWindow]::GetForegroundWindow()
    if ($hwnd -eq [IntPtr]::Zero) {
        return $null
    }

    [uint32]$processId = 0
    [ForegroundWindow]::GetWindowThreadProcessId($hwnd, [ref]$processId) | Out-Null
    if ($processId -eq 0) {
        return $null
    }

    try {
        $process = Get-Process -Id $processId
        $className = New-Object System.Text.StringBuilder 256
        [ForegroundWindow]::GetClassName($hwnd, $className, $className.Capacity) | Out-Null
        return [pscustomobject]@{
            Hwnd = $hwnd
            Path = $process.Path
            ProcessName = ([System.IO.Path]::GetFileName($process.Path)).ToLowerInvariant()
            ClassName = $className.ToString()
        }
    } catch {
        return $null
    }
}

function Test-IsFullscreenWindow {
    param([IntPtr]$Hwnd)

    $monitorDefaultToNearest = 2
    $monitor = [ForegroundWindow]::MonitorFromWindow($Hwnd, $monitorDefaultToNearest)
    if ($monitor -eq [IntPtr]::Zero) {
        return $false
    }

    $monitorInfo = New-Object MONITORINFO
    $monitorInfo.cbSize = [Runtime.InteropServices.Marshal]::SizeOf([type][MONITORINFO])
    if (-not [ForegroundWindow]::GetMonitorInfo($monitor, [ref]$monitorInfo)) {
        return $false
    }

    $windowRect = New-Object RECT
    if (-not [ForegroundWindow]::GetWindowRect($Hwnd, [ref]$windowRect)) {
        return $false
    }

    $tolerance = 8
    return (
        [Math]::Abs($windowRect.Left - $monitorInfo.rcMonitor.Left) -le $tolerance -and
        [Math]::Abs($windowRect.Top - $monitorInfo.rcMonitor.Top) -le $tolerance -and
        [Math]::Abs($windowRect.Right - $monitorInfo.rcMonitor.Right) -le $tolerance -and
        [Math]::Abs($windowRect.Bottom - $monitorInfo.rcMonitor.Bottom) -le $tolerance
    )
}

function Get-AppRules {
    if (-not (Test-Path -LiteralPath $rulesPath)) {
        return @()
    }

    try {
        $rules = Get-Content -LiteralPath $rulesPath -Raw | ConvertFrom-Json
        if ($null -eq $rules) {
            return @()
        }
        return @($rules)
    } catch {
        return @()
    }
}

function Test-RuleMatches {
    param(
        $Rule,
        $Window
    )

    if ($null -eq $Rule -or $null -eq $Window) {
        return $false
    }

    $processNames = @($Rule.processNames) | ForEach-Object { "$_".ToLowerInvariant() }
    if ($processNames.Count -gt 0 -and $processNames -notcontains $Window.ProcessName) {
        return $false
    }

    $pathPrefixes = @($Rule.pathPrefixes) | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
    if ($pathPrefixes.Count -gt 0) {
        $normalizedPath = $Window.Path.Replace('/', '\')
        $matchedPrefix = $false
        foreach ($prefix in $pathPrefixes) {
            $normalizedPrefix = "$prefix".Replace('/', '\').TrimEnd('\')
            if ($normalizedPath.StartsWith($normalizedPrefix, [StringComparison]::OrdinalIgnoreCase)) {
                $matchedPrefix = $true
                break
            }
        }
        if (-not $matchedPrefix) {
            return $false
        }
    }

    if ($Rule.fullscreenOnly -eq $true -and -not (Test-IsFullscreenWindow $Window.Hwnd)) {
        return $false
    }

    return $true
}

function Test-IsSteamGameWindow {
    param($Window)

    if ($null -eq $Window -or [string]::IsNullOrWhiteSpace($Window.Path)) {
        return $false
    }

    if ($Window.ProcessName -in @('steam.exe', 'steamwebhelper.exe')) {
        return $false
    }

    $normalizedPath = $Window.Path.Replace('/', '\')
    if ($normalizedPath -notmatch '\\steamapps\\common\\') {
        return $false
    }

    return (Test-IsFullscreenWindow $Window.Hwnd)
}

function Test-IsDesktopShellWindow {
    param($Window)

    if ($null -eq $Window) {
        return $false
    }

    if ($Window.ProcessName -ne 'explorer.exe') {
        return $false
    }

    return ($Window.ClassName -in @('Progman', 'WorkerW', 'Shell_TrayWnd', 'Shell_SecondaryTrayWnd'))
}

$currentProfile = ''
$currentController = Get-ConnectedController
$desktopProfile = Resolve-JoyToKeyProfile 'DesktopMouse' $currentController
Switch-JoyToKeyProfile $desktopProfile
$currentProfile = $desktopProfile
$desktopHoldUntil = [DateTime]::MinValue
$desktopHoldSeconds = 10

while ($true) {
    $currentController = Get-ConnectedController
    $desktopProfile = Resolve-JoyToKeyProfile 'DesktopMouse' $currentController
    $foregroundWindow = Get-ForegroundWindowInfo
    $nextProfile = $desktopProfile
    $matchedRule = $false
    $isSteamGameWindow = Test-IsSteamGameWindow $foregroundWindow
    $isDesktopShellWindow = Test-IsDesktopShellWindow $foregroundWindow

    foreach ($rule in (Get-AppRules)) {
        if (Test-RuleMatches $rule $foregroundWindow) {
            if (-not [string]::IsNullOrWhiteSpace($rule.profile)) {
                $nextProfile = Resolve-JoyToKeyProfile $rule.profile $currentController
            }
            $matchedRule = $true
            break
        }
    }

    if (-not $matchedRule -and $isSteamGameWindow) {
        $nextProfile = Resolve-JoyToKeyProfile 'SteamGameController' $currentController
    }

    if ($nextProfile -eq $desktopProfile -and
        $currentProfile -match '^NativeController-(PS|Xbox)$' -and
        $isDesktopShellWindow) {
        $desktopHoldUntil = (Get-Date).AddSeconds($desktopHoldSeconds)
    }

    if ((Get-Date) -lt $desktopHoldUntil -and
        $nextProfile -match '^NativeController-(PS|Xbox)$' -and
        $isDesktopShellWindow -and
        -not $isSteamGameWindow) {
        $nextProfile = $desktopProfile
    }

    if ($nextProfile -ne $currentProfile) {
        Switch-JoyToKeyProfile $nextProfile
        $currentProfile = $nextProfile
    }

    Start-Sleep -Milliseconds 500
}
