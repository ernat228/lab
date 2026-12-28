<#
.SYNOPSIS
    Small administrative tool for system status and employee onboarding.

.DESCRIPTION
    Shows disk usage, logged-on users, account details, or onboards a new local user
    with least-privilege group membership and forced password change at first logon.

.PARAMETER Action
    Action to perform: Disk, Users, Check, or NewUser. If omitted, an interactive menu is shown.

.PARAMETER UserName
    Target account name (3-16 lowercase letters or digits, starting with a letter). Required for Check and NewUser.

.EXAMPLE
    .\tool.ps1 -Action Disk
    Displays free and used space on all FileSystem drives.

.EXAMPLE
    .\tool.ps1 -Action Check -UserName dabenova
    Displays account information and group memberships for user dabenova.

.EXAMPLE
    .\tool.ps1 -Action NewUser -UserName dabenova
    Creates local user dabenova in Users and staff groups (requires Administrator).
#>
param(
    [string]$Action,
    [string]$UserName
)

function Test-ValidUserName {
    param([string]$Name, [string]$Act)
    if ([string]::IsNullOrWhiteSpace($Name)) {
        Write-Host "tool.ps1: give a user name, for example: .\tool.ps1 -Action $Act -UserName dabenova"
        exit 2
    }
    if ($Name -cnotmatch '^[a-z][a-z0-9]{2,15}$') {
        Write-Host "tool.ps1: user name must be 3-16 lowercase letters or digits, got '$Name'"
        exit 2
    }
}

function Test-IsAdmin {
    $identity  = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Invoke-Disk {
    Get-PSDrive -PSProvider FileSystem
}

function Invoke-Users {
    $out = quser 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Host "tool.ps1: no interactive users logged on (or quser unavailable)"
    } else {
        $out
    }
}

function Invoke-Check {
    param([string]$Name)
    Test-ValidUserName -Name $Name -Act 'Check'
    net user $Name
}

function Invoke-NewUser {
    param([string]$Name)
    Test-ValidUserName -Name $Name -Act 'NewUser'

    if (-not (Test-IsAdmin)) {
        Write-Host "tool.ps1: NewUser requires Administrator privileges. Run PowerShell as Administrator."
        exit 1
    }

    if (Get-LocalUser -Name $Name -ErrorAction SilentlyContinue) {
        Write-Host "tool.ps1: account '$Name' already exists - nothing changed"
        exit 3
    }

    if (-not (Get-LocalGroup -Name 'staff' -ErrorAction SilentlyContinue)) {
        New-LocalGroup -Name 'staff' -Description 'General staff group' | Out-Null
    }

    $pw = Read-Host -AsSecureString "Password for $Name"
    New-LocalUser -Name $Name -Password $pw | Out-Null
    Add-LocalGroupMember -SID 'S-1-5-32-545' -Member $Name -ErrorAction SilentlyContinue
    Add-LocalGroupMember -Group 'staff' -Member $Name
    net user $Name /logonpasswordchg:yes | Out-Null

    Write-Host "tool.ps1: account '$Name' created successfully"
}

if ([string]::IsNullOrWhiteSpace($Action)) {
    Write-Host "=== Admin Tool ==="
    Write-Host "1) Disk    - Disk usage"
    Write-Host "2) Users   - Who is logged on"
    Write-Host "3) Check   - Show one account and its groups"
    Write-Host "4) NewUser - Onboard a new employee"
    $Action = Read-Host "Choose entry (Disk/Users/Check/NewUser)"
    if ($Action -in @('Check', 'NewUser')) {
        $UserName = Read-Host "User name"
    }
}

switch ($Action) {
    'Disk'    { Invoke-Disk }
    'Users'   { Invoke-Users }
    'Check'   { Invoke-Check -Name $UserName }
    'NewUser' { Invoke-NewUser -Name $UserName }
    default {
        Write-Host "tool.ps1: '$Action' is not an entry. Use Disk, Users, Check or NewUser."
        exit 2
    }
}

