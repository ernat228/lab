# Lab 9 — The help-system scavenger hunt

## Q1
**Answer:**
Cmdlet: `Stop-Service`. Parameter: `-Force`.
**Path:**
`Get-Command *service*` → `Get-Help Stop-Service` → `Get-Help Stop-Service -Examples` → `Get-Help Stop-Service -Parameter Force`

## Q2
**Answer:**
`Get-Command -Noun Process`
**Path:**
`Get-Help Get-Command` (checked syntax block, saw `-Noun` and `-Verb`) → `Get-Help Get-Command -Parameter Noun` → `Get-Help Get-Command -Examples`

## Q3
**Answer:**
`-Recurse` makes it go into subfolders; `-Depth` limits how many levels deep it goes.
**Path:**
`Get-Help Get-ChildItem` → `Get-Help Get-ChildItem -Parameter Recurse` → `Get-Help Get-ChildItem -Parameter *depth*`

## Q4
**Answer:**
`Get-ChildItem -Hidden` (or `Get-ChildItem -Attributes Hidden`).
**Path:**
`Get-Help Get-ChildItem` → `Get-Help Get-ChildItem -Parameter Force` (dead end: includes hidden and system files alongside normal files, not hidden only) → `Get-Help Get-ChildItem -Parameter Hidden` → `Get-Help Get-ChildItem -Parameter Attributes`

## Q5
**Answer:**
- `?` → `Where-Object`
- `%` → `ForEach-Object`
- `sort` → `Sort-Object`
**Path:**
`Get-Command *alias*` → `Get-Help Get-Alias -Examples` → `Get-Alias -Name "?"` (dead end: wildcard matched all single-character aliases) → `Get-Help Get-Alias -Parameter Name` → `Get-Alias | Where-Object Name -in '?', '%', 'sort'`

## Q6
**Answer:**
Cmdlet: `Get-Content`. Parameter: `-Tail 10` (alias `-Last 10`).
**Path:**
`Get-Command *file*` (dead end: didn't see a line-reading cmdlet) → `Get-Command *content*` → `Get-Help Get-Content` → `Get-Help Get-Content -Parameter Tail` → `Get-Help Get-Content -Examples`

## Q7
**Answer:**
Topic: `about_Comparison_Operators`. Operator: `-ceq`.
**Path:**
`Get-Help about_*operator*` → `Get-Help about_Operators` (pointed to specific operator topics) → `Get-Help about_Comparison_Operators`

## Q8
**Answer:**
`WorkingSet64` (also `WorkingSet` / `WS`, `PagedMemorySize64`, `PrivateMemorySize64`). Found by piping `Get-Process` into `Get-Member`.
**Path:**
`Get-Help Get-Process` (does not list object properties) → `Get-Process | Get-Member -MemberType Property` → `Get-Process | Get-Member *memory*` → `Get-Process | Get-Member *working*`

## Q9
**Answer:**
`Get-Process | Sort-Object -Property CPU -Descending | Select-Object -First 5 -Property Name, CPU`
**Path:**
`Get-Process | Get-Member *cpu*` → `Get-Help Sort-Object -Examples` → `Get-Command *select*` → `Get-Help Select-Object -Parameter First` → `Get-Help Select-Object -Parameter Property`

## Q10
**Answer:**
Cmdlet: `Test-NetConnection` (Windows) or `Test-Connection` (PowerShell 7). Parameter: `-Port` (for `Test-NetConnection`) or `-TcpPort` (for `Test-Connection`).
**Path:**
`Get-Command *port*` (dead end: too many unrelated results) → `Get-Command *connection*` → `Get-Help Test-Connection -Parameter *port*` → `Get-Help Test-NetConnection -Parameter Port`

## Q11
**Answer:**
Cmdlet: `Import-Csv`. Parameter: `-Delimiter ';'`
**Path:**
`Get-Command *csv*` → `Get-Help ConvertFrom-Csv` (dead end: converts strings, does not read directly from a file path) → `Get-Help Import-Csv` → `Get-Help Import-Csv -Parameter Delimiter` → `Get-Help Import-Csv -Examples`

## Q12
**Answer:**
Current execution policies by scope (`Get-ExecutionPolicy -List`):
- `MachinePolicy`: `Undefined`
- `UserPolicy`: `Undefined`
- `Process`: `Undefined`
- `CurrentUser`: `Undefined`
- `LocalMachine`: `Undefined`

Topic explaining scopes: `about_Execution_Policies`.
**Path:**
`Get-Command *ExecutionPolicy*` → `Get-Help Get-ExecutionPolicy -Examples` (found `-List`) → `Get-Help about_*execution*` → `Get-Help about_Execution_Policies`

## Q13
**Answer:**
`Get-WinEvent -LogName System -MaxEvents 20`
**Path:**
`Get-Command *event*` → `Get-Help Get-Event` (dead end: PowerShell session event queue, not Windows logs) → `Get-Command *win*event*` → `Get-Help Get-WinEvent -Examples` → `Get-Help Get-WinEvent -Parameter MaxEvents`

## Q14
**Answer:**
Object type: `System.DateTime`. Method: `AddDays(30)` (used as `(Get-Date).AddDays(30)`).
**Path:**
`Get-Help Get-Date -Full` (checked OUTPUTS section, found `System.DateTime`) → `Get-Date | Get-Member` → `Get-Date | Get-Member -MemberType Method *day*`

## Q15
**Answer:**
Common parameter: `-WhatIf`. Documented in: `about_CommonParameters`.
**Path:**
`Get-Help Stop-Service -Full` (noticed `-WhatIf` and a note pointing to `about_CommonParameters`) → `Get-Help about_*common*` → `Get-Help about_CommonParameters`

---

## Step 3 — CMD Equivalents

### 1. Q1 in CMD (Stopping a service and forcing dependent services to stop)
- **CMD Command:**
  `net stop <service>` (known beforehand that `net stop` prompts when dependent services exist and `/y` confirms; `sc stop <service>` has no documented flag for dependent services).
- **Path in CMD:**
  `help` (saw `SC`, did not see `NET` listed) → `sc /?` → `sc stop /?` (dead end: printed `[SC] OpenService FAILED 123` instead of help text) → `net /?` (tried `net` from prior knowledge of Windows service commands) → `net stop /?` (shows only `NET STOP service`; neither dependent services nor `/y` appears in `net stop /?`).

### 2. Q3 in CMD (Going into subfolders and limiting depth)
- **CMD Command:**
  `dir /s` recurses into subfolders. CMD `dir` has **no equivalent switch** to limit how many levels deep it goes.
- **Path in CMD:**
  `help` → `dir /?` (found `/S` for all subdirectories; checked all remaining switches in `dir /?` and found no depth-limit switch).

### 3. Q4 in CMD (Listing hidden files only)
- **CMD Command:**
  `dir /a:h` (or `dir /ah`)
- **Path in CMD:**
  `help` → `dir /?` (found `/A` for attributes and `H` for hidden files).

---

## Step 4 — Closing Paragraph

CMD was much harder to get complete answers out of because its help output lacks consistent structure, parameter filtering, and examples. For **Q4**, `dir /?` was quick because `/A` and `H` were right on one screen of switches. It got hard on **Q3** and **Q1**: in **Q3**, `Get-Help Get-ChildItem -Parameter *depth*` immediately surfaced `-Depth` with its explanation, whereas `dir /?` only showed `/S` for full recursion and forced me to read every flag manually to see there is no depth limit. The hardest moment was **Q1**: `Get-Help Stop-Service -Parameter Force` explicitly stated that `-Force` stops a service even when other services depend on it, whereas in CMD `help` did not even list `net`, `sc stop /?` hit a dead end with `[SC] OpenService FAILED 123`, and `net stop /?` showed only `NET STOP service` without mentioning dependent services or `/y` (which I only knew from prior experience).
