<#
.SYNOPSIS
    Employee onboarding script for Lab 12 (PowerShell 5.1).

.DESCRIPTION
    Creates a least-privilege local Windows user account, assigns it to the standard
    Users group (SID S-1-5-32-545) and custom 'employees' group, enforces password
    requirement (/passwordreq:yes), forces password change at next logon via ADSI,
    and rolls back the account if post-creation configuration fails.

.PARAMETER UserName
    New local account name (3-16 lowercase ASCII letters or digits, starting with a letter).

.EXAMPLE
    .\onboard.ps1 -UserName akenzhe
    Prompts for an initial password and creates user 'akenzhe' in Users and employees.
#>
param(
    [string]$UserName
)

function Test-ValidUserName {
    param([string]$Name)
    if ([string]::IsNullOrWhiteSpace($Name)) {
        Write-Host "onboard.ps1: give a user name, for example: .\onboard.ps1 -UserName akenzhe"
        exit 2
    }
    if ($Name -cnotmatch '^[a-z][a-z0-9]{2,15}$') {
        Write-Host "onboard.ps1: user name must be 3-16 lowercase letters or digits starting with a letter, got '$Name'"
        exit 2
    }
}

function Test-IsAdmin {
    $identity  = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function New-OnboardedUser {
    param([string]$Name)
    $ErrorActionPreference = 'Stop'

    Test-ValidUserName -Name $Name

    if (-not (Test-IsAdmin)) {
        Write-Host "onboard.ps1: onboarding requires Administrator privileges. Run PowerShell as Administrator."
        exit 1
    }

    $existing = Get-LocalUser -Name $Name -ErrorAction SilentlyContinue
    if ($null -ne $existing) {
        Write-Host "onboard.ps1: account '$Name' already exists - nothing changed"
        exit 3
    }

    $empGroup = Get-LocalGroup -Name 'employees' -ErrorAction SilentlyContinue
    if ($null -eq $empGroup) {
        New-LocalGroup -Name 'employees' -Description 'Standard non-administrative employees' | Out-Null
    }

    $pw = Read-Host -AsSecureString "Initial password for $Name"
    if ($pw.Length -eq 0) {
        Write-Host "onboard.ps1: password cannot be empty"
        exit 2
    }

    $created = $false
    try {
        New-LocalUser -Name $Name -Password $pw -Description 'Onboarded employee account' | Out-Null
        $created = $true

        $usersGroup = Get-LocalGroup -SID 'S-1-5-32-545'
        $inUsers = Get-LocalGroupMember -Group $usersGroup | Where-Object { $_.Name -like "*\$Name" }
        if (-not $inUsers) {
            Add-LocalGroupMember -Group $usersGroup -Member $Name
        }

        Add-LocalGroupMember -Group 'employees' -Member $Name

        & net.exe user $Name /passwordreq:yes | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "net user /passwordreq:yes failed with exit code $LASTEXITCODE"
        }

        $adsiUser = [ADSI]"WinNT://$env:COMPUTERNAME/$Name,user"
        $adsiUser.PasswordExpired = 1
        $adsiUser.SetInfo()

        $profileDir = Join-Path "$env:SystemDrive\Users" $Name
        if (-not (Test-Path -LiteralPath $profileDir)) {
            New-Item -ItemType Directory -Path $profileDir -Force | Out-Null
            & icacls.exe $profileDir /inheritance:r /grant:r `
                "SYSTEM:(OI)(CI)F" `
                "*S-1-5-32-544:(OI)(CI)F" `
                "${Name}:(OI)(CI)M" | Out-Null
            if ($LASTEXITCODE -ne 0) {
                throw "icacls on $profileDir failed with exit code $LASTEXITCODE"
            }
        }

        Write-Host "onboard.ps1: account '$Name' created successfully"
    }
    catch {
        Write-Host "onboard.ps1: failed while configuring '$Name': $($_.Exception.Message)"
        if ($created) {
            Remove-LocalUser -Name $Name -ErrorAction SilentlyContinue
            $rollbackDir = Join-Path "$env:SystemDrive\Users" $Name
            if (Test-Path -LiteralPath $rollbackDir) {
                Remove-Item -LiteralPath $rollbackDir -Recurse -Force -ErrorAction SilentlyContinue
            }
            Write-Host "onboard.ps1: rolled back incomplete account '$Name'"
        }
        exit 1
    }
}

New-OnboardedUser -Name $UserName
