# Lab 11 - Two Shells Administrative Inspection Tool

Read-only administrative inspection tool implemented in both Windows PowerShell 5.1 (`scripts/tool.ps1`) and Ubuntu Bash (`scripts/tool.sh`). Both scripts accept menu numbers (`1`-`4`) and action names (`Disk`/`disk`, `Files`/`files`, `Logs`/`logs`, `Users`/`users`) interactively or via command-line arguments.

## Repository Layout

- `scripts/tool.ps1` - PowerShell 5.1 implementation with comment-based help.
- `scripts/tool.sh` - Bash implementation (`set -Eeuo pipefail`, `trap` with `$LINENO` and `$BASH_COMMAND`).
- `evidence/session-powershell.txt` - PowerShell transcript showing interactive and non-interactive runs.
- `evidence/session-bash.txt` - Clean Bash output captured via `tee` without terminal escape codes.
- `evidence/bad-input-handling.txt` - Missing/invalid paths and unknown menu entries returning exit code `2` on both shells.
- `evidence/shellcheck-clean.txt` - `shellcheck --version`, command invocation, and `exit=0`.
- `evidence/scheduled-run-proof.txt` - Timestamped scheduled runs via Windows Task Scheduler (`Lab11-Disk`) and Linux `cron`, after which both test jobs were removed.

## How to Run

### Windows PowerShell 5.1
Open PowerShell (run as Administrator if inspecting protected system folders or registering scheduled tasks) and bypass the process execution policy if needed:
- `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force`
- `Get-Help .\scripts\tool.ps1 -Examples`
- `.\scripts\tool.ps1` (interactive menu, accepts `1`-`4` or names)
- `.\scripts\tool.ps1 -Action 1`
- `.\scripts\tool.ps1 -Action Files -Path C:\Users\ernat\lab`
- `.\scripts\tool.ps1 -Action Logs`
- `.\scripts\tool.ps1 -Action Users`

### Ubuntu Linux (Bash)
Make sure the script is executable (`chmod +x scripts/tool.sh`):
- `./scripts/tool.sh -h`
- `./scripts/tool.sh` (interactive menu, accepts `1`-`4` or names)
- `./scripts/tool.sh 1`
- `./scripts/tool.sh files /var/log`
- `./scripts/tool.sh 3`
- `./scripts/tool.sh users`

## PowerShell vs. Bash Menu Comparison

| Menu Entry | PowerShell 5.1 (`tool.ps1`) | Bash (`tool.sh`) | Data Model & Error Handling Differences |
|---|---|---|---|
| `1` / `Disk` | `Get-PSDrive -PSProvider FileSystem` with calculated GB properties | `df -h` | PowerShell returns structured objects requiring `[math]::Round($_.Used / 1GB, 2)`; `df -h` formats human-readable sizes out of the box as plain text. |
| `2` / `Files` | `Get-ChildItem -LiteralPath ... -Recurse -File \| Sort-Object Length -Descending \| Select-Object -First 10` | `find "$target" -type f -printf '%s\t%p\n' 2>/dev/null \| sort -rn \| awk 'NR<=10'` | Both validate missing/non-directory paths (`exit 2`). PowerShell sorts typed `FileInfo.Length` properties directly; Bash prints byte counts as text, suppresses permission errors on `find`, and uses `awk 'NR<=10'` instead of `head` to avoid `SIGPIPE` (`141`) under `set -o pipefail`. |
| `3` / `Logs` | `Get-WinEvent -LogName System -MaxEvents 20` | `journalctl -n 20 --no-pager` | `Get-WinEvent` queries structured Windows Event Log records (`TimeCreated`, `Id`, `LevelDisplayName`, `Message`); `journalctl` streams `systemd` journal lines directly without a pager. |
| `4` / `Users` | `quser.exe` with fallback to `Get-CimInstance Win32_ComputerSystem` and explicit empty message | `who` with fallback to `loginctl list-sessions` and explicit empty message | Neither script fails silently: if `who` or `quser` produces no output (common in non-TTY/SSH sessions), fallback checks run and print a clear message when nobody is logged on. |

## Shell Reflection

For me, finding the top 10 largest files was much easier in PowerShell because `Get-ChildItem` works with objects, so I could just sort by `Length` and take the first 10 without worrying about spaces in filenames. In Bash, doing the same thing with `find`, `sort`, and `awk` took more trial and error, especially because using `head` with `set -Eeuo pipefail` can cause pipe errors and I had to hide permission-denied messages from `find`. On the other hand, checking disk space and logs felt simpler and shorter in Bash: `df -h` and `journalctl -n 20 --no-pager` gave readable output right away, while in PowerShell I had to manually convert bytes to GB using `[math]::Round` and format the event log table. Checking logged-on users was a bit annoying in both, especially on Linux where `who` came back empty, so I had to add a fallback to `loginctl` and a message so the script wouldn't just stay silent.

## What Did Not Work the First Time

- **Wrong menu scope in the initial draft:** In the earlier combined submission, entries 2 and 3 were `Check` and `NewUser` instead of top-10 largest files and last-20 log entries; these were separated into `lab12-identity` and replaced with `Files` and `Logs`.
- **`trap ERR` inside Bash functions and `SIGPIPE` with `pipefail`:** Using `set -euo pipefail` without `-E` (`errtrace`) prevented `trap` from firing inside functions, and piping `sort` into `head -n 10` under `pipefail` risked non-zero exit codes when `head` closed the pipe early. Switching to `set -Eeuo pipefail` and `awk 'NR<=10'` fixed both issues.
- **Silent `users` output on Linux:** `who` returned empty output when no TTY login was registered, leaving the user with blank output. Adding a fallback to `loginctl list-sessions` plus an explicit message solved the silent behavior.
- **Menu number input & terminal control characters:** The earlier menu displayed `1)`-`4)` but only accepted text names, and `script` recorded raw ANSI escape sequences. Both scripts now accept `1`-`4` as well as names, and Bash evidence was captured cleanly with `tee`.

