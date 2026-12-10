# Building the Interactive Power BI Dashboard

This guide explains how to build an interactive **Mine Production & Equipment Downtime Analytics** report in **Microsoft Power BI Desktop** using either the MySQL database (`mine_analytics_db`) or the raw CSV files in [`../data/raw/`](../data/raw/).

> **Note:** No pre-built `.pbix` file is committed in this repository; follow the steps below in Power BI Desktop to build `powerbi/mine_analytics_dashboard.pbix`.

---

## Step 1: Connect Data Source

### Option A: Connect to MySQL (Recommended for Full Stack Setup)
1. Ensure you have run [`../sql/01_schema.sql`](../sql/01_schema.sql) and loaded both CSVs via [`../sql/02_load_data.sql`](../sql/02_load_data.sql).
2. Open **Power BI Desktop → Get Data → Database → MySQL database**.
3. Enter Server: `localhost` and Database: `mine_analytics_db`.
4. Select both `production_records` and `equipment_downtime`, then click **Transform Data** to open Power Query.

### Option B: Connect Directly to CSV Files (Fastest)
1. Open **Power BI Desktop → Get Data → Text/CSV**.
2. Import [`../data/raw/production_records.csv`](../data/raw/production_records.csv) and [`../data/raw/equipment_downtime.csv`](../data/raw/equipment_downtime.csv).
3. Click **Transform Data** to verify column data types (`record_date`/`event_date` as Date, `month_num` as Whole Number, tonnages and hours as Decimal Number).

---

## Step 2: Build a Clean Star Schema (Important for Slicers!)
Because `production_records` and `equipment_downtime` are two separate fact tables, linking them directly creates a many-to-many relationship. Instead, create small shared dimension tables in Power BI (**Modeling → New Table** in DAX):

```dax
Dim_Month =
DISTINCT(
    SELECTCOLUMNS(
        production_records,
        "month_num", production_records[month_num],
        "month_name", production_records[month_name]
    )
)
```

```dax
Dim_Section =
DISTINCT(SELECTCOLUMNS(production_records, "section", production_records[section]))
```

```dax
Dim_Shift =
DISTINCT(SELECTCOLUMNS(production_records, "shift", production_records[shift]))
```

```dax
Dim_Equipment =
DISTINCT(
    SELECTCOLUMNS(
        equipment_downtime,
        "equipment_id", equipment_downtime[equipment_id],
        "equipment_type", equipment_downtime[equipment_type],
        "section", equipment_downtime[section]
    )
)
```

* In `Dim_Month`, select `month_name` → **Column tools → Sort by column → `month_num`** so months display in `Jan`–`Dec` order instead of alphabetical order.
* In **Model View**, connect `Dim_Month[month_num]`, `Dim_Section[section]`, `Dim_Shift[shift]`, and `Dim_Equipment[equipment_id]` as **1-to-many (`1:*`)** single-direction relationships to both `production_records` and `equipment_downtime`.
  *(Note: Since `Dim_Section` already filters both fact tables by section, avoid creating an active relationship on `Dim_Equipment[section]`—keep the relationship on `equipment_id` only.)*

---

## Step 3: Create DAX Measures
Create a blank table (**Enter Data** → name it `_Measures`) and add these measures:

```dax
Total Planned Tonnage = SUM(production_records[planned_tonnage])

Total Actual Tonnage = SUM(production_records[actual_tonnage])

Tonnage Shortfall = [Total Planned Tonnage] - [Total Actual Tonnage]

Production Attainment % =
DIVIDE([Total Actual Tonnage], [Total Planned Tonnage], 0)

Total Downtime Hours = SUM(equipment_downtime[downtime_hours])

Total Downtime Events = COUNTROWS(equipment_downtime)

Unplanned Downtime Hours =
CALCULATE(
    [Total Downtime Hours],
    equipment_downtime[is_unplanned] = 1
)

Unplanned Downtime Share % =
DIVIDE([Unplanned Downtime Hours], [Total Downtime Hours], 0)

Mechanical Breakdown Share % =
DIVIDE(
    CALCULATE(
        [Total Downtime Hours],
        equipment_downtime[downtime_category] = "Mechanical Breakdown"
    ),
    [Total Downtime Hours],
    0
)
```

Format all percentage measures (`Production Attainment %`, `Unplanned Downtime Share %`, `Mechanical Breakdown Share %`) as **Percentage** with 2 decimal places.

---

## Step 4: Design the Interactive Report Canvas

### 1. Slicers (Top or Left Panel)
Use fields from your **Dimension tables** so every chart updates simultaneously:
* **Month** (`Dim_Month[month_name]`) — Dropdown or horizontal tile slicer
* **Section** (`Dim_Section[section]`) — Vertical list / tile slicer
* **Equipment** (`Dim_Equipment[equipment_id]`) — Dropdown slicer
* **Shift** (`Dim_Shift[shift]`) — Horizontal tile slicer

### 2. KPI Cards (Top Row — 4 Cards)
1. **Production Attainment %** (`81.59%` unfiltered)
2. **Total Actual Tonnage** (`1.43M MT` / `1,428,983 MT` unfiltered)
3. **Total Downtime Hours** (`2,748.38 hrs` across `956` events unfiltered)
4. **Unplanned Downtime Share %** (`83.80%` unfiltered)

### 3. Main Visuals
1. **Line and Clustered Column Chart — Monthly Plan vs Actual & Attainment %**
   * X-axis: `Dim_Month[month_name]`
   * Column Y-axis: `Total Planned Tonnage`, `Total Actual Tonnage`
   * Line Y-axis: `Production Attainment %`
2. **Clustered Column Chart — Shift Performance**
   * X-axis: `Dim_Shift[shift]`
   * Y-axis: `Production Attainment %` (with `Total Downtime Hours` in Tooltips or secondary axis)
3. **Clustered Bar Chart — Downtime Hours by Cause Category**
   * Y-axis: `equipment_downtime[downtime_category]`
   * X-axis: `Total Downtime Hours` (sorted descending)
4. **Clustered Bar/Column Chart — Downtime Hours by Equipment**
   * Axis: `Dim_Equipment[equipment_id]`
   * Value: `Total Downtime Hours`
   * Legend or Tooltip: `Dim_Equipment[equipment_type]`
5. **Matrix / Drill-Down Table (Optional Page 2 or Bottom Panel)**
   * Rows: `equipment_downtime[downtime_category]` → `equipment_downtime[downtime_reason]`
   * Values: `Total Downtime Events`, `Total Downtime Hours`, `Unplanned Downtime Share %`

---

## Verification Checklist
With all slicers cleared, your Power BI KPI cards should match the exact figures computed from the synthetic dataset:
* `Production Attainment %`: **81.59%**
* `Total Planned Tonnage`: **1,751,440.19 MT**
* `Total Actual Tonnage`: **1,428,982.93 MT**
* `Total Downtime Hours`: **2,748.38 hrs** (`956` events)
* `Shift A` / `Shift B` / `Shift C` Attainment: **86.17%** / **82.88%** / **75.72%**
* `Jul–Sep` Monsoon Quarter Attainment: **68.67%** vs **85.95%** in non-monsoon months

