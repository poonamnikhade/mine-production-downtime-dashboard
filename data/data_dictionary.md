# Data Dictionary (Synthetic Sample Dataset)

> **Disclaimer:** Both CSV datasets in `data/raw/` contain **100% synthetic sample data** generated deterministically by [`scripts/generate_synthetic_data.ps1`](../scripts/generate_synthetic_data.ps1) for academic and portfolio demonstration. No real mining plant or company data (including Lloyds Metals) is used.

---

## 1. `data/raw/production_records.csv`

* **Grain:** One record per `(record_date, section, shift)`
* **Row Count:** `3,285` records (`365 days × 3 sections × 3 shifts`, covering `2025-01-01` to `2025-12-31`)

| Column Name | Data Type (MySQL) | Example Value | Description |
| :--- | :--- | :--- | :--- |
| `record_id` | `INT` (PK) | `1` | Unique sequential identifier for each production record (`1`–`3285`). |
| `record_date` | `DATE` | `2025-01-01` | Calendar date of the production shift (`YYYY-MM-DD`). |
| `month_num` | `TINYINT` | `1` | Numeric month (`1` = Jan through `12` = Dec). |
| `month_name` | `VARCHAR(10)` | `Jan` | Three-letter month abbreviation (`Jan`–`Dec`). |
| `section` | `VARCHAR(30)` | `Pit North` | Mine operational section (`Pit North`, `Pit South`, `Crushing & Haulage`). |
| `shift` | `VARCHAR(10)` | `Shift A` | Work shift (`Shift A`, `Shift B`, `Shift C`). |
| `equipment_id` | `VARCHAR(15)` | `EQ-EXC-01` | Primary assigned equipment unit ID for that shift log. |
| `planned_tonnage` | `DECIMAL(10,2)` | `532.45` | Target production volume in metric tonnes (MT) for the shift. |
| `actual_tonnage` | `DECIMAL(10,2)` | `475.18` | Actual produced volume in metric tonnes (MT) for the shift. |
| `operating_hours` | `DECIMAL(5,2)` | `7.12` | Productive equipment operating hours recorded within the 8-hour shift. |

---

## 2. `data/raw/equipment_downtime.csv`

* **Grain:** One record per logged equipment downtime event
* **Row Count:** `956` events across `2025-01-01` to `2025-12-31`

| Column Name | Data Type (MySQL) | Example Value | Description |
| :--- | :--- | :--- | :--- |
| `downtime_id` | `INT` (PK) | `1` | Unique sequential identifier for each downtime event (`1`–`956`). |
| `event_date` | `DATE` | `2025-01-01` | Date when the downtime event occurred (`YYYY-MM-DD`). |
| `month_num` | `TINYINT` | `1` | Numeric month (`1`–`12`). |
| `month_name` | `VARCHAR(10)` | `Jan` | Three-letter month abbreviation (`Jan`–`Dec`). |
| `section` | `VARCHAR(30)` | `Pit North` | Mine section where the equipment operates. |
| `shift` | `VARCHAR(10)` | `Shift C` | Shift during which the downtime event was recorded. |
| `equipment_id` | `VARCHAR(15)` | `EQ-DMP-01` | Unique identifier of the affected equipment unit. |
| `equipment_type` | `VARCHAR(30)` | `Dump Truck` | Equipment category (`Excavator`, `Dump Truck`, `Wheel Loader`, `Primary Crusher`, `Belt Conveyor`). |
| `downtime_category` | `VARCHAR(30)` | `Mechanical Breakdown` | High-level cause group (`Mechanical Breakdown`, `Power Failure`, `Scheduled Maintenance`, `Weather Delay`, `Operational Delay`). |
| `downtime_reason` | `VARCHAR(60)` | `Hydraulic Hose Rupture` | Specific operational or technical reason for the stoppage. |
| `downtime_hours` | `DECIMAL(6,2)` | `3.45` | Duration of the downtime event in hours (`0.50`–`8.00`). |
| `is_unplanned` | `TINYINT(1)` | `1` | Binary indicator (`1` = unplanned downtime, `0` = scheduled maintenance). |

---

## 3. Equipment Reference Mapping

Nine synthetic equipment units are distributed evenly across the three mine sections:

| Equipment ID | Equipment Type | Assigned Section |
| :--- | :--- | :--- |
| `EQ-EXC-01` | Excavator | `Pit North` |
| `EQ-DMP-01` | Dump Truck | `Pit North` |
| `EQ-LDR-01` | Wheel Loader | `Pit North` |
| `EQ-EXC-02` | Excavator | `Pit South` |
| `EQ-DMP-02` | Dump Truck | `Pit South` |
| `EQ-LDR-02` | Wheel Loader | `Pit South` |
| `EQ-CRH-01` | Primary Crusher | `Crushing & Haulage` |
| `EQ-CNV-01` | Belt Conveyor | `Crushing & Haulage` |
| `EQ-DMP-03` | Dump Truck | `Crushing & Haulage` |

