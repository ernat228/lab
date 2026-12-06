# Lab 08 - OverTheWire Bandit (Levels 0-12)

## Helper Script
`scripts/bandit.sh` connects to any Bandit level (`0`-`34`) on port `2220` with argument validation:

    ./scripts/bandit.sh <level>

## Walkthrough (Levels 0-12)
*(Passwords are intentionally omitted and stored locally outside this repository.)*

| Level | Command | Reasoning |
| :--- | :--- | :--- |
| **0** | `ssh bandit0@bandit.labs.overthewire.org -p 2220` | SSH defaults to port 22, so `-p 2220` is required to reach the Bandit server; once logged in, `cat readme` prints the password for level 1. |
| **1** | `cat ./-` | A bare `-` tells `cat` to read from standard input instead of a file, so prefixing `./` forces it to treat `-` as a path in the current directory. |
| **2** | `cat "./--spaces in this filename--"` | Double quotes stop the shell from splitting the filename on spaces into separate arguments, and `./` stops `cat` from parsing the leading `--` as an option flag. |
| **3** | `ls -la inhere && cat inhere/...Hiding-From-You` | Plain `ls` hides dotfiles starting with `.`; the `-a` flag reveals hidden files inside `inhere` (while `-l` adds long-format metadata) so we can locate and read `...Hiding-From-You`. |
| **4** | `file inhere/* && cat inhere/-file07` | The `*` wildcard passes every file in `inhere` to `file`, which inspects their bytes to distinguish binary `data` from the single `ASCII text` file (`-file07`). |
| **5** | `find inhere -type f -size 1033c ! -executable -exec cat {} +` | The three filters narrow `inhere` to regular files (`-type f`) of exactly 1033 bytes (`-size 1033c`) without execute permissions (`! -executable`), and `-exec cat {} +` prints the match directly without typing its path manually. |
| **6** | `find / -user bandit7 -group bandit6 -size 33c 2>/dev/null -exec cat {} +` | Searching from `/` produces hundreds of "Permission denied" errors on restricted directories, so redirecting stderr (`2>/dev/null`) leaves only the matching file owned by `bandit7:bandit6`. |
| **7** | `grep "millionth" data.txt` | `data.txt` contains thousands of word-password pairs, so `grep` scans the file line by line and prints only the line matching `millionth`. |
| **8** | `sort data.txt \| uniq -u` | `uniq` only detects adjacent duplicate lines, so `sort` must group identical lines together first before `uniq -u` outputs the single line that appears once. |
| **9** | `strings data.txt \| grep "=="` | `strings` extracts printable ASCII sequences from the binary noise, and since the password appears immediately after a chain of `=` characters, `grep "=="` isolates those lines. |
| **10** | `base64 -d data.txt` | The file content is Base64-encoded text, so the `-d` flag decodes it back into readable ASCII. |
| **11** | `tr 'A-Za-z' 'N-ZA-Mn-za-m' < data.txt` | ROT13 shifts every Latin letter by 13 positions, so mapping `A-Za-z` to `N-ZA-Mn-za-m` reverses the cipher for both uppercase and lowercase letters while leaving digits and spaces untouched. |
| **12** | `cd "$(mktemp -d)" && xxd -r ~/data.txt > data` + decompression loop | The home directory is read-only and `/tmp` is shared, so `mktemp -d` creates an isolated writable directory; `xxd -r` converts the hexdump back to binary, and the loop checks `file -b` to unpack 8 layers (`gzip` -> `bzip2` -> `gzip` -> `tar` -> `tar` -> `bzip2` -> `tar` -> `gzip`) until `ASCII text` remains. |

## Evidence
- `evidence/script-run-no-argument.txt` - calling `./scripts/bandit.sh` without arguments returns usage error and exit code 1.
- `evidence/script-run-level-5.txt` - connecting to Bandit level 5 via `./scripts/bandit.sh 5` and running `whoami`, `pwd`, `ls -la`, `exit`.
- `evidence/shellcheck-clean.txt` - clean `shellcheck` run on `scripts/bandit.sh` (`exit code: 0`).
