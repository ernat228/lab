# Lab 08 — OverTheWire Bandit (Levels 0–12)

## Helper Script
`scripts/bandit.sh` connects to any Bandit level (`0`–`34`) on port `2220` with argument validation:

    ./lab08-bandit/scripts/bandit.sh <level>

## Walkthrough (Levels 0–12)
*(Passwords are intentionally omitted and stored locally outside this repository.)*

| Level | Command(s) Used | Key Concept |
| :--- | :--- | :--- |
| **0 → 1** | `cat readme` | Reading a plain text file |
| **1 → 2** | `cat ./-` | Handling filenames starting with `-` |
| **2 → 3** | `cat "./--spaces in this filename--"` | Quoting filenames with spaces and dashes |
| **3 → 4** | `ls -la inhere && cat inhere/...Hiding-From-You` | Listing hidden dotfiles |
| **4 → 5** | `file inhere/* && cat inhere/-file07` | Identifying ASCII text among binary files |
| **5 → 6** | `find inhere -type f -size 1033c ! -executable -exec cat {} +` | Filtering files by size and permissions |
| **6 → 7** | `find / -user bandit7 -group bandit6 -size 33c 2>/dev/null -exec cat {} +` | System-wide search by owner, group, and size |
| **7 → 8** | `grep "millionth" data.txt` | Searching text patterns with `grep` |
| **8 → 9** | `sort data.txt \| uniq -u` | Finding a unique line with `sort` and `uniq` |
| **9 → 10** | `strings data.txt \| grep "=="` | Extracting readable strings from binary data |
| **10 → 11** | `base64 -d data.txt` | Base64 decoding |
| **11 → 12** | `tr 'A-Za-z' 'N-ZA-Mn-za-m' < data.txt` | ROT13 decryption with `tr` |
| **12 → 13** | `xxd -r ~/data.txt > data` + loop with `file`, `gzip`, `bzip2`, `tar` | Reversing hexdump and multi-layer decompression |

## Evidence
- `evidence/script-usage-check.txt` — validation output for missing and invalid arguments.
