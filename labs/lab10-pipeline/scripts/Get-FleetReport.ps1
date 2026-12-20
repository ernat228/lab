#Requires -Version 7.0
<#
.SYNOPSIS
    Lab 10 - fleet report. Live machine data + inventory.csv joined to a messy staff.csv.
    Produces output/fleet-clean.csv and output/fleet-report.html.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

# ---- paths: everything from $PSScriptRoot, so it runs from any folder ----
$root      = Split-Path $PSScriptRoot -Parent
$staffPath = Join-Path $root 'input/staff.csv'
$invPath   = Join-Path $root 'input/inventory.csv'
$outDir    = Join-Path $root 'output'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$inv = [Globalization.CultureInfo]::InvariantCulture

# ---- Step 1: live data from this machine ----
function Get-LiveMachine {
    $uptime = [math]::Round((Get-Uptime).TotalDays, 1)
    if ($IsWindows) {
        $os   = Get-CimInstance Win32_OperatingSystem
        $cs   = Get-CimInstance Win32_ComputerSystem
        $disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$($env:SystemDrive)'"
        [pscustomobject]@{
            Hostname   = $env:COMPUTERNAME
            OS         = "$($os.Caption) $($os.Version)"
            MemoryGB   = [math]::Round($cs.TotalPhysicalMemory / 1GB, 1)
            FreeDiskGB = [math]::Round($disk.FreeSpace / 1GB, 1)
            UptimeDays = $uptime
            LastUser   = $cs.UserName
            ReportedAt = (Get-Date -Format 'yyyy-MM-dd HH:mm')
        }
    }
    else {
        $mem = if ($IsMacOS) { [int64](sysctl -n hw.memsize) }
               else { [int64](((Get-Content /proc/meminfo -TotalCount 1) -replace '\D', '')) * 1KB }
        $free = (Get-PSDrive -PSProvider FileSystem | Where-Object Free | Select-Object -First 1).Free
        [pscustomobject]@{
            Hostname   = [Environment]::MachineName
            OS         = [string][Environment]::OSVersion
            MemoryGB   = [math]::Round($mem / 1GB, 1)
            FreeDiskGB = [math]::Round($free / 1GB, 1)
            UptimeDays = $uptime
            LastUser   = [Environment]::UserName
            ReportedAt = (Get-Date -Format 'yyyy-MM-dd HH:mm')
        }
    }
}

# ---- lookup table: every spelling -> one of IT, Finance, HR, Sales, Logistics ----
# Hashtable keys are case-insensitive. A spelling that is not here is FLAGGED, never guessed.
$deptMap = @{
    'it' = 'IT'; 'i.t.' = 'IT'; 'information technology' = 'IT'
    'finance' = 'Finance'; 'fin' = 'Finance'; 'accounting' = 'Finance'
    'hr' = 'HR'; 'human resources' = 'HR'
    'sales' = 'Sales'
    'logistics' = 'Logistics'
}

function ConvertTo-IsoDate([string]$Text) {
    $d = [datetime]::MinValue
    $formats = [string[]]@('yyyy-MM-dd', 'dd.MM.yyyy')
    if ([datetime]::TryParseExact($Text, $formats, $inv, [Globalization.DateTimeStyles]::None, [ref]$d)) {
        return $d.ToString('yyyy-MM-dd')
    }
    return $null
}

function ConvertTo-Number($Value) {
    $n = 0.0
    if ([double]::TryParse("$Value".Trim(), [Globalization.NumberStyles]::Float, $inv, [ref]$n)) { return $n }
    return $null
}

# ---- Step 3: normalise + validate every staff row ----
$staffRaw = @(Import-Csv -Path $staffPath)
$rowsIn   = $staffRaw.Count

$normalised = foreach ($r in $staffRaw) {
    $issues = [System.Collections.Generic.List[string]]::new()
    $t = { param($v) "$v".Trim() }

    $id    = & $t $r.EmployeeId
    $name  = & $t $r.FullName
    $dept  = & $t $r.Department
    $mail  = (& $t $r.Email).ToLower()
    $host_ = & $t $r.Hostname
    $hire  = & $t $r.HireDate

    if (-not $id)   { $issues.Add('EmployeeId empty') }
    if (-not $name) { $issues.Add('FullName empty') }

    if (-not $dept) { $issues.Add('Department empty') }
    elseif ($deptMap.ContainsKey($dept)) { $dept = $deptMap[$dept] }
    else { $issues.Add("Department unknown: '$dept'") }

    if (-not $hire) { $issues.Add('HireDate empty') }
    else {
        $iso = ConvertTo-IsoDate $hire
        if ($iso) { $hire = $iso } else { $issues.Add("HireDate unparseable: '$hire'") }
    }

    if (-not $host_) { $issues.Add('Hostname empty') }

    [pscustomobject]@{
        EmployeeId = $id; FullName = $name; Department = $dept; Email = $mail
        Hostname = $host_; HireDate = $hire; Issues = $issues
    }
}

# ---- duplicates: after normalising, keep the first, count the rest ----
$seen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$dupes = 0
$kept = foreach ($p in $normalised) {
    if ($p.EmployeeId -and -not $seen.Add($p.EmployeeId)) { $dupes++; continue }
    $p
}

# ---- Step 4: machines = inventory + live object ----
$machines = @{}
foreach ($m in (Import-Csv -Path $invPath)) {
    $h = "$($m.Hostname)".Trim()
    if ($h) { $machines[$h] = $m }
}
$live = Get-LiveMachine
foreach ($n in 'MemoryGB', 'FreeDiskGB', 'UptimeDays') { $live.$n = ([double]$live.$n).ToString('0.#', $inv) }
$machines[$live.Hostname] = $live

$clean = foreach ($p in $kept) {
    $m = $null
    if ($p.Hostname) {
        if ($machines.ContainsKey($p.Hostname)) { $m = $machines[$p.Hostname] }
        else { $p.Issues.Add('no machine report') }
    }
    [pscustomobject]@{
        EmployeeId = $p.EmployeeId
        FullName   = $p.FullName
        Department = $p.Department
        Email      = $p.Email
        Hostname   = $p.Hostname
        HireDate   = $p.HireDate
        OS         = $m.OS
        MemoryGB   = $m.MemoryGB
        FreeDiskGB = $m.FreeDiskGB
        UptimeDays = $m.UptimeDays
        Status     = if ($p.Issues.Count) { 'FLAGGED' } else { 'OK' }
        Issue      = $p.Issues -join '; '
    }
}
$clean = @($clean)

$flagged = @($clean | Where-Object Status -eq 'FLAGGED')
$okRows  = @($clean | Where-Object Status -eq 'OK')
$checkOk = ($rowsIn -eq ($okRows.Count + $flagged.Count + $dupes))

# machines with no owner
$owned = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
foreach ($p in $normalised) { if ($p.Hostname) { [void]$owned.Add($p.Hostname) } }
$noOwner = @($machines.GetEnumerator() | Where-Object { -not $owned.Contains($_.Key) } | ForEach-Object {
    [pscustomobject]@{
        Hostname = $_.Key; OS = $_.Value.OS; FreeDiskGB = $_.Value.FreeDiskGB; UptimeDays = $_.Value.UptimeDays
    }
} | Sort-Object Hostname)

# needs attention: < 10 GB free or > 30 days uptime (cast before compare)
$ownerOf = @{}
foreach ($c in $clean) { if ($c.Hostname) { $ownerOf[$c.Hostname] = $c.FullName } }
$attention = @($machines.GetEnumerator() | ForEach-Object {
    $disk = ConvertTo-Number $_.Value.FreeDiskGB
    $up   = ConvertTo-Number $_.Value.UptimeDays
    $why = @()
    if ($null -ne $disk -and $disk -lt 10) { $why += 'low disk' }
    if ($null -ne $up   -and $up   -gt 30) { $why += 'long uptime' }
    if ($why) {
        [pscustomobject]@{
            Hostname = $_.Key; Owner = $ownerOf[$_.Key]
            FreeDiskGB = $_.Value.FreeDiskGB; UptimeDays = $_.Value.UptimeDays; Reason = $why -join ', '
        }
    }
} | Sort-Object Hostname)

# ---- Step 5a: CSV (straight from objects, no Format-*) ----
$clean | Export-Csv -Path (Join-Path $outDir 'fleet-clean.csv') -Encoding utf8BOM

# ---- Step 5b: HTML ----
function New-Section([string]$Title, $Rows, [string[]]$Props) {
    $h = [System.Net.WebUtility]::HtmlEncode($Title)
    if (@($Rows).Count -eq 0) { return "<h2>$h</h2><p>None.</p>" }
    ($Rows | Select-Object $Props | ConvertTo-Html -Fragment -PreContent "<h2>$h</h2>") -join "`n"
}

$cols = 'EmployeeId', 'FullName', 'Email', 'Hostname', 'HireDate', 'OS', 'MemoryGB', 'FreeDiskGB', 'UptimeDays', 'Status'
$deptSections = $clean | Group-Object { if ($_.Department) { $_.Department } else { '(no department)' } } |
    Sort-Object Name | ForEach-Object {
        New-Section "$($_.Name) ($($_.Count))" ($_.Group | Sort-Object FullName) $cols
    }

$checkText = if ($checkOk) { 'OK' } else { 'MISMATCH' }
$summary = @"
<h2>Summary</h2>
<ul>
<li>Rows in: $rowsIn</li>
<li>Duplicates removed: $dupes</li>
<li>Rows flagged: $($flagged.Count)</li>
<li>Rows OK: $($okRows.Count)</li>
<li>Check (in = OK + flagged + duplicates): $rowsIn = $($okRows.Count) + $($flagged.Count) + $dupes - $checkText</li>
</ul>
"@

$html = @"
<!DOCTYPE html>
<html><head><meta charset="utf-8"><title>Fleet report</title>
<style>
body{font-family:Segoe UI,Arial,sans-serif;margin:2em;color:#222}
table{border-collapse:collapse;margin-bottom:1em}
th,td{border:1px solid #ccc;padding:4px 8px;text-align:left}
th{background:#eee}
</style></head><body>
<h1>Fleet report - $(Get-Date -Format 'yyyy-MM-dd HH:mm')</h1>
$summary
$($deptSections -join "`n")
$(New-Section 'Needs attention (< 10 GB free or > 30 days uptime)' $attention 'Hostname', 'Owner', 'FreeDiskGB', 'UptimeDays', 'Reason')
$(New-Section 'Machines with no owner' $noOwner 'Hostname', 'OS', 'FreeDiskGB', 'UptimeDays')
$(New-Section 'Flagged rows' $flagged 'EmployeeId', 'FullName', 'Department', 'Hostname', 'HireDate', 'Issue')
</body></html>
"@
Set-Content -Path (Join-Path $outDir 'fleet-report.html') -Value $html -Encoding utf8

Write-Host "In: $rowsIn | OK: $($okRows.Count) | flagged: $($flagged.Count) | duplicates: $dupes | check: $checkText"
