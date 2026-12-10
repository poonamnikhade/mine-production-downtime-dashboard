# Mine Production & Equipment Downtime Analytics Dashboard

> **Academic Portfolio Project | 100% Synthetic Sample Data**
> This repository uses **clearly labelled synthetic sample data only**—no real plant, company, or Lloyds Metals data is included. All findings reported below are calculated directly from the generated CSV datasets in [`data/raw/`](data/raw/).

---

## 1. Project Goal & Problem Statement

In many industrial operations, shift production logs and equipment downtime logs are maintained as separate records. Without combining them, operations and maintenance teams struggle to quickly answer:
1. How much of the **planned tonnage** is actually being produced?
2. **When** (which months) and in **which shifts/sections** does production fall behind target?
3. Which **downtime causes** and **equipment units** account for the most lost hours?

This project builds a beginner-friendly analytics workflow using **MySQL**, **Microsoft Excel**, and **Power BI** to integrate both datasets, track plan-vs-actual attainment, and identify high-impact downtime categories.

---

## 2. Tools & Technologies

| Layer | Tool / Technology | Purpose in Project |
| :--- | :--- | :--- |
| **Synthetic Data & Verification** | PowerShell + .NET `DataVisualization` | Deterministic synthetic dataset generation (`3,285` production rows, `956` downtime events), exact metric computation, and summary chart PNG generation. |
| **Database & Querying** | MySQL 8.0 (`sql/`) | Relational schema creation, CSV bulk/wizard loading, and 8 analytical SQL queries (`GROUP BY`, subqueries, `CASE`, aggregate functions). |
| **Spreadsheet Dashboard** | Microsoft Excel (`excel/`) | Step-by-step instructions for formula-driven (`SUMIFS`, `COUNTIF`) summary tables, PivotTables, Slicers, and KPI cards. |
| **Interactive BI** | Microsoft Power BI (`powerbi/`) | Step-by-step instructions for Star Schema data modeling, DAX measures, KPI cards, and cross-filtered slicers (`Month`, `Section`, `Equipment`, `Shift`). |

---

## 3. Repository Structure

```text
├── README.md                                  # Project overview, setup steps, and verified findings
├── .gitignore                                 # Ignores OS/temp files and local BI/Excel lock files
├── data/
│   ├── data_dictionary.md                     # Column definitions, types, and equipment mapping
│   └── raw/
│       ├── production_records.csv             # 3,285 synthetic shift-section production logs (2025)
│       └── equipment_downtime.csv             # 956 synthetic equipment downtime events (2025)
├── sql/
│   ├── 01_schema.sql                          # MySQL database, tables, constraints, and indexes
│   ├── 02_load_data.sql                       # Bulk load & MySQL Workbench import instructions
│   └── 03_analysis_queries.sql                # 8 analytical queries (GROUP BY, subqueries, aggregates)
├── excel/
│   └── README_excel_dashboard.md              # Guide to build the formula-driven Excel dashboard
├── powerbi/
│   └── README_powerbi_dashboard.md            # Guide to build the Star Schema & Power BI dashboard
├── docs/
│   └── interview_prep_guide.md                # Beginner-friendly walkthrough & interview Q&A
├── scripts/
│   ├── generate_synthetic_data.ps1            # Reproducible synthetic CSV generator (seed: 202501)
│   └── compute_metrics_and_charts.ps1         # Computes exact CSV metrics & exports PNG charts
└── images/
    ├── 01_monthly_production_attainment.png   # Chart generated from CSVs via script
    ├── 02_shift_performance.png               # Chart generated from CSVs via script
    ├── 03_downtime_by_category.png            # Chart generated from CSVs via script
    └── 04_downtime_by_equipment.png           # Chart generated from CSVs via script
```

---

## 4. Key Findings (Computed Directly from the Synthetic Dataset)

All figures below were computed by [`scripts/compute_metrics_and_charts.ps1`](scripts/compute_metrics_and_charts.ps1) directly from `data/raw/production_records.csv` and `data/raw/equipment_downtime.csv`:

### Overall KPI Summary
* **Production Records Analyzed:** `3,285` (`365 days × 3 sections × 3 shifts` across `2025`)
* **Total Planned vs. Actual Tonnage:** `1,751,440.19 MT` planned vs. `1,428,982.93 MT` actual (**shortfall of `322,457.26 MT`**)
* **Overall Production Attainment:** **`81.59%`**
* **Total Operating Hours:** `20,857.66 hrs`
* **Total Downtime:** **`2,748.38 hrs`** across **`956` events**
* **Unplanned vs. Scheduled Downtime:** `2,303.17 hrs` (**`83.80%`**) unplanned vs. `445.21 hrs` (**`16.20%`**) scheduled maintenance

### 1. Monthly & Seasonal Performance
* Production attainment stayed between **`82.06%` and `87.26%`** outside the monsoon quarter (`85.95%` combined across Oct–Jun).
* During **July–September (Monsoon Quarter)**, attainment dropped to **`68.67%`**, with **August** recording the lowest attainment (**`67.96%`**) and highest downtime (**`310.59 hrs`**).

![Monthly Planned vs Actual Tonnage & Attainment %](images/01_monthly_production_attainment.png)

### 2. Shift-Wise Performance
| Shift | Planned (MT) | Actual (MT) | Attainment % | Downtime Events | Downtime Hours |
| :--- | ---: | ---: | ---: | ---: | ---: |
| **Shift A** | 583,637.38 | 502,928.54 | **86.17%** | 245 | 685.44 |
| **Shift B** | 584,246.58 | 484,207.13 | **82.88%** | 312 | 905.74 |
| **Shift C** | 583,556.23 | 441,847.26 | **75.72%** | 399 | 1,157.20 |

![Shift-Wise Production Attainment % & Downtime Hours](images/02_shift_performance.png)

### 3. Downtime Breakdown by Cause & Equipment
| Downtime Category | Events | Total Hours | Share of Total % | Avg Hours / Event |
| :--- | ---: | ---: | ---: | ---: |
| **Mechanical Breakdown** | 261 | 887.72 | **32.30%** | 3.40 |
| **Power Failure** | 216 | 680.29 | **24.75%** | 3.15 |
| **Weather Delay** | 203 | 604.79 | **22.01%** | 2.98 |
| **Scheduled Maintenance** | 187 | 445.21 | **16.20%** | 2.38 |
| **Operational Delay** | 89 | 130.37 | **4.74%** | 1.46 |

* **Top 2 Causes Combined:** `Mechanical Breakdown` (`32.30%`) and `Power Failure` (`24.75%`) account for **`57.05%`** (`1,568.01 hrs`) of all downtime hours.
* **Top Specific Reasons:** `Engine Overheating` (`262.44 hrs`, `74` events), `Gearbox Bearing Failure` (`222.17 hrs`, `66` events), and `Lightning Safety Halt` (`213.36 hrs`, `68` events).
* **Equipment Fleet Hotspots:** Fleet average downtime is **`305.38 hrs` per unit** across 9 units. Five units exceeded the fleet average, led by `EQ-DMP-01` (`Dump Truck`, `Pit North`, **`372.15 hrs`**, `13.54%`) and `EQ-CNV-01` (`Belt Conveyor`, `Crushing & Haulage`, **`341.20 hrs`**, `12.41%`).

![Equipment Downtime Hours by Cause Category](images/03_downtime_by_category.png)
![Total Downtime Hours by Equipment ID](images/04_downtime_by_equipment.png)

*(Note: The four PNG charts above were generated programmatically from the CSVs using `scripts/compute_metrics_and_charts.ps1`, not exported from Excel or Power BI.)*

---

## 5. How to Set Up & Run This Project

### Step 1: Clone / Download & Verify Synthetic Data
The synthetic CSV files are already present in [`data/raw/`](data/raw/). To regenerate them or verify all metrics and charts on Windows PowerShell:
```powershell
powershell -ExecutionPolicy Bypass -File "scripts/generate_synthetic_data.ps1"
powershell -ExecutionPolicy Bypass -File "scripts/compute_metrics_and_charts.ps1"
```

### Step 2: Set Up MySQL Database & Run the 8 Queries
1. Open **MySQL Workbench** (or the `mysql` CLI).
2. Execute [`sql/01_schema.sql`](sql/01_schema.sql) to create `mine_analytics_db`, `production_records`, and `equipment_downtime`.
3. Load the CSV files following [`sql/02_load_data.sql`](sql/02_load_data.sql) (either via MySQL Workbench's *Table Data Import Wizard* or `LOAD DATA LOCAL INFILE`).
4. Run [`sql/03_analysis_queries.sql`](sql/03_analysis_queries.sql) to reproduce all KPIs, monthly/seasonal comparisons, shift gaps, downtime cause shares, and above-average equipment downtime queries.

### Step 3: Build the Excel Dashboard
Follow the step-by-step instructions in [`excel/README_excel_dashboard.md`](excel/README_excel_dashboard.md) to build the formula-driven workbook (`SUMIFS`, `COUNTIF`, PivotTables, Slicers, and KPI cards).

### Step 4: Build the Power BI Dashboard
Follow the step-by-step instructions in [`powerbi/README_powerbi_dashboard.md`](powerbi/README_powerbi_dashboard.md) to connect to MySQL or CSV, set up the Star Schema dimension tables, add the DAX measures, and configure slicers for `Month`, `Section`, `Equipment`, and `Shift`.

---

## 6. Dashboard Features (Covered in Build Guides)
* **At-a-Glance KPI Cards:** Production Attainment %, Total Planned vs. Actual Tonnage, Total Downtime Hours, and Unplanned Downtime Share %.
* **Monthly & Seasonal Trend Visuals:** Dual-axis comparison of tonnage volume and attainment percentage across `Jan`–`Dec`.
* **Shift & Section Comparisons:** Side-by-side attainment and downtime tracking across `Shift A`, `Shift B`, `Shift C`, and all three sections.
* **Interactive Filtering:** Slicers for `Month`, `Section`, `Equipment`, and `Shift` connected cleanly via shared dimension tables (Power BI) or Report Connections (Excel).

---

## 7. Recommendations (Based on Observed Patterns)
1. **Prioritize Preventive Maintenance on High-Downtime Units:** Focus condition monitoring and scheduled servicing on `EQ-DMP-01` (`372.15 hrs`), `EQ-CNV-01` (`341.20 hrs`), and `EQ-CRH-01` (`329.71 hrs`), targeting thermal/lubrication checks to reduce `Engine Overheating` and `Gearbox Bearing Failure`.
2. **Strengthen Power Backup & Electrical Protection:** Since `Power Failure` accounts for `24.75%` (`680.29 hrs`) of downtime, evaluate backup power switching and feeder cable inspections to minimize unplanned electrical trips.
3. **Pre-Monsoon Preparedness & Shift C Audit:** Review drainage/weather contingency plans ahead of `Jul–Sep` (`68.67%` attainment) and audit operational/maintenance support during `Shift C` (`75.72%` attainment, `1,157.20 hrs` downtime).

---

## 8. Limitations & Analytical Caveats
* **Synthetic Sample Data:** The dataset is artificially generated for academic demonstration; findings illustrate the analytical methodology rather than real plant performance.
* **Correlation vs. Causation:** The lower attainment in `Jul–Sep` (`68.67%`) and in `Shift C` (`75.72%`) is an observed pattern in the sample data. Underlying operational causes (e.g., staffing differences, night-shift visibility, or equipment age) are not recorded in the tables and cannot be claimed as proven causes.
* **No Forecasting or Live Feeds:** This project focuses on historical descriptive analytics over a static 12-month sample without real-time streaming or predictive modeling.

