<#
.SYNOPSIS
    System inspection tool for Lab 11 (PowerShell 5.1).

.DESCRIPTION
    Provides four read-only administrative checks:
    1) Disk  - Free and used space on FileSystem drives.
    2) Files - Top 10 largest files under a given directory path.
    3) Logs  - Last 20 entries from the Windows System event log.
    4) Users - Currently logged-on interactive sessions.

.PARAMETER Action
    Action name or menu number: 1/Disk, 2/Files, 3/Logs, 4/Users.
    If omitted, an interactive menu is displayed.

.PARAMETER Path
    Target directory path (required for Files / 2).

.EXAMPLE
    .\tool.ps1 -Action Disk
    Shows disk space usage on local filesystem drives.

.EXAMPLE
    .\tool.ps1 -Action Files -Path C:\Windows\Temp
    Lists the 10 largest files under C:\Windows\Temp.

.EXAMPLE
    .\tool.ps1 -Action 3
    Shows the 20 most recent System event log entries.
#>
param(
    [string]$Action,
    [string]$Path
)

function Invoke-Disk {
    Get-PSDrive -PSProvider FileSystem |
        Select-Object Name,
            @{Name='Used (GB)'; Expression={[math]::Round($_.Used / 1GB, 2)}},
            @{Name='Free (GB)'; Expression={[math]::Round($_.Free / 1GB, 2)}},
            Root
}

function Invoke-Files {
    param([string]$TargetPath)
    if ([string]::IsNullOrWhiteSpace($TargetPath)) {
        Write-Host "tool.ps1: give a directory path, for example: .\tool.ps1 -Action Files -Path C:\Windows\Temp"
        exit 2
    }
    if (-not (Test-Path -LiteralPath $TargetPath -PathType Container)) {
        Write-Host "tool.ps1: directory '$TargetPath' does not exist or is not a folder"
        exit 2
    }

    $files = Get-ChildItem -LiteralPath $TargetPath -Recurse -File -ErrorAction SilentlyContinue |
        Sort-Object Length -Descending |
        Select-Object -First 10 Name, Length, DirectoryName

    if (-not $files) {
        Write-Host "tool.ps1: no accessible files found under '$TargetPath'"
    } else {
        $files
    }
}

function Invoke-Logs {
    Get-WinEvent -LogName System -MaxEvents 20 -ErrorAction Stop |
        Select-Object TimeCreated, Id, LevelDisplayName, ProviderName, Message |
        Format-Table -AutoSize -Wrap
}

function Invoke-Users {
    $quserCmd = Get-Command quser.exe -ErrorAction SilentlyContinue
    if ($quserCmd) {
        $out = & quser.exe 2>&1
        if ($LASTEXITCODE -eq 0 -and $out) {
            $out
            return
        }
    }
    $sessions = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue |
        Select-Object -ExpandProperty UserName
    if ($sessions) {
        Write-Host "Logged-on user: $sessions"
    } else {
        Write-Host "tool.ps1: no interactive users currently logged on"
    }
}

if ([string]::IsNullOrWhiteSpace($Action)) {
    Write-Host "=== Lab 11 Admin Tool ==="
    Write-Host "1) Disk  - Disk space usage"
    Write-Host "2) Files - Top 10 largest files by path"
    Write-Host "3) Logs  - Last 20 System log entries"
    Write-Host "4) Users - Who is logged on"
    $Action = Read-Host "Choose entry (1-4 or Disk/Files/Logs/Users)"
    if ($Action.Trim().ToLower() -in @('2', 'files')) {
        $Path = Read-Host "Directory path"
    }
}

switch ($Action.Trim().ToLower()) {
    { $_ -in @('1', 'disk') }  { Invoke-Disk }
    { $_ -in @('2', 'files') } { Invoke-Files -TargetPath $Path }
    { $_ -in @('3', 'logs') }  { Invoke-Logs }
    { $_ -in @('4', 'users') } { Invoke-Users }
    default {
        Write-Host "tool.ps1: '$Action' is not a valid entry. Use 1-4 or Disk, Files, Logs, Users."
        exit 2
    }
}
