<#
.SYNOPSIS
    Generates clearly labelled synthetic sample datasets for the
    Mine Production & Equipment Downtime Analytics Dashboard project.
.DESCRIPTION
    Creates two deterministic CSV files in data/raw/:
      - production_records.csv  (3,285 rows: 365 days x 3 sections x 3 shifts)
      - equipment_downtime.csv  (synthetic downtime log events across the same 12 months)
    All values are 100% synthetic sample data for academic/portfolio demonstration.
#>

$ErrorActionPreference = "Stop"

$projectRoot = Split-Path -Parent $PSScriptRoot
$rawDir = Join-Path $projectRoot "data\raw"
if (-not (Test-Path $rawDir)) {
    New-Item -ItemType Directory -Path $rawDir -Force | Out-Null
}

# Fixed seed so anyone running this script gets the exact same synthetic dataset
$rng = [System.Random]::new(202501)

function Get-NormalApprox {
    param([double]$Mean, [double]$StdDev, [double]$MinVal, [double]$MaxVal)
    # Box-Muller transform
    $u1 = 1.0 - $rng.NextDouble()
    $u2 = 1.0 - $rng.NextDouble()
    $z = [Math]::Sqrt(-2.0 * [Math]::Log($u1)) * [Math]::Sin(2.0 * [Math]::PI * $u2)
    $val = $Mean + $z * $StdDev
    if ($val -lt $MinVal) { $val = $MinVal }
    if ($val -gt $MaxVal) { $val = $MaxVal }
    return $val
}

$sections = @(
    @{ Name = "Pit North";           BaseTarget = 520.0; Equipment = @("EQ-EXC-01", "EQ-DMP-01", "EQ-LDR-01") },
    @{ Name = "Pit South";           BaseTarget = 480.0; Equipment = @("EQ-EXC-02", "EQ-DMP-02", "EQ-LDR-02") },
    @{ Name = "Crushing & Haulage";  BaseTarget = 600.0; Equipment = @("EQ-CRH-01", "EQ-CNV-01", "EQ-DMP-03") }
)

$equipmentMeta = @{
    "EQ-EXC-01" = "Excavator"
    "EQ-EXC-02" = "Excavator"
    "EQ-DMP-01" = "Dump Truck"
    "EQ-DMP-02" = "Dump Truck"
    "EQ-DMP-03" = "Dump Truck"
    "EQ-LDR-01" = "Wheel Loader"
    "EQ-LDR-02" = "Wheel Loader"
    "EQ-CRH-01" = "Primary Crusher"
    "EQ-CNV-01" = "Belt Conveyor"
}

$shifts = @(
    @{ Name = "Shift A"; AttFactor = 0.91 },
    @{ Name = "Shift B"; AttFactor = 0.87 },
    @{ Name = "Shift C"; AttFactor = 0.80 }
)

$monthNames = @("", "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec")

# ---------------------------------------------------------
# 1. Generate Production Records (2025-01-01 to 2025-12-31)
# ---------------------------------------------------------
$prodRows = [System.Collections.Generic.List[string]]::new()
$prodRows.Add("record_id,record_date,month_num,month_name,section,shift,equipment_id,planned_tonnage,actual_tonnage,operating_hours")

$startDate = [datetime]::new(2025, 1, 1)
$recordId = 1

for ($d = 0; $d -lt 365; $d++) {
    $currDate = $startDate.AddDays($d)
    $dateStr = $currDate.ToString("yyyy-MM-dd")
    $mNum = $currDate.Month
    $mName = $monthNames[$mNum]

    # Seasonal factor: monsoon months (Jul, Aug, Sep) have lower operational efficiency
    $seasonFactor = switch ($mNum) {
        { $_ -in 7, 8, 9 } { 0.80 }
        { $_ -in 5, 6 }    { 0.96 }
        default            { 1.01 }
    }

    foreach ($sec in $sections) {
        foreach ($sh in $shifts) {
            # Rotate primary logged equipment across days cleanly
            $eqList = $sec.Equipment
            $eqId = $eqList[($d + $shifts.IndexOf($sh)) % $eqList.Count]

            # Planned tonnage varies slightly by day of week / target
            $planned = [Math]::Round((Get-NormalApprox -Mean $sec.BaseTarget -StdDev 28.0 -MinVal ($sec.BaseTarget * 0.85) -MaxVal ($sec.BaseTarget * 1.15)), 2)

            # Actual attainment combines shift, seasonal, and random variation
            $expectedAtt = $sh.AttFactor * $seasonFactor
            $attRatio = Get-NormalApprox -Mean $expectedAtt -StdDev 0.065 -MinVal 0.45 -MaxVal 1.05
            $actual = [Math]::Round($planned * $attRatio, 2)

            # 8-hour shift with realistic operating hours correlated with attainment
            $opHours = [Math]::Round([Math]::Min(8.0, [Math]::Max(3.2, 8.0 * $attRatio - ($rng.NextDouble() * 0.35))), 2)

            $prodRows.Add("$recordId,$dateStr,$mNum,$mName,$($sec.Name),$($sh.Name),$eqId,$planned,$actual,$opHours")
            $recordId++
        }
    }
}

$prodPath = Join-Path $rawDir "production_records.csv"
[System.IO.File]::WriteAllText($prodPath, (($prodRows -join "`n") + "`n"), [System.Text.UTF8Encoding]::new($false))

# ---------------------------------------------------------
# 2. Generate Equipment Downtime Events
# ---------------------------------------------------------
$causeCatalog = @(
    @{ Category = "Mechanical Breakdown";  Reasons = @("Hydraulic Hose Rupture", "Engine Overheating", "Gearbox Bearing Failure", "Crusher Liner Jam"); Weight = 32; Unplanned = 1; MeanHrs = 3.6; StdHrs = 1.4 },
    @{ Category = "Power Failure";         Reasons = @("Grid Substation Trip", "Feeder Cable Fault", "Voltage Fluctuation Stop", "Transformer Trip");   Weight = 24; Unplanned = 1; MeanHrs = 3.1; StdHrs = 1.2 },
    @{ Category = "Scheduled Maintenance"; Reasons = @("Preventive Lubrication", "Scheduled Filter Change", "Belt Tension Inspection", "Safety Audit Stop"); Weight = 21; Unplanned = 0; MeanHrs = 2.4; StdHrs = 0.8 },
    @{ Category = "Weather Delay";         Reasons = @("Heavy Rain Haul Stop", "Pit Waterlogging", "Lightning Safety Halt");                             Weight = 13; Unplanned = 1; MeanHrs = 2.9; StdHrs = 1.1 },
    @{ Category = "Operational Delay";     Reasons = @("Shift Handover Delay", "Haul Road Congestion", "Material Stockpile Wait");                       Weight = 10; Unplanned = 1; MeanHrs = 1.5; StdHrs = 0.6 }
)

# Build weighted lookup
$weightedCauses = [System.Collections.Generic.List[hashtable]]::new()
foreach ($c in $causeCatalog) {
    for ($w = 0; $w -lt $c.Weight; $w++) {
        $weightedCauses.Add($c)
    }
}

$dtRows = [System.Collections.Generic.List[string]]::new()
$dtRows.Add("downtime_id,event_date,month_num,month_name,section,shift,equipment_id,equipment_type,downtime_category,downtime_reason,downtime_hours,is_unplanned")

$dtId = 1
for ($d = 0; $d -lt 365; $d++) {
    $currDate = $startDate.AddDays($d)
    $dateStr = $currDate.ToString("yyyy-MM-dd")
    $mNum = $currDate.Month
    $mName = $monthNames[$mNum]

    # Slightly higher event count during monsoon (Jul-Sep)
    $baseEvents = if ($mNum -in 7, 8, 9) { 3 } else { 2 }
    $extra = if ($rng.NextDouble() -lt 0.38) { 1 } else { 0 }
    $eventsToday = $baseEvents + $extra

    for ($e = 0; $e -lt $eventsToday; $e++) {
        $sec = $sections[$rng.Next(0, $sections.Count)]
        # Shift C gets slightly higher probability of downtime events
        $shRoll = $rng.NextDouble()
        $sh = if ($shRoll -lt 0.27) { $shifts[0] } elseif ($shRoll -lt 0.59) { $shifts[1] } else { $shifts[2] }

        $eqId = $sec.Equipment[$rng.Next(0, $sec.Equipment.Count)]
        $eqType = $equipmentMeta[$eqId]

        # Pick cause; increase Weather Delay likelihood in Jul-Sep
        if (($mNum -in 7, 8, 9) -and ($rng.NextDouble() -lt 0.24)) {
            $cause = $causeCatalog[3]
        } else {
            $cause = $weightedCauses[$rng.Next(0, $weightedCauses.Count)]
        }

        $reason = $cause.Reasons[$rng.Next(0, $cause.Reasons.Count)]
        $hrs = [Math]::Round((Get-NormalApprox -Mean $cause.MeanHrs -StdDev $cause.StdHrs -MinVal 0.5 -MaxVal 8.0), 2)

        $dtRows.Add("$dtId,$dateStr,$mNum,$mName,$($sec.Name),$($sh.Name),$eqId,$eqType,$($cause.Category),$reason,$hrs,$($cause.Unplanned)")
        $dtId++
    }
}

$dtPath = Join-Path $rawDir "equipment_downtime.csv"
[System.IO.File]::WriteAllText($dtPath, (($dtRows -join "`n") + "`n"), [System.Text.UTF8Encoding]::new($false))

Write-Host "Generated $($prodRows.Count - 1) production records at: $prodPath"
Write-Host "Generated $($dtRows.Count - 1) downtime records at: $dtPath"

