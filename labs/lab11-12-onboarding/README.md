# Labs 11 & 12 - Admin Tool & Employee Onboarding

Cross-platform administrative tool and onboarding script for Windows (PowerShell 5.1) and Ubuntu Linux (Bash), with input validation, least-privilege group assignment, forced password change at first logon, static analysis (`shellcheck`), and scheduled disk checks.

## Repository Layout

- `scripts/tool.ps1` - PowerShell administrative tool (`Disk`, `Users`, `Check`, `NewUser`, interactive menu, comment-based help).
- `scripts/tool.sh` - Bash administrative tool (`disk`, `users`, `check`, `newuser`, `-h`/`--help`, interactive menu, `set -euo pipefail`).
- `evidence/session-windows.txt` - Recorded Windows PowerShell session covering normal runs, invalid inputs (`exit=2`), onboarding `dabenova`, and duplicate check (`exit=3`).
- `evidence/session-linux.txt` - Recorded Ubuntu SSH session covering normal runs, invalid inputs (`exit=2`), onboarding `dabenova`, `/home/dabenova` permissions (`750`), and duplicate check (`exit=3`).
- `evidence/shellcheck.txt` - `shellcheck` output and exit code (`exit 0`) for `scripts/tool.sh`.
- `evidence/scheduled.txt` - Combined proof of Windows Task Scheduler (`LastTaskResult : 0`, `disk.log`) and Linux `cron` (`df -h` log).

## Usage

### Windows (PowerShell)
- `Get-Help .\scripts\tool.ps1 -Examples`
- `.\scripts\tool.ps1 -Action Disk`
- `.\scripts\tool.ps1 -Action Users`
- `.\scripts\tool.ps1 -Action Check -UserName ernat`
- `.\scripts\tool.ps1 -Action NewUser -UserName dabenova`

### Linux (Bash)
- `./scripts/tool.sh -h`
- `./scripts/tool.sh disk`
- `./scripts/tool.sh users`
- `./scripts/tool.sh check dabenova`
- `sudo ./scripts/tool.sh newuser dabenova`

## Verification & End State

- Windows (`dabenova`): local account created, member of `staff` and localized `Users` group (`Пользователи`, SID `S-1-5-32-545`), not in `Administrators`, forced password change enabled, duplicate `NewUser` exits with `3`.
- Linux (`dabenova`): `uid=1001(dabenova)`, groups include `staff`, home directory `/home/dabenova` is `drwxr-x---` (`750`), `chage -d 0` set, duplicate `newuser` exits with `3`.
- Linting: `shellcheck scripts/tool.sh` passed with exit code `0`.
- Scheduling: Windows Task Scheduler (`Lab11-Disk`) completed with `LastTaskResult : 0`; Linux `cron` recorded repeated `df -h` runs.

## What Did Not Work the First Time

- Empty `tool.ps1` / `Get-Help`: initial file was `0` bytes and `Restricted` execution policy blocked script help until `-Scope Process -ExecutionPolicy Bypass` was applied.
- Localized Windows group name: hardcoding `'Users'` did not add `dabenova` to the localized Russian `Пользователи` group; switching to SID `S-1-5-32-545` resolved this.
- Task Scheduler log timing: reading `disk.log` immediately after registration failed before the first scheduled run; waiting with `Start-Sleep` captured multiple runs.
- SSH terminal paste and `scp` path: bracketed paste artifacts affected an early `script` command in SSH, and `scp` initially looked for a non-existent path before `tool.sh` and the Linux evidence files were generated.
