# Ticket 4 - HR Staff CSV Cleanup & Monthly Report

Reusable Windows PowerShell 5.1 tool (`Build-StaffReport.ps1`) that cleans the monthly HR staff export (`input/staff-raw.csv`), removes duplicate records, flags unrepairable rows without silent data loss, and generates `output/staff-clean.csv` and `output/staff-report.html`.

## 1. The Request (As Received)

> From: Aliya B. (HR)
> Subject: staff list
> Attached is our staff list. I need it by department with totals, and some people are in there twice I think. Also the names look strange in some places. Could you just clean it up? We will need this every month from now on.

## 2. The Real Request (Gaps, Assumptions & Where the Request Was Wrong)

### What the request left out
- **Definition of "totals":** HR asked for the list "by department with totals" without specifying whether totals mean headcount, total monthly salary, average salary, or all three.
- **Canonical department names:** The file mixes `IT`, `it`, `I.T.`, `Information Technology`, `HR`, `hr`, `Human Resources`, `FIN`, `Finance`, `Ops`, `Operations`, and `SALES` with trailing spaces, but no standard naming list was provided.
- **Duplicate resolution rule:** HR did not specify which key defines a duplicate (`EmployeeID` vs `Email`) or which copy to keep when two rows differ in formatting.
- **Handling of unrepairable rows:** No instruction was given on what to do with rows missing required fields (`1039` missing Email, `1041` missing FullName, `1040` missing Department) or containing impossible dates (`1042` has `31.02.2023`).
- **Output format and encoding:** No target format (CSV vs HTML/Excel) or encoding requirement was stated, even though the file contains Cyrillic and Kazakh characters (`Ә, Ө, Ғ, Қ, Ң, Ұ, Ү, І`) in UTF-8 without BOM.

### What was assumed in place of an answer
- **Totals:** Each department section and summary table reports headcount, total salary (KZT), and average salary (KZT) calculated strictly over `Clean` records so broken rows do not skew payroll.
- **Canonical departments:** Mapped to five standard names (`IT`, `Human Resources`, `Finance`, `Operations`, `Sales`), while keeping unknown future departments trimmed rather than discarding them.
- **Duplicates:** Deduplicated by normalised lowercase `Email`, keeping the first occurrence (5 duplicates removed: `1001`, `1011`, `1033`, `1020`, `1005`).
- **Unrepairable rows:** Kept in `staff-clean.csv` with `Status = Flagged` and a human-readable `Issues` column, and listed in a separate yellow-highlighted section in `staff-report.html` so HR can fix them at the source.
- **Dates:** Parsed three date formats (`yyyy-MM-dd`, `dd.MM.yyyy`, `M/d/yyyy`) and normalised valid dates to ISO 8601 (`yyyy-MM-dd`).

### Where the request itself was wrong
- HR described the data quality issue as **"the names look strange in some places"**, implying a minor casing/spacing problem. In reality, the file has much deeper structural defects: **three conflicting date formats** (ISO, European `dd.MM.yyyy`, and US `M/d/yyyy`), an **impossible calendar date (`31.02.2023`)** on a test account (`1042 Тест Тестов`), **missing mandatory fields** (blank Email, blank FullName, blank Department), and **inconsistent department codes** (`FIN`, `Ops`, `I.T.`). Simply fixing name casing would have produced broken department groupings and inaccurate payroll totals.

## 3. How to Run

Open Windows PowerShell 5.1 in `tickets/ticket4-hr-csv/`:

- `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force`
- `Get-Help .\Build-StaffReport.ps1 -Full`
- `.\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output`

No local machine paths are hardcoded anywhere in `Build-StaffReport.ps1`.

## 4. Decisions & Trade-offs

- **PowerShell 5.1 vs. Python (`pandas`):** Python with `pandas` would make CSV grouping and date parsing shorter, but HR and IT staff on Windows machines do not always have Python installed. Writing the tool in built-in Windows PowerShell 5.1 guarantees zero external dependencies on any Windows workstation, at the trade-off of more verbose date-parsing and HTML-generation code.
- **Flagging unrepairable rows vs. dropping or auto-guessing them:** Dropping the 4 broken rows silently would make the report look cleaner, and guessing `31.02.2023` as `28.02.2023` would hide a test record (`Тест Тестов`). Flagging them (`Status = Flagged`) and excluding them from clean department totals adds an extra review step for HR, but prevents silent data loss and keeps payroll totals accurate.
- **Explicit `-Encoding UTF8` vs. default PowerShell 5.1 encoding:** PowerShell 5.1 defaults to the system ANSI code page (Windows-1251/1252) on `Import-Csv`, which corrupts UTF-8 Cyrillic and Kazakh characters. Explicitly passing `-Encoding UTF8` on `Import-Csv`, `Export-Csv`, and `Set-Content` ensures names render correctly across machines with different locales.

## 5. Evidence

- `evidence/get-help-output.txt` - Proves `Get-Help .\Build-StaffReport.ps1 -Full` displays full comment-based help.
- `evidence/missing-file-error.txt` - Proves a missing input path outputs a clear error message without a stack trace and exits with code `1`.
- `evidence/run-on-another-machine.txt` - Proves the script runs cleanly on another machine using relative parameters and produces identical summary counts (`47` in, `5` duplicates, `38` clean, `4` flagged).

## 6. What I Would Do Differently

- **Clarify duplicate precedence when two rows have different values:** Currently the script keeps the first row for a given email; if a later row in next month's export has an updated salary or title, keeping the first row could preserve stale data. Next time I would add a conflict check that flags duplicate emails whose salary or position differ instead of silently dropping the second copy.
