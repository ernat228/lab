# Lab 10 — The fleet report

## How to run it

Needs PowerShell 7 (Windows; Linux/macOS also work). Command:

    & '<repo>\labs\lab10-pipeline\scripts\Get-FleetReport.ps1'

The script reads `input/staff.csv` and `input/inventory.csv`, measures the machine it runs on,
and writes `output/fleet-clean.csv` and `output/fleet-report.html`. All paths are built from
`$PSScriptRoot`, so it works from any folder (I tested it from `$HOME`; both files got new timestamps).
In `staff.csv` I replaced `CHANGE-ME` for E1001 with my hostname `ernatserikbay`.

## What was wrong with the input

| Problem | How I found it | Rows | What the script does |
|---|---|---|---|
| Same EmployeeId twice (E1007, E1015) | `Group-Object EmployeeId \| Where-Object Count -gt 1` | 2 extra rows | keeps the first, counts the second as a duplicate |
| Department spelled many ways (FIN, finance, I.T., it, sales, Human Resources, Information Technology) | `Group-Object Department -CaseSensitive` | 8 | lookup table maps to IT, Finance, HR, Sales, Logistics |
| Department empty (E1017) | same grouping shows one row with an empty name | 1 | flagged |
| Date as dd.MM.yyyy (E1003, E1009, E1020) | `Where-Object HireDate -notmatch '^\d{4}-\d{2}-\d{2}$'` | 3 | converted to yyyy-MM-dd |
| Ambiguous date 03/04/2023 (E1011) | same check | 1 | flagged: cannot tell 3 April from 4 March |
| Impossible date 2023-02-30 (E1018) | `$d = [datetime]::MinValue; $s \| Where-Object { $h = $_.HireDate.Trim(); $h -and -not [datetime]::TryParseExact($h, [string[]]@('yyyy-MM-dd','dd.MM.yyyy'), [cultureinfo]::InvariantCulture, 'None', [ref]$d) }` lists E1011 and E1018; E1018 matches the yyyy-MM-dd pattern but is not a real date | 1 | flagged |
| EmployeeId empty (Arman Dzhaksybekov) | `$s \| Where-Object { -not $_.EmployeeId.Trim() }` | 1 | flagged |
| Hostname empty (E1014) | `$s \| Where-Object { -not $_.Hostname.Trim() }` | 1 | flagged: no machine to join |
| Hostname not in inventory (E1018, E1019, and the row with empty EmployeeId) | compared staff hostnames with inventory hostnames | 3 | flagged "no machine report" |
| Spaces around values (E1006, E1011, E1015) | `Where-Object` over all properties: value `-ne` value.Trim() | 3 | trimmed |
| E-mail with capital letters (E1009: A.Tulegenova@INNOTECH.KZ) | `Where-Object Email -cmatch '[A-Z]'` | 1 | lower-cased |

## Rows

| | |
|---|---|
| Rows in | 25 |
| Duplicates removed | 2 |
| Rows flagged | 6 |
| Rows OK | 17 |

Check: in = OK + flagged + duplicates, 25 = 17 + 6 + 2.

Flagged rows: E1011 (ambiguous date), E1014 (empty hostname), one row without EmployeeId
(also no machine report), E1017 (empty department), E1018 (impossible date; no machine report),
E1019 (no machine report).

Machines with no owner (in inventory, nobody in staff.csv sits at them): 2 — ALM-OLD-07, ALM-MTG-01.
The inventory has 20 machine rows; staff.csv has 25 rows. The "Needs attention" list
(under 10 GB free or over 30 days uptime) is in `output/fleet-report.html`.

## What did not work the first time

- `pwsh` was not found: I was in Windows PowerShell 5.1. I installed PowerShell 7 with winget and reopened the terminal.
- `Import-Csv` could not find `staff.csv`: the input files were not in `input\` yet (and later I ran commands from the wrong folder). I downloaded the files from Canvas and worked from `lab10-pipeline`.
- The live-machine object used a column `LoggedOnUser`, but `inventory.csv` calls it `LastUser` (and also has `ReportedAt`). I renamed it so the live row joins the inventory rows.
- I pasted the script into the console instead of into the file, so the first run did nothing. I put it into `scripts\Get-FleetReport.ps1` via Notepad.
- `-NoTypeInformation` printed an obsolete-parameter warning in PowerShell 7. I removed it.
- The live machine row had decimal commas (15,7) in fleet-clean.csv because Export-Csv used my Russian regional settings, while the inventory rows use dots (112.4). I convert the live numbers to invariant-culture strings so the whole column is uniform.
