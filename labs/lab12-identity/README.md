# Lab 12 - Least-Privilege Employee Onboarding

Automated local employee onboarding scripts for Windows PowerShell 5.1 (`scripts/onboard.ps1`) and Ubuntu Linux Bash (`scripts/onboard.sh`), following the principle of least privilege, rollback-on-failure safety, and idempotent duplicate detection (`exit 3`).

## Repository Layout

- `scripts/onboard.ps1` - Windows PowerShell 5.1 onboarding script.
- `scripts/onboard.sh` - Ubuntu Linux Bash onboarding script (`set -Eeuo pipefail`, `trap ERR` with rollback).
- `evidence/windows-before.txt` - Real pre-onboarding snapshot of Windows local users, groups, and `C:\Users\*` ACLs.
- `evidence/windows-after.txt` - Post-onboarding snapshot for `akenzhe`, `Get-LocalUser` / `net user` details, and `Compare-Object` diff.
- `evidence/linux-before.txt` - Real pre-onboarding snapshot of `/etc/passwd`, `/etc/group`, `/home/*`, and `/usr/local` permissions.
- `evidence/linux-after.txt` - Post-onboarding snapshot for `akenzhe`, `id`, `sudo chage -l akenzhe`, and unified `diff`.
- `evidence/second-run-refusal.txt` - Proof that re-running onboarding for existing user `akenzhe` refuses cleanly with `exit=3` on both OSes.

## Account, Groups, Home Directory & Password Policy

- **Target account:** `akenzhe` (passed as a parameter; validated against `^[a-z][a-z0-9]{2,15}$`).
- **Groups (Least Privilege):**
  - **Windows:** Standard `Users` group (resolved by language-independent SID `S-1-5-32-545`, localized as `Пользователи`) plus a custom non-administrative `employees` group. Not added to `Administrators`.
  - **Linux:** Custom primary group `employees` (`gid=1002`), no `sudo` or `adm` membership. We intentionally avoided Ubuntu's built-in `staff` system group because `staff` is reserved for local administration (historically granting write access under `/usr/local` on Debian/Ubuntu); verified `ls -ld /usr/local /usr/local/bin` (`drwxr-xr-x root root`) in `linux-before.txt`.
- **Home directory & permissions:**
  - **Windows:** `C:\Users\akenzhe` created with inheritance disabled (`/inheritance:r`) and explicit ACLs granting Full Control to `SYSTEM` and `Administrators` (`*S-1-5-32-544`) and Modify `(OI)(CI)M` only to `akenzhe`.
  - **Linux:** `/home/akenzhe` created via `useradd -m -s /bin/bash -g employees` and restricted with `chmod 750` (`drwxr-x---`) so other users cannot read it.
- **Password policy & rollback:**
  - **Windows:** `net user akenzhe /passwordreq:yes` enforces `PasswordRequired = True`, and ADSI (`PasswordExpired = 1`) forces a password change at first logon (verified by empty `PasswordLastSet` in `Get-LocalUser`). `$ErrorActionPreference = 'Stop'` inside `try/catch` removes the account and profile folder if any post-creation step fails.
  - **Linux:** `passwd` sets the initial password (rolling back with `userdel -r` if `passwd` fails) and `chage -d 0` forces a password change at next logon (verified by `sudo chage -l akenzhe` showing `password must be changed`).

## How to Run

### Windows PowerShell 5.1 (Run as Administrator)
- `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force`
- `Get-Help .\scripts\onboard.ps1 -Examples`
- `.\scripts\onboard.ps1 -UserName akenzhe`

### Ubuntu Linux (Bash)
- `chmod +x scripts/onboard.sh`
- `./scripts/onboard.sh -h`
- `sudo ./scripts/onboard.sh akenzhe`

## What Did Not Work the First Time

- **Using the `staff` group on Ubuntu:** The initial draft used `staff`, which is a built-in system group rather than a dedicated employee group. Switching to a custom `employees` group keeps permissions strictly isolated.
- **Windows silent errors and password flags:** Earlier runs used `-ErrorAction SilentlyContinue` when adding to `Users`, left `PasswordRequired` as `No`, and did not prove forced password expiration via `PasswordLastSet`. Adding `$ErrorActionPreference = 'Stop'`, `net user /passwordreq:yes`, ADSI `PasswordExpired = 1`, and a `try/catch` rollback fixed all four issues.
- **Missing "before" state:** The first attempt lacked real pre-change snapshots. Onboarding a fresh account (`akenzhe`) after capturing `windows-before.txt` and `linux-before.txt` provided clean, verifiable diffs.
