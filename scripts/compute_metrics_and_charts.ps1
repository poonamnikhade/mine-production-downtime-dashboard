<#
.SYNOPSIS
    Computes exact metrics from the synthetic CSV datasets and generates
    PNG summary charts in images/ using .NET DataVisualization.
#>

$ErrorActionPreference = "Stop"
[System.Threading.Thread]::CurrentThread.CurrentCulture = [System.Globalization.CultureInfo]::InvariantCulture

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Windows.Forms.DataVisualization
Add-Type -AssemblyName System.Drawing

$projectRoot = Split-Path -Parent $PSScriptRoot
$prodCsv = Import-Csv (Join-Path $projectRoot "data\raw\production_records.csv")
$dtCsv   = Import-Csv (Join-Path $projectRoot "data\raw\equipment_downtime.csv")

$imgDir = Join-Path $projectRoot "images"
if (-not (Test-Path $imgDir)) {
    New-Item -ItemType Directory -Path $imgDir -Force | Out-Null
}

# ---------------------------------------------------------
# 1. Compute Overall KPIs
# ---------------------------------------------------------
$totalProdRecords = $prodCsv.Count
$totalPlanned = ($prodCsv | Measure-Object -Property planned_tonnage -Sum).Sum
$totalActual  = ($prodCsv | Measure-Object -Property actual_tonnage -Sum).Sum
$totalOpHours = ($prodCsv | Measure-Object -Property operating_hours -Sum).Sum
$overallAttPct = [Math]::Round(($totalActual / $totalPlanned) * 100.0, 2)

$totalDtEvents = $dtCsv.Count
$totalDtHours  = ($dtCsv | Measure-Object -Property downtime_hours -Sum).Sum
$unplannedHours = ($dtCsv | Where-Object { $_.is_unplanned -eq "1" } | Measure-Object -Property downtime_hours -Sum).Sum
$unplannedPct   = [Math]::Round(($unplannedHours / $totalDtHours) * 100.0, 2)

Write-Host "=== OVERALL KPIs (COMPUTED FROM SYNTHETIC CSVs) ==="
Write-Host ("Production Records : {0}" -f $totalProdRecords)
Write-Host ("Total Planned Tons : {0:N2}" -f $totalPlanned)
Write-Host ("Total Actual Tons  : {0:N2}" -f $totalActual)
Write-Host ("Overall Attainment : {0}%" -f $overallAttPct)
Write-Host ("Total Operating Hrs: {0:N2}" -f $totalOpHours)
Write-Host ("Downtime Events    : {0}" -f $totalDtEvents)
Write-Host ("Total Downtime Hrs : {0:N2}" -f $totalDtHours)
Write-Host ("Unplanned DT Hrs   : {0:N2} ({1}%)" -f $unplannedHours, $unplannedPct)
Write-Host ""

# ---------------------------------------------------------
# 2. Monthly Breakdown (plus Monsoon Jul-Sep vs Other Months)
# ---------------------------------------------------------
$monthlyStats = $prodCsv | Group-Object { [int]$_.month_num } | Sort-Object { [int]$_.Name } | ForEach-Object {
    $mNum = [int]$_.Name
    $mName = $_.Group[0].month_name
    $plan = ($_.Group | Measure-Object -Property planned_tonnage -Sum).Sum
    $act  = ($_.Group | Measure-Object -Property actual_tonnage -Sum).Sum
    $dtM  = ($dtCsv | Where-Object { [int]$_.month_num -eq $mNum } | Measure-Object -Property downtime_hours -Sum).Sum
    [PSCustomObject]@{
        MonthNum   = $mNum
        MonthName  = $mName
        Planned    = [Math]::Round($plan, 2)
        Actual     = [Math]::Round($act, 2)
        Attainment = [Math]::Round(($act / $plan) * 100.0, 2)
        DowntimeHr = [Math]::Round($dtM, 2)
    }
}

Write-Host "=== MONTHLY PRODUCTION & DOWNTIME ==="
$monthlyStats | Format-Table -AutoSize

$monsoonRows = $prodCsv | Where-Object { [int]$_.month_num -in 7, 8, 9 }
$nonMonsoonRows = $prodCsv | Where-Object { [int]$_.month_num -notin 7, 8, 9 }
$monsoonAtt = [Math]::Round((($monsoonRows | Measure-Object actual_tonnage -Sum).Sum / ($monsoonRows | Measure-Object planned_tonnage -Sum).Sum) * 100.0, 2)
$nonMonsoonAtt = [Math]::Round((($nonMonsoonRows | Measure-Object actual_tonnage -Sum).Sum / ($nonMonsoonRows | Measure-Object planned_tonnage -Sum).Sum) * 100.0, 2)
Write-Host ("Monsoon (Jul-Sep) Attainment   : {0}%" -f $monsoonAtt)
Write-Host ("Non-Monsoon Months Attainment  : {0}%" -f $nonMonsoonAtt)
Write-Host ""

# ---------------------------------------------------------
# 3. Shift Breakdown
# ---------------------------------------------------------
$shiftStats = $prodCsv | Group-Object shift | Sort-Object Name | ForEach-Object {
    $shName = $_.Name
    $plan = ($_.Group | Measure-Object -Property planned_tonnage -Sum).Sum
    $act  = ($_.Group | Measure-Object -Property actual_tonnage -Sum).Sum
    $dtS  = ($dtCsv | Where-Object { $_.shift -eq $shName } | Measure-Object -Property downtime_hours -Sum).Sum
    $dtCnt = ($dtCsv | Where-Object { $_.shift -eq $shName }).Count
    [PSCustomObject]@{
        Shift          = $shName
        Planned        = [Math]::Round($plan, 2)
        Actual         = [Math]::Round($act, 2)
        Attainment     = [Math]::Round(($act / $plan) * 100.0, 2)
        DowntimeEvents = $dtCnt
        DowntimeHours  = [Math]::Round($dtS, 2)
    }
}
Write-Host "=== SHIFT PERFORMANCE ==="
$shiftStats | Format-Table -AutoSize

# ---------------------------------------------------------
# 4. Section Breakdown
# ---------------------------------------------------------
$sectionStats = $prodCsv | Group-Object section | Sort-Object Name | ForEach-Object {
    $secName = $_.Name
    $plan = ($_.Group | Measure-Object -Property planned_tonnage -Sum).Sum
    $act  = ($_.Group | Measure-Object -Property actual_tonnage -Sum).Sum
    $dtSec = ($dtCsv | Where-Object { $_.section -eq $secName } | Measure-Object -Property downtime_hours -Sum).Sum
    [PSCustomObject]@{
        Section       = $secName
        Planned       = [Math]::Round($plan, 2)
        Actual        = [Math]::Round($act, 2)
        Attainment    = [Math]::Round(($act / $plan) * 100.0, 2)
        DowntimeHours = [Math]::Round($dtSec, 2)
    }
}
Write-Host "=== SECTION PERFORMANCE ==="
$sectionStats | Format-Table -AutoSize

# ---------------------------------------------------------
# 5. Downtime by Category
# ---------------------------------------------------------
$dtCatStats = $dtCsv | Group-Object downtime_category | ForEach-Object {
    $hrs = ($_.Group | Measure-Object -Property downtime_hours -Sum).Sum
    [PSCustomObject]@{
        Category   = $_.Name
        Events     = $_.Count
        Hours      = [Math]::Round($hrs, 2)
        SharePct   = [Math]::Round(($hrs / $totalDtHours) * 100.0, 2)
        AvgHrsEvt  = [Math]::Round(($hrs / $_.Count), 2)
    }
} | Sort-Object Hours -Descending
Write-Host "=== DOWNTIME BY CATEGORY ==="
$dtCatStats | Format-Table -AutoSize

# ---------------------------------------------------------
# 6. Downtime by Equipment
# ---------------------------------------------------------
$dtEqStats = $dtCsv | Group-Object equipment_id | ForEach-Object {
    $hrs = ($_.Group | Measure-Object -Property downtime_hours -Sum).Sum
    [PSCustomObject]@{
        EquipmentId   = $_.Name
        EquipmentType = $_.Group[0].equipment_type
        Section       = $_.Group[0].section
        Events        = $_.Count
        Hours         = [Math]::Round($hrs, 2)
        SharePct      = [Math]::Round(($hrs / $totalDtHours) * 100.0, 2)
    }
} | Sort-Object Hours -Descending
Write-Host "=== DOWNTIME BY EQUIPMENT ==="
$dtEqStats | Format-Table -AutoSize

# ---------------------------------------------------------
# Helper to configure clean charts
# ---------------------------------------------------------
function New-BaseChart {
    param([string]$TitleText, [int]$Width = 1100, [int]$Height = 600)
    $chart = New-Object System.Windows.Forms.DataVisualization.Charting.Chart
    $chart.Width = $Width
    $chart.Height = $Height
    $chart.BackColor = [System.Drawing.Color]::White
    $chart.AntiAliasing = [System.Windows.Forms.DataVisualization.Charting.AntiAliasingStyles]::All
    $chart.TextAntiAliasingQuality = [System.Windows.Forms.DataVisualization.Charting.TextAntiAliasingQuality]::High

    $title = New-Object System.Windows.Forms.DataVisualization.Charting.Title
    $title.Text = $TitleText
    $title.Font = New-Object System.Drawing.Font("Segoe UI", 14, [System.Drawing.FontStyle]::Bold)
    $title.ForeColor = [System.Drawing.Color]::FromArgb(30, 41, 59)
    $chart.Titles.Add($title)

    $area = New-Object System.Windows.Forms.DataVisualization.Charting.ChartArea("MainArea")
    $area.BackColor = [System.Drawing.Color]::FromArgb(248, 250, 252)
    $area.AxisX.MajorGrid.LineColor = [System.Drawing.Color]::FromArgb(226, 232, 240)
    $area.AxisY.MajorGrid.LineColor = [System.Drawing.Color]::FromArgb(226, 232, 240)
    $area.AxisX.LabelStyle.Font = New-Object System.Drawing.Font("Segoe UI", 10)
    $area.AxisY.LabelStyle.Font = New-Object System.Drawing.Font("Segoe UI", 10)
    $area.AxisX.TitleFont = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
    $area.AxisY.TitleFont = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
    $chart.ChartAreas.Add($area)

    $legend = New-Object System.Windows.Forms.DataVisualization.Charting.Legend("Legend")
    $legend.Docking = [System.Windows.Forms.DataVisualization.Charting.Docking]::Top
    $legend.Font = New-Object System.Drawing.Font("Segoe UI", 10)
    $legend.BackColor = [System.Drawing.Color]::Transparent
    $chart.Legends.Add($legend)

    return $chart
}

# ---------------------------------------------------------
# Chart 1: Monthly Planned vs Actual Tonnage & Attainment %
# ---------------------------------------------------------
$c1 = New-BaseChart -TitleText "Monthly Planned vs Actual Tonnage & Attainment % (Synthetic 2025 Data)"
$c1.ChartAreas["MainArea"].AxisX.Title = "Month"
$c1.ChartAreas["MainArea"].AxisX.Interval = 1
$c1.ChartAreas["MainArea"].AxisY.Title = "Tonnage (MT)"
$c1.ChartAreas["MainArea"].AxisY.LabelStyle.Format = "#,##0"
$c1.ChartAreas["MainArea"].AxisY2.Enabled = [System.Windows.Forms.DataVisualization.Charting.AxisEnabled]::True
$c1.ChartAreas["MainArea"].AxisY2.Title = "Attainment (%)"
$c1.ChartAreas["MainArea"].AxisY2.TitleFont = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
$c1.ChartAreas["MainArea"].AxisY2.LabelStyle.Font = New-Object System.Drawing.Font("Segoe UI", 10)
$c1.ChartAreas["MainArea"].AxisY2.Minimum = 50
$c1.ChartAreas["MainArea"].AxisY2.Maximum = 100
$c1.ChartAreas["MainArea"].AxisY2.Interval = 10
$c1.ChartAreas["MainArea"].AxisY2.MajorGrid.Enabled = $false

$sPlan = New-Object System.Windows.Forms.DataVisualization.Charting.Series("Planned Tonnage")
$sPlan.ChartType = [System.Windows.Forms.DataVisualization.Charting.SeriesChartType]::Column
$sPlan.Color = [System.Drawing.Color]::FromArgb(148, 163, 184)

$sAct = New-Object System.Windows.Forms.DataVisualization.Charting.Series("Actual Tonnage")
$sAct.ChartType = [System.Windows.Forms.DataVisualization.Charting.SeriesChartType]::Column
$sAct.Color = [System.Drawing.Color]::FromArgb(37, 99, 235)

$sAtt = New-Object System.Windows.Forms.DataVisualization.Charting.Series("Attainment %")
$sAtt.ChartType = [System.Windows.Forms.DataVisualization.Charting.SeriesChartType]::Line
$sAtt.YAxisType = [System.Windows.Forms.DataVisualization.Charting.AxisType]::Secondary
$sAtt.Color = [System.Drawing.Color]::FromArgb(220, 38, 38)
$sAtt.BorderWidth = 3
$sAtt.MarkerStyle = [System.Windows.Forms.DataVisualization.Charting.MarkerStyle]::Circle
$sAtt.MarkerSize = 8
$sAtt.IsValueShownAsLabel = $true
$sAtt.LabelFormat = "{0:0.0}%"
$sAtt.Font = New-Object System.Drawing.Font("Segoe UI", 8.5, [System.Drawing.FontStyle]::Bold)

foreach ($m in $monthlyStats) {
    [void]$sPlan.Points.AddXY($m.MonthName, $m.Planned)
    [void]$sAct.Points.AddXY($m.MonthName, $m.Actual)
    [void]$sAtt.Points.AddXY($m.MonthName, $m.Attainment)
}
$c1.Series.Add($sPlan)
$c1.Series.Add($sAct)
$c1.Series.Add($sAtt)
$c1.SaveImage((Join-Path $imgDir "01_monthly_production_attainment.png"), [System.Windows.Forms.DataVisualization.Charting.ChartImageFormat]::Png)

# ---------------------------------------------------------
# Chart 2: Shift Performance (Attainment % & Downtime Hours)
# ---------------------------------------------------------
$c2 = New-BaseChart -TitleText "Shift-Wise Production Attainment % & Downtime Hours (Synthetic 2025 Data)" -Width 950 -Height 520
$c2.ChartAreas["MainArea"].AxisX.Title = "Shift"
$c2.ChartAreas["MainArea"].AxisY.Title = "Production Attainment (%)"
$c2.ChartAreas["MainArea"].AxisY.Minimum = 60
$c2.ChartAreas["MainArea"].AxisY.Maximum = 100
$c2.ChartAreas["MainArea"].AxisY2.Enabled = [System.Windows.Forms.DataVisualization.Charting.AxisEnabled]::True
$c2.ChartAreas["MainArea"].AxisY2.Title = "Total Downtime Hours"
$c2.ChartAreas["MainArea"].AxisY2.TitleFont = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
$c2.ChartAreas["MainArea"].AxisY2.LabelStyle.Font = New-Object System.Drawing.Font("Segoe UI", 10)
$c2.ChartAreas["MainArea"].AxisY2.MajorGrid.Enabled = $false

$sShAtt = New-Object System.Windows.Forms.DataVisualization.Charting.Series("Attainment %")
$sShAtt.ChartType = [System.Windows.Forms.DataVisualization.Charting.SeriesChartType]::Column
$sShAtt.Color = [System.Drawing.Color]::FromArgb(16, 185, 129)
$sShAtt.IsValueShownAsLabel = $true
$sShAtt.LabelFormat = "{0:0.0}%"
$sShAtt.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)

$sShDt = New-Object System.Windows.Forms.DataVisualization.Charting.Series("Downtime Hours")
$sShDt.ChartType = [System.Windows.Forms.DataVisualization.Charting.SeriesChartType]::Column
$sShDt.YAxisType = [System.Windows.Forms.DataVisualization.Charting.AxisType]::Secondary
$sShDt.Color = [System.Drawing.Color]::FromArgb(245, 158, 11)
$sShDt.IsValueShownAsLabel = $true
$sShDt.LabelFormat = "{0:N0} hrs"
$sShDt.Font = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)

foreach ($s in $shiftStats) {
    [void]$sShAtt.Points.AddXY($s.Shift, $s.Attainment)
    [void]$sShDt.Points.AddXY($s.Shift, $s.DowntimeHours)
}
$c2.Series.Add($sShAtt)
$c2.Series.Add($sShDt)
$c2.SaveImage((Join-Path $imgDir "02_shift_performance.png"), [System.Windows.Forms.DataVisualization.Charting.ChartImageFormat]::Png)

# ---------------------------------------------------------
# Chart 3: Downtime Hours by Cause Category
# ---------------------------------------------------------
$c3 = New-BaseChart -TitleText "Equipment Downtime Hours by Cause Category (Synthetic 2025 Data)" -Width 1050 -Height 540
$c3.Legends.Clear()
$c3.ChartAreas["MainArea"].AxisX.Interval = 1
$c3.ChartAreas["MainArea"].AxisX.MajorGrid.Enabled = $false
$c3.ChartAreas["MainArea"].AxisY.Title = "Total Downtime Hours"
$c3.ChartAreas["MainArea"].AxisY.Minimum = 0
$c3.ChartAreas["MainArea"].AxisY.Maximum = 1050
$c3.ChartAreas["MainArea"].AxisY.Interval = 200

$sCat = New-Object System.Windows.Forms.DataVisualization.Charting.Series("Downtime Hours")
$sCat.ChartType = [System.Windows.Forms.DataVisualization.Charting.SeriesChartType]::Bar
$sCat.IsValueShownAsLabel = $true
$sCat.Font = New-Object System.Drawing.Font("Segoe UI", 9.5, [System.Drawing.FontStyle]::Bold)

$palette = @(
    [System.Drawing.Color]::FromArgb(220, 38, 38),
    [System.Drawing.Color]::FromArgb(234, 88, 12),
    [System.Drawing.Color]::FromArgb(59, 130, 246),
    [System.Drawing.Color]::FromArgb(14, 165, 233),
    [System.Drawing.Color]::FromArgb(100, 116, 139)
)

$revCats = $dtCatStats | Sort-Object Hours
$idx = 0
foreach ($cat in $revCats) {
    $ptIdx = $sCat.Points.AddXY($cat.Category, $cat.Hours)
    $pt = $sCat.Points[$ptIdx]
    $pt.Label = "{0:N1} hrs ({1}%)" -f $cat.Hours, $cat.SharePct
    $pt.Color = $palette[($revCats.Count - 1 - $idx) % $palette.Count]
    $idx++
}
$c3.Series.Add($sCat)
$c3.SaveImage((Join-Path $imgDir "03_downtime_by_category.png"), [System.Windows.Forms.DataVisualization.Charting.ChartImageFormat]::Png)

# ---------------------------------------------------------
# Chart 4: Downtime Hours by Equipment Unit
# ---------------------------------------------------------
$c4 = New-BaseChart -TitleText "Total Downtime Hours by Equipment ID (Synthetic 2025 Data)" -Width 1050 -Height 540
$c4.Legends.Clear()
$c4.ChartAreas["MainArea"].AxisX.Title = "Equipment Unit"
$c4.ChartAreas["MainArea"].AxisX.Interval = 1
$c4.ChartAreas["MainArea"].AxisY.Title = "Downtime Hours"

$sEq = New-Object System.Windows.Forms.DataVisualization.Charting.Series("Downtime Hours")
$sEq.ChartType = [System.Windows.Forms.DataVisualization.Charting.SeriesChartType]::Column
$sEq.Color = [System.Drawing.Color]::FromArgb(79, 70, 229)
$sEq.IsValueShownAsLabel = $true
$sEq.LabelFormat = "{0:N1}h"
$sEq.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)

foreach ($eq in $dtEqStats) {
    [void]$sEq.Points.AddXY("$($eq.EquipmentId)`n($($eq.EquipmentType))", $eq.Hours)
}
$c4.Series.Add($sEq)
$c4.SaveImage((Join-Path $imgDir "04_downtime_by_equipment.png"), [System.Windows.Forms.DataVisualization.Charting.ChartImageFormat]::Png)

Write-Host "Charts generated in: $imgDir"
