# Workforce Economics: Hiring & Retention Triage

**Northstar Digital Services | Power BI · SQL Server · Python · DAX**  
*A workforce investment analysis that brings vacancy costs and preventable replacement costs into one decision framework.*

![Power BI](https://img.shields.io/badge/Power%20BI-PBIP%20%2F%20TMDL-F2C811?style=flat-square&logo=powerbi&logoColor=black)
![SQL Server](https://img.shields.io/badge/SQL%20Server-Data%20Engineering-CC2927?style=flat-square&logo=microsoftsqlserver&logoColor=white)
![DAX](https://img.shields.io/badge/DAX-Semantic%20Model-1F3864?style=flat-square)
![Python](https://img.shields.io/badge/Python-Synthetic%20Data%20%26%20Validation-3776AB?style=flat-square&logo=python&logoColor=white)
![Data Model](https://img.shields.io/badge/Dimensional%20Model-16%20Core%20Tables-1F4E8C?style=flat-square)

> **Synthetic Data Notice:** Northstar Digital Services is a modeled enterprise dataset. No real employee or client records are used.

![Executive Summary Dashboard](documentation/dashboard_preview/p1_summary.png)

---

## Executive Summary

Northstar needs to decide where limited workforce investment will do the most good: hiring, retention, or both. Putting vacancy cash cost and preventable turnover cost on one ledger gives **₱42.7M of modeled exposure over the trailing 12 months (Oct 2025 – Sep 2026), up 34% year over year**: ₱23.3M in vacancy cash cost and ₱19.45M in retention exposure.

**What stands out**

- **Engineering carries ₱24.3M (57%)** and is the only department over both its hiring and retention thresholds.
- **35 of 58 seats short (60%) have no open requisition,** so the constraint is approval, not recruiting.
- **Company-wide attrition is within its ceiling (4.9% vs. 5.1%),** but Engineering and Operations & Delivery – Cebu are over theirs.

**Recommended direction:** rather than splitting budget evenly, combine hiring and retention action in Engineering, clear requisition approvals in Product & Design and Sales & Client Success, run a Cebu-specific retention response in Operations & Delivery, and hold People & Finance. See [Recommendations](recommendations).

> ₱42.7M is a modeled exposure, not guaranteed savings or recoverable cash. Notional opportunity risk is excluded from the headline.

---

## Business Context

Northstar is a Philippines-based digital services company with four sites (Metro Manila, Cebu, Cavite, Remote) and five departments (Engineering, Product & Design, Sales & Client Success, Operations & Delivery, People & Finance).

**The problem.** Recruiting backlogs and high-performer attrition are usually reviewed separately, so leaders cannot compare what each one costs or decide which to fund first.

**The question.**

> **Where is workforce inaction creating the most cost, and should each department hire faster, retain harder, do both, or hold?**

**Three supporting questions,** each answered in a finding below:

1. **Exposure:** Which departments, roles and sites carry the most cost? *(Finding 1)*
2. **Hiring:** Are seats unfilled because requisitions were never approved (intake gap) or because recruiting is slow (execution gap)? *(Finding 2)*
3. **Retention:** Where is high-performer attrition over its ceiling despite a healthy company average, and which cohorts drive the cost? *(Finding 3)*

**Users:** executive leadership and Finance (investment priorities), People Operations (retention), Talent Acquisition (requisition bottlenecks), and department heads (local action).

---

## Key Findings

Each department is scored against hiring and retention thresholds ([rules in section 7](#7-kpi-definitions--decision-logic)) and assigned one of five verdicts.

| Department | Verdict | Seats short | Past SLA | Regrettable rate vs. ceiling | Exposure |
| :--- | :---: | :---: | :---: | :---: | ---: |
| **Engineering** | `Both` | 3.8% | 37.0% | **8.3% vs. 5.0%** | **₱24.3M** |
| Sales & Client Success | `Hire` | 6.2% | 33.3% | 2.0% vs. 6.0% | ₱6.2M |
| Product & Design | `Hire` | 10.2% | 55.6% | 2.7% vs. 4.5% | ₱6.0M |
| Operations & Delivery | `Targeted retention` | 2.1% | n<5 | 5.9% vs. 5.5% | ₱4.2M |
| People & Finance | `Hold` | 0.0% | n<5 | 2.5% vs. 4.0% | ₱2.0M |

*`n<5`: suppressed because fewer than 5 active requisitions. `Targeted retention` means a single site, not the whole department, breaches its ceiling.*

### Finding 1. Exposure: Engineering carries 57% of the total and triggers both signals

- Exposure is concentrated in a few roles: **5 of 32 roles generate 53% of the total.** *Senior Software Engineer* (₱8.3M) and *Cloud Infrastructure Engineer* (₱6.3M) alone are ₱14.6M (34%).
- Those two roles need opposite levers by site: hire in Metro Manila and Cebu, retain in Remote and Cavite.
- The attrition breach appears at every Engineering site: Cavite 15.8%, Cebu 8.2%, Metro Manila 7.9%, Remote 6.5%, against a 5.0% ceiling.

![Top 5 roles by total exposure and cumulative share](documentation/images/finding1.png)  
*Figure 1: Top 5 roles by modeled exposure (₱M) and cumulative share across all 32 roles.*

*Drives recommendation P1.*

### Finding 2. Hiring: 60% of the seat shortage has no open requisition

- **35 of 58 seats short are uncovered.** They cluster in Product & Design (14: 8 Remote, 6 Metro Manila) and Sales & Client Success (12: 6 Cebu, 5 Metro Manila, 1 Remote).
- Execution is a second, smaller problem: of **48 active requisitions**, 17 (35.4%) are past SLA and 16 are escalated beyond 60 days (6 beyond 90). They burn **₱219.8K/week in direct cash cover**, plus a separately tracked ₱486.7K/week of notional opportunity risk.
- Several escalated backfills are stuck at *Offer Extended*, which points to closing friction (compensation, counter-offers, sign-off) rather than sourcing.
- The longest-open seat is `REQ-2026-0161` (Senior Product Manager, Metro Manila): **129 calendar days** (92 working days), costing ₱14,053/week in cash cover and ₱31,463/week in opportunity risk.

![Uncovered seats by department and site](documentation/images/finding2.png)  
*Figure 2: Uncovered seats by department and site (SLA aging and escalated requisitions appear on the Hiring page).*

*Drives recommendations P2 and P4.*

### Finding 3. Retention: attrition is within ceiling company-wide, but not in Engineering or Operations in Cebu

- Company-wide regrettable attrition is **4.9% against a 5.1% weighted ceiling.** Engineering is over its ceiling (Finding 1), and **Operations & Delivery – Cebu is at 10.7% against 5.5%** (10 exits).
- **30% of regrettable exits (17 of 56) occur within the first year,** worth ₱5.3M, which points to an onboarding and role-expectation gap.
- Senior staff with 1–3 years of tenure are the costliest cohort (₱4.2M), followed by Senior 3+ years (₱2.6M).
- *Career Growth* and *Compensation* are the top two addressable exit drivers, ahead of *Manager/Leadership* and *Workload/Burnout*.

![Trailing 12-month regrettable attrition rate vs ceiling by department](documentation/images/finding3.png)  
*Figure 3: Trailing 12-month regrettable attrition rate vs. department ceiling (tenure and exit drivers appear on the Retention page).*

*Drives recommendations P1 and P3.*

---

## Recommendations

| Priority | Target | Action | Basis | Track |
| :---: | :--- | :--- | :---: | :--- |
| **P1** | Engineering (Senior SWE, Cloud Infra Eng) | Fast-track closing on escalated *Offer Extended* backfills in Metro Manila and Cebu. Run stay interviews and market-equity / career-path reviews for Senior 1–3 yr staff in Remote and Cavite. | Findings 1, 3 | Regrettable rate vs. 5.0% ceiling; requisition aging |
| **P2** | Product & Design; Sales & CS | Clear approval bottlenecks for the 26 uncovered seats (74% of the company total). Escalate `REQ-2026-0161`. | Finding 2 | Uncovered seats; Past SLA %; approval lead time |
| **P3** | Operations & Delivery – Cebu | Site-specific retention response: manager coaching, career-path review, first-year onboarding audit. | Finding 3 | Cebu regrettable rate vs. 5.5%; early-tenure exits |
| **P4** | Escalated *Offer Extended* requisitions | Audit compensation bands, counter-offer turnaround and hiring-manager sign-off delays. | Finding 2 | Time in offer stage; requisitions over 60/90 days |
| **P5** | People & Finance | Monitor monthly; redirect recruiting capacity to P1–P3. | Triage table | Seats short %; regrettable rate vs. ceiling |

*The ₱14.6M tied to the top two Engineering roles is the exposure attached to those roles, not a forecast of savings. Real impact would need to be measured against an agreed baseline.*

---

## 5. Dashboard Walkthrough

| Page | Business purpose | Main elements |
|---|---|---|
| **Summary** | Executive triage and investment prioritization | Headline KPIs, department verdicts, exposure concentration, cost trend, priority roles and action table |
| **Hiring** | Diagnose the source and age of the recruiting backlog | Uncovered seats, requisition aging, past-SLA indicators, escalated requisition watchlist |
| **Retention** | Identify attrition hotspots and cost drivers | Regrettable attrition vs. department ceiling, tenure-by-grade exposure, exit reasons, site hotspots |
| **Definitions** | Make measures and decisions interpretable | KPI definitions, business terms, verdict thresholds, privacy-oriented suppression rules, limitations |

### Report previews

<details>
<summary><strong>View all report pages</strong></summary>

#### Summary — Executive workforce triage

![Summary page](documentation/dashboard_preview/p1_summary.png)

#### Hiring — Intake gaps and requisition escalation

![Hiring page](documentation/dashboard_preview/p2_hiring.png)

#### Retention — Attrition thresholds and cohort exposure

![Retention page](documentation/dashboard_preview/p3_retention.png)

#### Definitions — Metric governance and decision rules

![Definitions page](documentation/dashboard_preview/p4_definitions.png)

</details>

---

# Technical Documentation

The sections below document the deliverables, data architecture, modeling tradeoffs, governance rules, and local reproduction steps for BI engineers and technical reviewers.

## 6. Project Deliverables & Stack

| Deliverable | Location in Repo | What It Demonstrates |
| :--- | :--- | :--- |
| **4-Page Power BI Project** | `powerbi/` | PBIP/TMDL source control, 9-table RPT star schema, 77 DAX measures, native SVG pills |
| **SQL Server Warehouse Scripts** | `sql/` | Layered `Gold (16 tables) → RPT (9 tables)` DDL, bulk loading, and reporting transformations |
| **Synthetic Data & Validation** | `scripts/python/` | Reproducible Gold-layer dataset generation (up to 58,680 rows) and 10 data-quality gates (`G1`–`G10`) |
| **Model Hygiene Utilities** | `scripts/powershell/` | Automated unused-measure detection and display-folder organization across TMDL files |
| **Architecture & Requirements** | `documentation/` | Gold/RPT ERDs, data-flow & mapping specs, business requirements, KPI catalogue, and static page previews |

**Tech stack by responsibility**

- **Python:** Generates the 16 synthetic Gold-layer HRIS/ATS CSVs with realistic hiring, tenure, and attrition distributions, then runs automated quality gates (`G1`–`G10`) and ledger reconciliation.
- **SQL Server:** Bulk-loads the 16 curated dimensional (`Gold`) tables and transforms them into the lean 9-table reporting (`RPT`) layer.
- **Power BI (PBIP/TMDL) & DAX:** Hosts the semantic model (14 single-direction relationships, 77 measures organized into 12 display folders in `MeasuresTable`), dynamic SVG status pills, and 4-page executive report.
- **PowerShell:** Audits and removes unused DAX measures across TMDL files to keep the semantic model lean.

---

## 7. Architecture & How It Was Built

### End-to-end data flow

```text
Python (16 synthetic Gold CSVs + G1–G10 validation gates)
        │
        ▼
SQL Server Gold layer (bulk load: 16 dimensional tables)
        │
        ▼
SQL transformations  →  RPT layer (9 core reporting tables)
        │
        ▼
Power BI semantic model (14 M:1 relationships + 77 DAX measures)  →  4-page report
```

### Layer responsibilities

- **Gold (16 tables — CSVs & SQL Server):** Full synthetic warehouse generated by Python and bulk-loaded into SQL Server (`fact_employee_monthly` holds 58,680 rows across 60 closed month-ends), including operational tables intentionally held back from the executive report (`fact_hiring`, manager team, performance rating, employment type, and scenario tables).
- **Reporting (`RPT`, 9 core tables):** SQL-transformed, presentation-ready star schema that prunes unused Gold tables and strips payroll/personal-data columns so Power BI ingests only what the triage report requires.
- **Semantic Model & Report:** 14 active, single-direction many-to-one relationships, 3 disconnected Definitions tables (`tbl_KPI_Definitions`, `tbl_Business_Terms`, `tbl_Verdict_Rules`), and `MeasuresTable` (77 measures in 12 display folders).

### RPT semantic model

| Table group | Count | Tables |
| :--- | :---: | :--- |
| **Fact tables** | 4 | `fact_employee_monthly`, `fact_headcount_plan_monthly`, `fact_separation`, `fact_vacancy_weekly` |
| **Dimension tables** | 4 | `dim_date`, `dim_role`, `dim_site`, `dim_tenure_band` |
| **Configuration** | 1 | `cfg_threshold` *(disconnected threshold lookup table)* |
| **In-report governance** | 3 | `tbl_KPI_Definitions`, `tbl_Business_Terms`, `tbl_Verdict_Rules` *(disconnected Definitions page tables)* |

![RPT Star Schema](documentation/architecture/erd_rpt_star_schema.png)

> For full table grains, Gold-to-RPT pruning rules, and `G1`–`G10` validation details, see [`documentation/architecture/gold_to_rpt_mapping.md`](documentation/architecture/gold_to_rpt_mapping.md) and [`documentation/architecture/data_flow.md`](documentation/architecture/data_flow.md).

---

## 8. Key Engineering & Modeling Decisions

| Decision | Reasoning |
| :--- | :--- |
| **Pruned Gold (16) → RPT (9) semantic layer** | Keeps unused tables (`fact_hiring`, manager team, scenario tables) and sensitive salary columns in Gold so Power BI stays fast, lean, and free of personal data. |
| **Cash and opportunity risk on separate ledgers** | Headline exposure counts direct cash only. Notional opportunity risk appears on the escalation watchlist, so the total is never inflated by estimates. |
| **Shortages computed per role × site with `MAX(0, plan − active)`** | Evaluated at the `dim_role × dim_site` grain before summing so a headcount surplus in one site or role cannot mask a shortage in another. |
| **14 single-direction `M:1` relationships only** | Guarantees predictable filter propagation across 4 multi-grain fact tables (vacancy and plan facts intentionally omit tenure links) with zero bi-directional ambiguity. |
| **Two explicit time bases** | Financial exposure uses a trailing 12-month closed flow (`Oct 2025 – Sep 2026`); active backlog metrics use the latest closed Friday snapshot. Both are explicitly labeled. |
| **Table-driven thresholds & governance** | Verdict triggers live in `cfg_threshold` and in-report documentation lives in `tbl_KPI_Definitions`, `tbl_Business_Terms`, and `tbl_Verdict_Rules` so rules can be updated without rebuilding visuals. |
| **Small-cell suppression built into DAX** | Slices with average headcount `< 5` or `1–2` exits are masked (`*` in matrix; `—` for true zero), while unguarded `(Financial)` measures keep roll-ups and rankings tied to enterprise totals. |
| **PBIP / TMDL + native DAX SVG pills** | Makes model metadata and DAX readable/diff-able in Git while rendering crisp verdict badges with zero third-party custom visual dependencies. |

### Code under the hood

*(Replace the sample snippets below with your exact production DAX and SQL reconciliation query before committing.)*

<details>
<summary><strong>DAX — Non-additive role × site shortage calculation (<code>Uncovered Seats</code>)</strong></summary>

Evaluating shortages at the `dim_role × dim_site` grain prevents a headcount surplus in one location from cancelling out an unfilled seat in another:

```dax
Uncovered Seats =
SUMX(
    CROSSJOIN(
        VALUES(dim_role[role_key]),
        VALUES(dim_site[site_key])
    ),
    VAR _SeatsShort = MAX(0, [Approved Plan Headcount] - [Active Headcount])
    VAR _ActiveReqs = [Active Requisitions]
    RETURN
        MAX(0, _SeatsShort - _ActiveReqs)
)
```

</details>

<details>
<summary><strong>SQL — Trailing 12-month exposure ledger tie-out (<code>RPT</code> layer)</strong></summary>

Before refreshing Power BI, a SQL validation check confirms that trailing 12-month vacancy cash cost and addressable retention exposure tie directly to the headline `₱42.7M` ledger:

```sql
SELECT
    'Vacancy Cash Cost (T12M)'      AS metric_name,
    SUM(weekly_vacancy_cash_cost_php) AS amount_php
FROM rpt.fact_vacancy_weekly
WHERE week_end_date BETWEEN '2025-10-01' AND '2026-09-30'

UNION ALL

SELECT
    'Retention Exposure (T12M)' AS metric_name,
    SUM(replacement_cash_cost_php + replacement_ramp_up_cost_php) AS amount_php
FROM rpt.fact_separation
WHERE exit_date BETWEEN '2025-10-01' AND '2026-09-30'
  AND is_regrettable_flag = 1
  AND is_addressable_flag = 1;
```

</details>

---

## 9. KPI Definitions, Verdict Engine & Governance

The full 13-KPI catalogue, measure formulas, and known configuration gaps are documented in [`documentation/requirements/kpi_definitions.md`](documentation/requirements/kpi_definitions.md) and displayed in-product on **Page 4 (Definitions)**.

<details>
<summary><strong>View core decision KPI formulas</strong></summary>

| KPI | Definition |
| :--- | :--- |
| **Total Exposure** | Vacancy Cash Cost + Retention Exposure, trailing 12 closed months. Opportunity risk excluded. |
| **Seats Short** | Per role × site: `MAX(0, approved plan − active headcount)`, summed at latest closed month-end. |
| **Uncovered Seats** | Per role × site: `MAX(0, seats short − active requisitions)`, summed. Active = `Open` or `Offer Extended`. |
| **Past SLA %** | Active requisitions open longer than the role's time-to-fill SLA ÷ active requisitions (latest closed Friday). |
| **Escalated Seats** | Active requisitions open more than 60 calendar days (non-Support roles). |
| **Vacancy Cash Cost** | Σ (working days open × daily cash-cover cost) for active requisitions. Excludes weekends and PH holidays. |
| **Regrettable Rate** | Voluntary exits rated *Exceeds Expectations* ÷ 12-month average active headcount. |
| **Retention Exposure** | Replacement cash + ramp-up productivity loss for exits that are both regrettable and addressable. |
| **Early-Tenure Exit Share** | Regrettable exits under 1 year of tenure ÷ all regrettable exits. |

</details>

### Verdict engine

- **Hiring signal:** Seats short `≥ 5.0%`, **or** (`≥ 5` active requisitions **and** `≥ 33%` past SLA).
- **Retention signal:** Regrettable rate `≥ 2.0 pp` above the department ceiling **and** `≥ 5` exits.
- **Routing:** Both → `Both` · Hiring only → `Hire` · Retention only → `Retain` · Neither → `Hold`.
- **Site hotspot:** A qualifying site (gap `≥ 2.0 pp`, `≥ 5` exits, `≥ 50%` of the department's exits) triggers `Targeted retention`, so a localized issue does not force department-wide spend.

### Assumptions, privacy & limitations

- **Synthetic data:** No real employee or client records. Findings demonstrate analytical method, not live labor-market benchmarks.
- **Modeled estimates:** Replacement cost, cash-cover cost, and ramp-up productivity loss rest on documented project assumptions.
- **Exposure is not savings:** The report identifies where cost is concentrated; it makes no causal ROI claim that retention spend prevents 100% of exposure.
- **Configurable thresholds:** Department ceilings, SLA cutoffs, and verdict triggers live in `cfg_threshold` as governance choices, not statistically trained parameters.
- **Different time bases:** Trailing 12-month financial flows and latest closed Friday backlog snapshots are distinct grains and should not be compared directly.
- **Privacy-aware aggregation:** Exit counts of 1–2 are masked (`*`), groups under 5 average headcount are suppressed, breaching sites under 5 exits flag `(n<5)`, and reporting stops at the role × site grain to prevent individual re-identification.

---

## 10. Repository Structure

*(Sync filenames below to match your final committed directory tree.)*

```text
northstar_workforce_economics/
├── README.md
├── data/
│   ├── gold/                           # Python-generated Gold-layer CSVs (16 tables)
│   └── rpt/                            # Reporting-layer extracts (9 tables)
├── documentation/
│   ├── architecture/                   # data_flow.md, gold_to_rpt_mapping.md, Gold & RPT ERDs
│   ├── dashboard_preview/              # Static PNG/PDF exports of all four pages
│   ├── images/                         # Finding charts embedded in README.md
│   └── requirements/                   # business_requirements.md, kpi_definitions.md, project_scope.md
├── powerbi/
│   ├── hiring_and_retention_triage.pbip
│   ├── hiring_and_retention_triage.Report/
│   └── hiring_and_retention_triage.SemanticModel/
├── scripts/
│   ├── python/                         # Synthetic data generation and G1–G10 validation tests
│   └── powershell/                     # Unused-measure cleanup and display-folder scripts
└── sql/
    ├── 01_create_database.sql
    ├── 02_create_gold_tables.sql
    ├── 03_bulk_load_gold.sql
    └── 04_load_gold_to_rpt.sql
```

---

## 11. Reproducing the Project

### Prerequisites

- **Python 3.10+** (`pandas`, `numpy`) — only required if regenerating the synthetic Gold CSVs.
- **SQL Server** (LocalDB, Express, or Developer Edition) + SSMS / Azure Data Studio.
- **Power BI Desktop** (latest release with PBIP/TMDL support).

### Local setup (4 steps)

1. **Generate data (optional):** Run the scripts in `scripts/python/` to regenerate the 16 Gold CSVs and run gates `G1`–`G10`, or use the pre-generated files in `data/gold/`.
2. **Build the SQL Server database:** Execute `sql/01_create_database.sql` through `sql/04_load_gold_to_rpt.sql` in numbered order. Update the local CSV file path inside `03_bulk_load_gold.sql` to match your machine.
3. **Open and refresh the Power BI project:** Open `powerbi/hiring_and_retention_triage.pbip` in Power BI Desktop, point the SQL Server connection to your local instance, and click **Refresh**.
4. **Verify deterministic outputs & tie tests (`T1`, `T2`):** After refresh, confirm your Summary page matches these checkpoints:
   - **Total Exposure (T12M):** `₱42.7M` (`+34%` vs. prior 12M)
   - **Seats Short / Uncovered:** `58` total / `35` uncovered
   - **Active Requisitions / Escalated:** `48` active / `16` escalated (`>60d`)
   - **Regrettable Attrition Rate:** `4.9%` vs. `5.1%` ceiling

**No Power BI Desktop or SQL Server?** Full static previews of all four pages are available in `documentation/dashboard_preview/`, and all SQL transformations, requirements specs, and TMDL model definitions can be read directly in GitHub.

---

## 12. Extending This Dataset (What Else You Can Build)

Because the 16-table Gold warehouse retains operational tables intentionally excluded from the 9-table RPT triage model, this repository supports several ready-to-build extensions:

- **Recruiter & Stage Funnel Analytics (`fact_hiring`):** Bring `fact_hiring` into a dedicated Recruiting Operations model to analyze stage-by-stage conversion rates, offer-acceptance friction, and hiring source effectiveness.
- **Manager-Level Attrition & Performance Diagnostics:** Surface the Gold manager-team, performance-rating, and employment-type dimensions (with small-cell suppression) to test whether regrettable exits cluster under specific leadership pods or employment types.
- **What-If Budget & Scenario Simulator:** Bring the Gold scenario table and unused `cfg_threshold` break-even parameters (`breakeven_budget_default_m`, `breakeven_budget_max_m`) into Power BI to model sensitivity ranges for SLA reduction or attrition ceiling shifts.
- **Survival & Early-Tenure Risk Modeling (Python):** Fit Kaplan-Meier survival curves or a Cox risk model on `fact_employee_monthly` (58,680 rows) and `fact_separation` to flag high-risk cohorts before the 1-year onboarding cliff.
- **Modern Lakehouse Migration:** Port the `Gold → RPT` SQL scripts and `G1`–`G10` quality gates into **Microsoft Fabric** (OneLake + Direct Lake semantic model) or **dbt** tests in CI.

---

*Built as an end-to-end Business Intelligence portfolio case study—from business framing and metric design to SQL transformation, dimensional modeling, DAX, and executive recommendations.*
