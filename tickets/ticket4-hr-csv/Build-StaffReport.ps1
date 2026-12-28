<#
.SYNOPSIS
    Cleans the HR staff export and builds a report by department.

.DESCRIPTION
    Imports a raw UTF-8 HR CSV file, normalises full names, emails, department names,
    and mixed hire date formats (yyyy-MM-dd, dd.MM.yyyy, M/d/yyyy), removes duplicate
    records by normalised email, flags unrepairable rows (missing required fields or
    invalid dates/salaries) without silently dropping them, and exports both a clean
    CSV (staff-clean.csv) and a grouped HTML report (staff-report.html).

.PARAMETER InputPath
    Path to the source HR CSV file.

.PARAMETER OutputDir
    Directory where staff-clean.csv and staff-report.html will be written.

.EXAMPLE
    .\Build-StaffReport.ps1 -InputPath .\input\staff-raw.csv -OutputDir .\output
    Cleans staff-raw.csv and writes staff-clean.csv and staff-report.html into .\output.

.EXAMPLE
    .\Build-StaffReport.ps1 -InputPath C:\HR\may-staff.csv -OutputDir C:\HR\reports
    Runs the monthly cleanup on a custom folder path.
#>
param(
    [Parameter(Mandatory)]
    [string]$InputPath,

    [Parameter(Mandatory)]
    [string]$OutputDir
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $InputPath -PathType Leaf)) {
    Write-Host "Build-StaffReport.ps1: Input file not found: $InputPath"
    exit 1
}

if (-not (Test-Path -LiteralPath $OutputDir -PathType Container)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

function ConvertTo-CleanName {
    param([string]$RawName)
    if ([string]::IsNullOrWhiteSpace($RawName)) { return '' }
    $collapsed = ($RawName.Trim() -replace '\s+', ' ')
    $words = $collapsed -split ' '
    $fixed = foreach ($w in $words) {
        if ($w.Length -gt 1) {
            $w.Substring(0, 1).ToUpper() + $w.Substring(1).ToLower()
        } else {
            $w.ToUpper()
        }
    }
    return ($fixed -join ' ')
}

function ConvertTo-CleanDepartment {
    param([string]$RawDept)
    if ([string]::IsNullOrWhiteSpace($RawDept)) { return '' }
    $key = ($RawDept.Trim() -replace '\s+', ' ').ToLower()
    switch ($key) {
        { $_ -in @('it', 'i.t.', 'information technology') } { return 'IT' }
        { $_ -in @('hr', 'human resources') }                { return 'Human Resources' }
        { $_ -in @('fin', 'finance') }                       { return 'Finance' }
        { $_ -in @('ops', 'operations') }                    { return 'Operations' }
        { $_ -in @('sales') }                                { return 'Sales' }
        default { return ($RawDept.Trim() -replace '\s+', ' ') }
    }
}

function ConvertTo-IsoDate {
    param([string]$RawDate)
    if ([string]::IsNullOrWhiteSpace($RawDate)) { return $null }
    $trimmed = $RawDate.Trim()
    $formats = @('yyyy-MM-dd', 'dd.MM.yyyy', 'd.M.yyyy', 'M/d/yyyy', 'MM/dd/yyyy')
    $culture = [System.Globalization.CultureInfo]::InvariantCulture
    $parsed = [datetime]::MinValue
    foreach ($fmt in $formats) {
        if ([datetime]::TryParseExact($trimmed, $fmt, $culture, [System.Globalization.DateTimeStyles]::None, [ref]$parsed)) {
            return $parsed.ToString('yyyy-MM-dd')
        }
    }
    return $null
}

$rawRows = @(Import-Csv -LiteralPath $InputPath -Encoding UTF8)
$rowsIn = $rawRows.Count
$seenEmails = @{}
$duplicatesRemoved = 0
$flaggedCount = 0
$cleanRows = New-Object System.Collections.Generic.List[object]

foreach ($row in $rawRows) {
    $empId    = if ($null -ne $row.EmployeeID) { $row.EmployeeID.Trim() } else { '' }
    $fullName = ConvertTo-CleanName $row.FullName
    $email    = if ($null -ne $row.Email) { $row.Email.Trim().ToLower() } else { '' }
    $dept     = ConvertTo-CleanDepartment $row.Department
    $position = if ($null -ne $row.Position) { ($row.Position.Trim() -replace '\s+', ' ') } else { '' }
    $rawDate  = if ($null -ne $row.HireDate) { $row.HireDate.Trim() } else { '' }
    $isoDate  = ConvertTo-IsoDate $rawDate
    $rawSal   = if ($null -ne $row.Salary) { $row.Salary.Trim() } else { '' }

    $salVal = 0
    $salOk = [int]::TryParse($rawSal, [ref]$salVal) -and ($salVal -gt 0)

    if (-not [string]::IsNullOrWhiteSpace($email)) {
        if ($seenEmails.ContainsKey($email)) {
            $duplicatesRemoved++
            continue
        }
        $seenEmails[$email] = $true
    }

    $issues = New-Object System.Collections.Generic.List[string]
    if ([string]::IsNullOrWhiteSpace($empId))    { $issues.Add('Missing EmployeeID') }
    if ([string]::IsNullOrWhiteSpace($fullName)) { $issues.Add('Missing FullName') }
    if ([string]::IsNullOrWhiteSpace($email))    { $issues.Add('Missing Email') }
    if ([string]::IsNullOrWhiteSpace($dept))     { $issues.Add('Missing Department') }
    if ($null -eq $isoDate)                      { $issues.Add("Invalid HireDate ($rawDate)") }
    if (-not $salOk)                             { $issues.Add("Invalid Salary ($rawSal)") }

    $status = 'Clean'
    $issueText = ''
    if ($issues.Count -gt 0) {
        $status = 'Flagged'
        $issueText = ($issues -join '; ')
        $flaggedCount++
    }

    $cleanRows.Add([PSCustomObject]@{
        EmployeeID = $empId
        FullName   = $fullName
        Email      = $email
        Department = if ($dept) { $dept } else { '(Unassigned)' }
        Position   = $position
        HireDate   = if ($isoDate) { $isoDate } else { $rawDate }
        Salary     = if ($salOk) { $salVal } else { 0 }
        Status     = $status
        Issues     = $issueText
    })
}

$csvOutPath  = Join-Path $OutputDir 'staff-clean.csv'
$htmlOutPath = Join-Path $OutputDir 'staff-report.html'

$cleanRows | Sort-Object Department, FullName | Export-Csv -LiteralPath $csvOutPath -NoTypeInformation -Encoding UTF8

# Build grouped HTML report
$validRows   = @($cleanRows | Where-Object { $_.Status -eq 'Clean' })
$flaggedRows = @($cleanRows | Where-Object { $_.Status -eq 'Flagged' })
$groups      = @($validRows | Group-Object Department | Sort-Object Name)

$deptSummaryRows = foreach ($g in $groups) {
    $sumSal = ($g.Group | Measure-Object -Property Salary -Sum).Sum
    $avgSal = [math]::Round(($g.Group | Measure-Object -Property Salary -Average).Average, 0)
    "<tr><td>$($g.Name)</td><td>$($g.Count)</td><td>$("{0:N0}" -f $sumSal)</td><td>$("{0:N0}" -f $avgSal)</td></tr>"
}

$totalSalary = ($validRows | Measure-Object -Property Salary -Sum).Sum

$deptSections = foreach ($g in $groups) {
    $rowsHtml = foreach ($r in ($g.Group | Sort-Object FullName)) {
        "<tr><td>$($r.EmployeeID)</td><td>$($r.FullName)</td><td>$($r.Email)</td><td>$($r.Position)</td><td>$($r.HireDate)</td><td>$("{0:N0}" -f $r.Salary)</td></tr>"
    }
    $gSum = ($g.Group | Measure-Object -Property Salary -Sum).Sum
    @"
    <h3>$($g.Name) ($($g.Count) staff | Total Salary: $("{0:N0}" -f $gSum) KZT)</h3>
    <table>
      <thead><tr><th>ID</th><th>Full Name</th><th>Email</th><th>Position</th><th>Hire Date</th><th>Salary (KZT)</th></tr></thead>
      <tbody>
        $($rowsHtml -join "`n        ")
      </tbody>
    </table>
"@
}

$flaggedHtml = if ($flaggedRows.Count -gt 0) {
    $fRows = foreach ($r in $flaggedRows) {
        "<tr class='flagged'><td>$($r.EmployeeID)</td><td>$($r.FullName)</td><td>$($r.Email)</td><td>$($r.Department)</td><td>$($r.HireDate)</td><td>$($r.Issues)</td></tr>"
    }
    @"
    <h2>Flagged / Unrepairable Records ($($flaggedRows.Count))</h2>
    <table>
      <thead><tr><th>ID</th><th>Full Name</th><th>Email</th><th>Department</th><th>Hire Date</th><th>Issues</th></tr></thead>
      <tbody>
        $($fRows -join "`n        ")
      </tbody>
    </table>
"@
} else {
    "<p>No unrepairable records.</p>"
}

$html = @"
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <title>HR Staff Report by Department</title>
  <style>
    body { font-family: Segoe UI, Arial, sans-serif; margin: 24px; color: #222; }
    h1, h2, h3 { color: #1b365d; }
    table { border-collapse: collapse; width: 100%; margin-bottom: 20px; font-size: 14px; }
    th, td { border: 1px solid #ccc; padding: 6px 10px; text-align: left; }
    th { background: #f0f4f8; }
    .summary-box { background: #f8f9fa; border: 1px solid #ddd; padding: 12px 16px; margin-bottom: 20px; }
    .flagged { background: #fff3cd; }
  </style>
</head>
<body>
  <h1>HR Staff Report by Department</h1>
  <div class="summary-box">
    <strong>Rows in:</strong> $rowsIn &nbsp;|&nbsp;
    <strong>Duplicates removed:</strong> $duplicatesRemoved &nbsp;|&nbsp;
    <strong>Clean records:</strong> $($validRows.Count) &nbsp;|&nbsp;
    <strong>Flagged (unrepairable):</strong> $flaggedCount &nbsp;|&nbsp;
    <strong>Clean Payroll Total:</strong> $("{0:N0}" -f $totalSalary) KZT
  </div>

  <h2>Department Totals (Clean Records)</h2>
  <table>
    <thead><tr><th>Department</th><th>Headcount</th><th>Total Salary (KZT)</th><th>Average Salary (KZT)</th></tr></thead>
    <tbody>
      $($deptSummaryRows -join "`n      ")
    </tbody>
  </table>

  <h2>Staff by Department</h2>
  $($deptSections -join "`n")

  $flaggedHtml
</body>
</html>
"@

Set-Content -LiteralPath $htmlOutPath -Value $html -Encoding UTF8

Write-Host "=== Staff Report Summary ==="
Write-Host "Rows in              : $rowsIn"
Write-Host "Duplicates removed   : $duplicatesRemoved"
Write-Host "Clean records        : $($validRows.Count)"
Write-Host "Flagged unrepairable : $flaggedCount"
Write-Host "Clean CSV            : $csvOutPath"
Write-Host "HTML Report          : $htmlOutPath"
