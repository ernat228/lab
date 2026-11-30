# Lab 7: CLI dojo

All challenges were solved in the Windows command line (cmd), with no graphical tools.
Time is the clock time (HH:MM) when the command was solved.

| # | Challenge | Command | Time |
|---|-----------|---------|------|
| 1 | Print the full path of the current directory | `cd` | 19:57 |
| 2 | Show the computer name and the logged-in account | `whoami` | 20:04 |
| 3 | With one command, create C:\dojo\logs\old and C:\dojo\backup | `mkdir C:\dojo\logs\old C:\dojo\backup` | 20:05 |
| 4 | Create C:\dojo\notes.txt with "dojo started" and the current time | `(echo dojo started& echo %time%) > C:\dojo\notes.txt` | 20:09 |
| 5 | Show the full path of the ping program | `where ping` | 20:11 |
| 6 | Show IPv4 address, default gateway and DNS servers only | `ipconfig /all \| findstr /c:"IPv4" /c:"шлюз" /c:"DNS-серверы" /c:"192.168.101.1" \| findstr /v "DHCP"` | 20:16 |
| 7 | Save the process list to C:\dojo\procs.txt and print the line count | `tasklist > C:\dojo\procs.txt` then `find /c /v "" C:\dojo\procs.txt` | 20:18 |
| 8 | Start Notepad, find its PID, end it by PID | `start notepad`, `tasklist \| findstr /i notepad`, `taskkill /pid 4400 /f` | 20:20 |
| 9 | Print only the ERROR lines of app.log | `findstr /b "ERROR" C:\dojo\logs\app.log` | 20:23 |
| 10 | Print how many lines of app.log are not INFO lines | `findstr /v /b "INFO" C:\dojo\logs\app.log \| find /c /v ""` | 20:25 |
| 11 | Copy app.log to C:\dojo\backup and show both sizes with one dir | `copy C:\dojo\logs\app.log C:\dojo\backup` then `dir C:\dojo\logs\app.log C:\dojo\backup\app.log` | 20:34 |
| 12 | Run dir C:\nothing-here with no screen output, error saved to errors.txt | `dir C:\nothing-here >nul 2>C:\dojo\errors.txt` | 20:38 |
| 13 | Ping the gateway once, print "gateway OK" or "gateway DOWN" | `ping -n 1 192.168.101.1 \| find "TTL=" >nul && echo gateway OK \|\| echo gateway DOWN` | 20:40 |
| 14 | Print lines of app.log mentioning user1 (case-insensitive) with line numbers | `findstr /i /n "user1" C:\dojo\logs\app.log` | 20:42 |
| 15 | Print scores.txt sorted from highest to lowest | `sort /r C:\dojo\scores.txt` | 20:43 |
| 16 | List only processes using more than 50 MB of memory | `tasklist /fi "memusage gt 51200"` | 20:46 |
| 17 | Find which process listens on TCP port 135 (name, not just PID) | `netstat -ano \| findstr /c:":135 "` then `tasklist /fi "pid eq 1796"` | 20:50 |
| 18 | Make dojo.test resolve to 127.0.0.1, prove it with ping, undo and prove that | `echo 127.0.0.1 dojo.test >> %SystemRoot%\System32\drivers\etc\hosts`, `ping -n 1 dojo.test`, then `findstr /v /c:"dojo.test" %SystemRoot%\System32\drivers\etc\hosts > %TEMP%\hosts.new`, `copy /y %TEMP%\hosts.new %SystemRoot%\System32\drivers\etc\hosts`, `ipconfig /flushdns`, `ping -n 1 dojo.test` | 20:55 |
| 19 | List every file under C:\dojo with its path and size in bytes | `for /r C:\dojo %f in (*) do @echo %f %~zf` | 20:56 |
| 20 | Mirror C:\dojo\logs to C:\dojo\backup\logs with a log file, four runs, print exit codes | `robocopy C:\dojo\logs C:\dojo\backup\logs /mir /log+:C:\dojo\robocopy.log` then `echo %errorlevel%` after each run | 21:01 |

## Explanations

**Challenge 14.** There is more than one match because `findstr` searches for a substring. `user1` also matches `user10` to `user19`. That gives 11 INFO lines (`user1`, `user10`-`user19`), plus one ERROR and one WARN line for `user1`: 13 lines in total.

**Challenge 17.** Port 135 is listened to by PID 1796, which is `svchost.exe`.

**Challenge 20.** Exit codes of the four runs:

| Run | Exit code | Meaning |
|-----|-----------|---------|
| 1 (first mirror) | 1 | One file (app.log) was copied; the destination did not have it. |
| 2 (after adding new.txt) | 1 | One new file (new.txt) was copied. |
| 3 (after deleting new.txt) | 2 | The destination had an extra file (new.txt), and /mir removed it. |
| 4 (nothing changed) | 0 | Source and destination already match, nothing was copied. |

Robocopy exit codes are bit flags: 1 = files copied, 2 = extra files in the destination, 4 = mismatches, 8 or more = errors.

## Evidence

- `evidence/output-all-challenges.txt`: output of every challenge
- `evidence/screenshots/ch01.png` ... `ch20.png`: one terminal screenshot per challenge
- evidence/output-for-five-hardest.txt: output of the five hardest challenges (16-20)
