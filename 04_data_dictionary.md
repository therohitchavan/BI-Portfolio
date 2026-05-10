# Chimes Analytics Suite — Data Dictionary & Workflow Documentation

**Version:** 1.0 | **Author:** BI Portfolio Demo | **Updated:** 2025

---

## 1. Data Sources

| Source System | Description | Refresh Cadence | Owner |
|---|---|---|---|
| EHR (Electronic Health Record) | Client demographics, diagnoses, admissions | Nightly | Clinical Ops |
| Billing Platform | Claims, payments, payer adjudication | Daily | Finance |
| Incident Reporting System | Events, severity, resolution tracking | Real-time | Compliance |
| Outcome Assessment Tool | Domain scoring, progress tracking | Quarterly | Clinical |
| Staff Scheduling System | Sessions, hours, assignments | Daily | HR/Operations |

---

## 2. Table Definitions

### `clients`
Tracks every individual enrolled or previously enrolled in a Chimes program.

| Column | Type | Description | Values / Notes |
|---|---|---|---|
| `client_id` | INT PK | Unique client identifier | Auto-generated |
| `program_id` | INT FK | Linked program | References `programs.program_id` |
| `admission_date` | DATE | Date of enrollment | Required |
| `discharge_date` | DATE | Date of exit | NULL if still active |
| `age_group` | VARCHAR | Broad age classification | `youth`, `adult`, `senior` |
| `primary_diagnosis` | VARCHAR | Primary clinical diagnosis | Allow NULL — flag as data quality issue |
| `funding_source` | VARCHAR | Payer category | `medicaid`, `state_grant`, `private` |
| `status` | VARCHAR | Current enrollment status | `active`, `discharged`, `on_leave` |

### `programs`
Each distinct service line or physical location Chimes operates.

| Column | Type | Description |
|---|---|---|
| `program_id` | INT PK | Unique program identifier |
| `program_name` | VARCHAR | Human-readable name |
| `program_type` | VARCHAR | Service category: `residential`, `vocational`, `behavioral`, `educational` |
| `region` | VARCHAR | Geographic area (county or city) |
| `active` | BOOLEAN | Whether program is currently operating |
| `start_date` | DATE | Program launch date |

### `billing`
Monthly billing records per client per payer.

| Column | Type | Description | Notes |
|---|---|---|---|
| `billing_id` | INT PK | Unique billing record | |
| `client_id` | INT FK | Linked client | |
| `service_month` | DATE | First day of billing month | e.g. `2025-03-01` |
| `billed_amount` | DECIMAL | Total amount billed to payer | |
| `collected_amount` | DECIMAL | Amount actually received | Should not exceed `billed_amount` |
| `payer` | VARCHAR | Payer category | Mirrors `funding_source` |
| `claim_status` | VARCHAR | Current claim state | `paid`, `pending`, `denied`, `adjusted` |

### `outcomes`
Quarterly assessment scores across four wellness domains.

| Column | Description | Scale |
|---|---|---|
| `score` | Domain performance score | 0–100 (higher is better) |
| `domain` | Area of assessment | `independence`, `communication`, `employment`, `social` |

### `incidents`
Reportable events requiring documentation and resolution tracking.

| Column | Description |
|---|---|
| `severity` | `low` / `medium` / `high` / `critical` |
| `resolved` | Boolean — resolution status |
| `resolution_days` | Days to close; NULL if unresolved |

---

## 3. Key Business Rules

1. **Active client definition:** `status = 'active'` AND `discharge_date IS NULL`.
2. **Billable hours:** `service_events.billable = TRUE` only.
3. **Collection rate:** `SUM(collected_amount) / SUM(billed_amount) * 100`. Target ≥ 90%.
4. **Data quality threshold:** Any column with >5% null rate triggers a data steward review.
5. **Incident SLA:** High/critical incidents must be resolved within 30 days. Unresolved after 30 days escalates to compliance officer.
6. **Outcome scoring cycle:** Assessments are conducted quarterly. Missing quarterly scores for active clients flag as incomplete.

---

## 4. Operational Workflow

```
EHR / Source Systems
        │
        ▼
  Nightly ETL Job (SQL + Python)
        │
        ├── Data Quality Checks (04 anomaly detection)
        │         └── Alerts → Data Steward
        │
        ├── Data Warehouse (star schema)
        │
        └── BI Layer (dashboards, reports)
                  ├── Executive Dashboard (daily)
                  ├── Clinical Outcomes Report (quarterly)
                  ├── Billing Leakage Report (monthly)
                  └── Incident Tracker (real-time)
```

---

## 5. End-User Guide

### Who uses which report?

| Role | Report | Frequency |
|---|---|---|
| CEO / COO | Executive KPI Dashboard | Daily |
| CFO / Finance | Billing Leakage & Collection Rate | Monthly |
| Clinical Director | Outcome Trends by Domain | Quarterly |
| Compliance Officer | Incident Tracker | Weekly |
| Program Managers | Program-Level Client Summary | Weekly |

### Common Questions

**Q: Why is my client count different from last week?**
A: Client count reflects `status = 'active'` as of the report date. Discharges and new admissions update nightly.

**Q: What does "collection rate" mean?**
A: The percentage of billed revenue actually received from payers. A rate below 85% should trigger a billing review.

**Q: How do I flag a data error?**
A: Use the "Flag Issue" button on any dashboard tile, or email the BI team directly. Issues are triaged within 48 hours.

