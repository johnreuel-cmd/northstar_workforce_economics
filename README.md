# Workforce Economics: Hiring & Retention Triage

**Northstar Digital Services | Power BI · SQL Server · Python · DAX**  
*A workforce investment analysis that brings vacancy costs and preventable replacement costs into one decision framework.*

![Power BI](https://img.shields.io/badge/Power%20BI-PBIP%20%2F%20TMDL-F2C811?style=flat-square&logo=powerbi&logoColor=black)
![SQL Server](https://img.shields.io/badge/SQL%20Server-Data%20Engineering-CC2927?style=flat-square&logo=microsoftsqlserver&logoColor=white)
![DAX](https://img.shields.io/badge/DAX-Semantic%20Model-1F3864?style=flat-square)
![Python](https://img.shields.io/badge/Python-Synthetic%20Data%20%26%20Validation-3776AB?style=flat-square&logo=python&logoColor=white)
![Data Model](https://img.shields.io/badge/Dimensional%20Model-16%20Gold%20%E2%86%92%209%20RPT-1F4E8C?style=flat-square)

> **Synthetic Data Notice:** Northstar Digital Services is a modeled enterprise dataset. No real employee or client records are used.

![Executive Summary Dashboard](documentation/dashboard_preview/p1_summary.png)

---

## Executive Summary

Northstar needs to decide where limited workforce investment will do the most good: hiring, retention, or both. Putting vacancy cash cost and preventable turnover cost on one ledger gives **₱42.7M of modeled exposure over the trailing 12 months (Oct 2025 – Sep 2026), up 34% year over year**: ₱23.3M in vacancy cash cost and ₱19.45M in retention exposure.

**What stands out**

- **Engineering carries ₱24.3M (57%)** and is the only department over both its hiring and retention thresholds.
- **35 of 58 seats short (60%) have no open requisition,** so the constraint is approval, not recruiting.
- **Company-wide attrition is within its ceiling (4.9% vs. 5.1%),** but Engineering and Operations & Delivery – Cebu are over theirs.

**Recommended direction:** rather than splitting budget evenly, combine hiring and retention action in Engineering, clear requisition approvals in Product & Design and Sales & Client Success, run a Cebu-specific retention response in Operations & Delivery, and hold People & Finance. See [Recommendations](#recommendations).

> ₱42.7M is a modeled exposure, not guaranteed savings or recoverable cash. Notional opportunity risk is excluded from the headline.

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

## Key Findings

Each department is scored against hiring and retention thresholds ([verdict rules](documentation/requirements/kpi_definitions.md#5-verdict-rules)) and assigned one of five verdicts.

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

## Recommendations

| Priority | Target | Action | Basis | Track |
| :---: | :--- | :--- | :---: | :--- |
| **P1** | Engineering (Senior SWE, Cloud Infra Eng) | Fast-track closing on escalated *Offer Extended* backfills in Metro Manila and Cebu. Run stay interviews and market-equity / career-path reviews for Senior 1–3 yr staff in Remote and Cavite. | Findings 1, 3 | Regrettable rate vs. 5.0% ceiling; requisition aging |
| **P2** | Product & Design; Sales & CS | Clear approval bottlenecks for the 26 uncovered seats (74% of the company total). Escalate `REQ-2026-0161`. | Finding 2 | Uncovered seats; Past SLA %; approval lead time |
| **P3** | Operations & Delivery – Cebu | Site-specific retention response: manager coaching, career-path review, first-year onboarding audit. | Finding 3 | Cebu regrettable rate vs. 5.5%; early-tenure exits |
| **P4** | Escalated *Offer Extended* requisitions | Audit compensation bands, counter-offer turnaround and hiring-manager sign-off delays. | Finding 2 | Time in offer stage; requisitions over 60/90 days |
| **P5** | People & Finance | Monitor monthly; redirect recruiting capacity to P1–P3. | Triage table | Seats short %; regrettable rate vs. ceiling |

*The ₱14.6M tied to the top two Engineering roles is the exposure attached to those roles, not a forecast of savings. Real impact would need to be measured against an agreed baseline.*

## Dashboard Walkthrough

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

Overview of the data pipeline, modeling tradeoffs, governance rules, and local setup. Detailed specs, DDL, and model definitions are linked directly in the repository below.

## Architecture & Data Pipeline

```text
Python (scripts/python/)         → Generates & checks 16 synthetic Gold CSVs
        │
        ▼
SQL Server: [gold] (sql/01–03)   → 16 dimensional tables (5 facts, 11 dims; up to 58,680 rows)
        │
        ▼
SQL Server: [rpt]  (sql/04–05)   → 9 reporting tables (4 facts, 4 dims, 1 config) + G1–G10 validation
        │
        ▼
Power BI PBIP/TMDL (powerbi/)    → 14 M:1 relationships, 82 DAX measures, 4-page report
```

- **Gold → RPT pruning:** SQL transforms the 16-table warehouse into a lean 9-table star schema by flattening `dim_department` into `dim_role`, folding `dim_requisition` attributes into `fact_vacancy_weekly`, stripping salary/personal-data columns, and holding back non-triage tables (`fact_hiring`, manager team, performance rating, employment type, and scenario assumptions).
- **Semantic model:** Built in PBIP/TMDL with 14 active single-direction `M:1` relationships, `MeasuresTable` (82 measures across 12 display folders), 3 disconnected Definitions tables, and 1 helper table for the Retention bullet chart.

![RPT Star Schema](documentation/architecture/rpt_erd.png)

**Deep dives:** [Architecture Overview](documentation/architecture/architecture_overview.png) · [Data Flow & Pipeline](documentation/architecture/data_flow.md) · [Gold-to-RPT Mapping & Corrections](documentation/architecture/gold_to_rpt_mapping.md) · [Gold ERD](documentation/architecture/gold_erd.png)

---

## Key Engineering & Modeling Decisions

| Decision | Why It Matters | Where to Inspect |
| :--- | :--- | :--- |
| **Separate `[gold]` (16) and `[rpt]` (9) layers** | Keeps sensitive payroll fields and unused operational tables out of Power BI so the semantic model stays fast and privacy-safe. | [`04_load_gold_to_rpt.sql`](sql/04_load_gold_to_rpt.sql) |
| **Cash and opportunity risk on separate ledgers** | Headline exposure counts direct cash only; notional margin appears separately on the escalation watchlist so totals are never inflated. | [`kpi_definitions.md`](documentation/requirements/kpi_definitions.md) |
| **Non-additive shortages at `role × site` grain** | `Seats Short` and `Uncovered Seats` evaluate `MAX(0, ...)` per `dim_role × dim_site` before summing, preventing a surplus in one location from masking a shortage in another. | [`powerbi/`](powerbi/) |
| **14 single-direction `M:1` relationships only** | Guarantees predictable filter propagation across 4 multi-grain fact tables (vacancy and plan facts intentionally omit tenure links) with zero bi-directional ambiguity. | [`rpt_erd.png`](documentation/architecture/rpt_erd.png) |
| **Two explicit time bases** | Financial exposure uses a locked trailing 12-month closed window (`Oct 2025 – Sep 2026`); active backlog metrics read the latest closed Friday snapshot. | [`data_flow.md`](documentation/architecture/data_flow.md) |
| **Table-driven thresholds & in-report governance** | Decision triggers live in `rpt.cfg_threshold` and metric definitions live in model tables rendered on Page 4, keeping business rules auditable. | [`business_requirements.md`](documentation/requirements/business_requirements.md) |
| **Privacy-aware DAX suppression + PBIP/TMDL** | Small slices (`<5` avg. headcount or `1–2` exits) mask in visuals (`*`) while unguarded financial measures preserve exact roll-ups; native DAX SVG pills eliminate custom-visual dependencies. | [`kpi_definitions.md`](documentation/requirements/kpi_definitions.md#7-privacy-guards) |

---

## Governance, Validation & Scope

- **Verdict engine:** Departments trigger a **Hiring signal** (`≥5.0%` seats short, or `≥5` active reqs with `≥33%` past SLA) and/or a **Retention signal** (`≥+2.0pp` above ceiling with `≥5` exits), routing to `Both`, `Hire`, `Retain`, `Targeted retention` (single-site hotspot `≥50%` of dept exits), or `Hold`.
- **Automated quality gates (`G1`–`G10`):** [`sql/05_validate_rpt.sql`](sql/05_validate_rpt.sql) verifies key integrity, month-over-month headcount flow identity, exit linkage, cost integrity and reconciliation, flag logic, calendar rules, plan grid completeness, status coherence, and zero personal/salary columns in `[rpt]`.
- **Key boundaries:** Data is 100% synthetic; modeled exposure is not a causal ROI or guaranteed-savings claim; reporting stops at the `role × site` grain.

**Deep dives:** [KPI Definitions & Known Config Gaps](documentation/requirements/kpi_definitions.md) · [Business Requirements & Tie Tests](documentation/requirements/business_requirements.md) · [Project Scope & Limitations](documentation/requirements/project_scope.md) · [SQL Validation Suite (`G1`–`G10`)](sql/05_validate_rpt.sql)

---

## Repository Structure

```text
northstar_workforce_economics/
├── README.md
├── data/
│   ├── gold/                                      # 16 synthetic Gold-layer CSVs
│   └── rpt/                                       # Optional 9-table RPT CSV extracts
├── documentation/
│   ├── architecture/                              # architecture_overview.png, data_flow.md, gold_to_rpt_mapping.md, gold_erd.png, rpt_erd.png
│   ├── dashboard_preview/                         # Static PNG & PDF exports of all 4 report pages
│   ├── images/                                    # Finding charts embedded in README.md
│   └── requirements/                              # business_requirements.md, kpi_definitions.md, project_scope.md
├── powerbi/
│   ├── hiring_and_retention_triage.pbip           # Power BI project entry point
│   ├── hiring_and_retention_triage.Report/        # 4-page PBIR report definition
│   └── hiring_and_retention_triage.SemanticModel/ # TMDL tables, relationships & 82 DAX measures
├── scripts/
│   ├── python/                                    # Synthetic Gold CSV generator & integrity checks
│   └── powershell/                                # TMDL model-hygiene & display-folder utilities
└── sql/
    ├── 01_create_database.sql                     # Creates NorthstarWorkforce DB, [gold], and [rpt] schemas
    ├── 02_create_gold_tables.sql                  # Creates 16 [gold] tables with PKs and 31 FKs
    ├── 03_bulk_load_gold.sql                      # Bulk-loads Gold CSVs in FK dependency order
    ├── 04_load_gold_to_rpt.sql                    # Transforms [gold] → 9-table [rpt] star schema
    └── 05_validate_rpt.sql                        # Runs G1–G10 post-load validation audit
```

---

## Reproducing Locally

**Prerequisites:** SQL Server 2017+ (LocalDB, Express, or Developer) + SSMS / Azure Data Studio, Power BI Desktop (PBIP/TMDL enabled), and optionally Python 3.10+ (`pandas`, `numpy`) if regenerating CSVs.

1. **Generate Gold CSVs (optional):** Run the scripts in [`scripts/python/`](scripts/python/), or use the pre-generated files in [`data/gold/`](data/gold/).
2. **Create database & Gold schema:** Run [`sql/01_create_database.sql`](sql/01_create_database.sql) and [`sql/02_create_gold_tables.sql`](sql/02_create_gold_tables.sql).
3. **Load Gold & build RPT:** Set `@DataDir` in [`sql/03_bulk_load_gold.sql`](sql/03_bulk_load_gold.sql) to your local `data/gold/` path, execute it, then run [`sql/04_load_gold_to_rpt.sql`](sql/04_load_gold_to_rpt.sql).
4. **Validate `[rpt]`:** Run [`sql/05_validate_rpt.sql`](sql/05_validate_rpt.sql) and confirm all 10 gates (`G1`–`G10`) return `PASS`.
5. **Refresh Power BI & verify checkpoints:** Open [`powerbi/hiring_and_retention_triage.pbip`](powerbi/hiring_and_retention_triage.pbip), point the SQL Server source to your local instance, refresh, and confirm Summary ties out to:
   - **Total Exposure (T12M):** `₱42.7M` (`+34%` YoY)
   - **Seats Short / Uncovered:** `58` total / `35` uncovered
   - **Active Requisitions / Escalated:** `48` active / `16` escalated (`>60d`)
   - **Regrettable Attrition Rate:** `4.9%` vs. `5.1%` weighted ceiling

> **No Power BI Desktop or SQL Server?** View static exports of all four pages in [`documentation/dashboard_preview/`](documentation/dashboard_preview/), or read the SQL and TMDL files directly on GitHub.

---

## Extending This Dataset

Because `[gold]` retains operational tables excluded from `[rpt]` (see [what `rpt` cannot answer](documentation/architecture/gold_to_rpt_mapping.md#6-what-rpt-cannot-answer)), the repo supports natural follow-on builds:

- **Recruiting Funnel Analytics:** Model `gold.fact_hiring` to analyze time-to-fill actuals, offer-acceptance friction, and channel cost.
- **Manager & Performance Diagnostics:** Expose `dim_manager_team`, `dim_performance_rating`, and `dim_employment_type` (with suppression) to isolate team-level attrition pockets.
- **Budget & Scenario Simulation:** Wire `gold.dim_scenario_assumptions` and the reserved `cfg_threshold` break-even parameters into a Power BI what-if page.
- **Lakehouse / CI Port:** Migrate `sql/04`–`05` and the `G1`–`G10` checks into **Microsoft Fabric** (OneLake + Direct Lake) or **dbt** tests.

*Built as an end-to-end Business Intelligence portfolio case study—from executive framing and metric governance to SQL engineering, dimensional modeling, and DAX.*
