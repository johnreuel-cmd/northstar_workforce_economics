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

**Recommended direction:** rather than splitting budget evenly, combine hiring and retention action in Engineering, clear requisition approvals in Product & Design and Sales & Client Success, run a Cebu-specific retention response in Operations & Delivery, and hold People & Finance. See [Recommendations](#4-recommendations).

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

- The attrition breach appears at every Engineering site: Cavite 15.8%, Cebu 8.2%, Metro Manila 7.9%, Remote 6.5%, against a 5.0% ceiling.
- Exposure is concentrated in a few roles: **5 of 32 roles generate 53% of the total.** *Senior Software Engineer* (₱8.3M) and *Cloud Infrastructure Engineer* (₱6.3M) alone are ₱14.6M (34%).
- Those two roles need opposite levers by site: hire in Metro Manila and Cebu, retain in Remote and Cavite.

![Workforce exposure breakdown showing Engineering carrying 57% of total cost across sites and top roles](documentation/images/finding_1.png)  
*Figure 1: Exposure concentration by department, site, and top cost-driving roles.*

*Drives recommendation P1.*

### Finding 2. Hiring: 60% of the seat shortage has no open requisition

- **35 of 58 seats short are uncovered.** They cluster in Product & Design (14: 8 Remote, 6 Metro Manila) and Sales & Client Success (12: 6 Cebu, 5 Metro Manila, 1 Remote).
- Execution is a second, smaller problem: of **48 active requisitions**, 17 (35.4%) are past SLA and 16 are escalated beyond 60 days (6 beyond 90). They burn **₱219.8K/week in direct cash cover**, plus a separately tracked ₱486.7K/week of notional opportunity risk.
- Several escalated backfills are stuck at *Offer Extended*, which points to closing friction (compensation, counter-offers, sign-off) rather than sourcing.
- The longest-open seat is `REQ-2026-0161` (Senior Product Manager, Metro Manila): **129 calendar days** (92 working days), costing ₱14,053/week in cash cover and ₱31,463/week in opportunity risk.

![Hiring backlog breakdown showing uncovered seats versus active requisitions past SLA](documentation/images/finding_2.png)  
*Figure 2: Intake gap (uncovered seats) and execution backlog (past-SLA and escalated requisitions).*

*Drives recommendations P2 and P4.*

### Finding 3. Retention: attrition is within ceiling company-wide, but not in Engineering or Cebu

- Company-wide regrettable attrition is **4.9% against a 5.1% weighted ceiling.** Engineering is over its ceiling (Finding 1), and **Operations & Delivery – Cebu is at 10.7% against 5.5%** (10 exits).
- **30% of regrettable exits (17 of 56) occur within the first year,** worth ₱5.3M, which points to an onboarding and role-expectation gap.
- Senior staff with 1–3 years of tenure are the costliest cohort (₱4.2M), followed by Senior 3+ years (₱2.6M).
- *Career Growth* and *Compensation* are the top two addressable exit drivers, ahead of *Manager/Leadership* and *Workload/Burnout*.

![Regrettable attrition rates by department and site against ceilings alongside tenure cohort exposure](documentation/images/finding_3.png)  
*Figure 3: Site-level attrition ceiling breaches and replacement exposure by tenure and exit driver.*

*Drives recommendations P1 and P3.*

---

## 4. Recommendations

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

## 6. Project Scope & Deliverables

| Item | Scope |
|---|---|
| **Business domain** | Workforce planning, talent acquisition, retention, and cost management |
| **Analysis period** | October 2025–September 2026 (trailing 12 closed months) |
| **Locations** | Metro Manila, Cebu, Cavite, and Remote |
| **Departments** | Engineering, Product & Design, Sales & Client Success, Operations & Delivery, People & Finance |
| **Reporting grain** | Department, role, site, requisition, tenure band, and reporting period |
| **Tools** | Python, SQL Server, Power BI Desktop, Power Query, DAX, PowerShell, PBIP/TMDL |
| **Deliverables** | Four-page Power BI report, reporting model, SQL transformations, synthetic-data scripts, and metric documentation |

---

# Technical Documentation

The sections below provide the implementation detail for BI developers and reviewers who want to inspect the model, calculations, engineering decisions, and reproduction workflow.

## 7. KPI Definitions & Decision Logic

The report's Definitions page is the in-product reference for the complete metric catalogue and business glossary. The following measures drive the main business decisions.

| KPI | Definition | Reporting use |
|---|---|---|
| **Total Exposure** | Vacancy Cash Cost + Retention Exposure over the trailing 12 closed months. Notional Opportunity Risk is excluded. | Executive-level exposure comparison |
| **Seats Short** | For each role and site: `MAX(0, approved plan − active headcount)`, then summed. Surpluses elsewhere do not offset shortages. | Workforce plan gap |
| **Uncovered Seats** | For each role and site: `MAX(0, seats short − active requisitions)`, then summed. Active requisitions are `Open` or `Offer Extended`. | Requisition intake gap |
| **Past SLA %** | Active requisitions open longer than the role-specific time-to-fill SLA divided by active requisitions. Cells with fewer than five requisitions are suppressed. | Recruiting execution and backlog health |
| **Escalated Seats** | Active requisitions open for more than 60 calendar days, excluding Support roles under the project rule. | Escalation watchlist |
| **Vacancy Cash Cost** | Sum of working days open multiplied by the role's daily cash-cover cost for active requisitions. Weekends and Philippine holidays are excluded under the project calendar. | Vacancy-related cash exposure |
| **Regrettable Rate** | Voluntary exits rated `Exceeds Expectations` divided by trailing 12-month average active headcount. | Retention threshold monitoring |
| **Retention Exposure** | Hard replacement cash plus ramp-up productivity loss for exits classified as both regrettable and addressable under the project rules. | Modeled preventable-turnover exposure |
| **Early-Tenure Exit Share** | Regrettable exits with less than one year of tenure divided by all regrettable exits. | Onboarding and early-tenure retention review |

### Decision rules

- **Hiring signal:** Seats short is at least 5.0%, or there are at least five active requisitions and at least 33% are past SLA.
- **Retention signal:** Regrettable attrition exceeds the department ceiling by at least 2.0 percentage points and there are at least five exits.
- **Verdict routing:** Both signals → `Both`; hiring only → `Hire`; retention only → `Retain`; neither → `Hold`.
- **Site-level routing:** A qualifying site hotspot can produce `Targeted retention`, so a localized problem does not automatically trigger department-wide intervention.

These thresholds are configurable governance assumptions for this case study. They are not statistically trained predictions or universal HR benchmarks.

### Interpretation and calculation notes

- **Different reporting windows:** Financial exposure uses trailing 12 closed months, while active requisition backlog measures use the latest weekly snapshot. They should not be compared as though they share the same time grain.
- **Direct cash vs. opportunity risk:** Vacancy cash cost and retention exposure are included in Total Exposure. Notional opportunity risk is shown separately and excluded from the headline total.
- **Addressability:** Retention exposure is limited to regrettable exits classified as addressable by the project rules; it is not the total cost of every employee separation.
- **Non-additive shortages:** Seats short are evaluated by role and site. A surplus in one role or site does not erase a shortage in another.

## 8. Data Architecture

### End-to-end data flow

```text
Python synthetic data generation
            |
            v
Operational-style source files (CSV)
            |
            v
SQL Server — WFE source schema
            |
            v
SQL transformations and curated Gold layer
            |
            v
RPT / reporting layer
            |
            v
Power BI semantic model (relationships + DAX measures)
            |
            v
Four-page Power BI report
```

The source layer represents operational-style data. The Gold layer prepares the data for analytical use, and the reporting layer provides structures consumed by the Power BI model. Separating source ingestion, transformation, and reporting concerns makes the pipeline easier to inspect and maintain.

### Gold-layer model

The documented Gold-layer design contains **17 core tables**:

| Table group | Count | Tables |
|---|---:|---|
| Fact tables | 5 | `fact_headcount_plan_monthly`, `fact_vacancy_weekly`, `fact_hiring`, `fact_employee_monthly`, `fact_separation` |
| Dimension tables | 9 | `dim_date`, `dim_department`, `dim_job_role`, `dim_location`, `dim_requisition`, `dim_recruiter`, `dim_manager_team`, `dim_tenure_band`, `dim_exit_reason` |
| Governance tables | 3 | `tbl_KPI_Definitions`, `tbl_Business_Terms`, `tbl_Verdict_Rules` |

A separate measure table organizes DAX measures and display folders in the semantic model. The documented relationship design uses **25 active, single-direction one-to-many relationships**.

![Gold-layer star schema](docs/images/erd_star_schema.png)

### Modeling considerations

- **Fact and dimension separation:** Facts store measurable events or periodic snapshots; dimensions provide descriptive context for filtering and grouping.
- **Explicit grain:** Headcount plan, vacancy, hiring, employee, and separation facts represent different business processes and time grains. They should not be combined without considering their grain.
- **Single-direction filtering:** The documented model uses single-direction relationships to make filter propagation predictable and reduce ambiguous paths.
- **Governance as model documentation:** KPI definitions, business terms, and verdict rules are represented in dedicated tables so report consumers can inspect the analytical rules.

## 9. Technical Implementation

### Python — synthetic data generation and validation

Python scripts generate synthetic operational-style input data for the Northstar scenario. Keeping generation separate from SQL transformations allows the data inputs to be recreated and the pipeline to be reviewed independently of the Power BI report.

### SQL Server — source, Gold, and reporting layers

SQL scripts create the database objects, load source CSV files, and transform the operational-style source data into curated and reporting structures. The intended separation is:

- **WFE/source:** operational-style input tables loaded from generated files.
- **Gold:** curated analytical tables organized around facts and dimensions.
- **RPT:** reporting structures prepared for the semantic model and Power BI consumption.

The SQL workflow should be run in dependency order. Key integrity, row counts, date coverage, and fact-to-dimension key coverage should be validated before relying on the report outputs.

### Power BI — semantic model and report

The Power BI project contains the report pages and semantic model. DAX measures centralize the business logic used by KPIs, decision rules, and report visuals. Power Query is available for data connection and shaping where required by the report design.

### PBIP/TMDL — version control

The project is organized in Power BI Project format. PBIP/TMDL files make report and semantic-model definitions more inspectable and suitable for source control than relying only on a packaged PBIX file. Reviewers should be able to inspect model metadata, relationships, and measures in the project folders.

### PowerShell — semantic-model maintenance utilities

PowerShell scripts support identifying unused measures and organizing or cleaning the semantic model. Any script that deletes or changes model objects should be reviewed against the target list and run on a backup or version-controlled copy first.

### Custom SVG indicators

DAX-generated SVG indicators are used for department verdicts and status communication. This provides scalable status visuals without depending on a third-party custom visual. The use of SVG should be documented alongside the measure that generates it and the visual's Image URL categorization.

## 10. Data Governance, Assumptions & Limitations

### Synthetic data and privacy-oriented reporting

- The project uses synthetic data and does not contain real employee records.
- Reporting rules suppress small groups, including average headcount below five and exit counts of one or two.
- Past-SLA percentages are also suppressed when fewer than five active requisitions are available.
- These rules demonstrate privacy-aware reporting design in a portfolio scenario. They are **not** a legal assessment, audit, or certification of compliance with the Philippine Data Privacy Act (RA 10173).

### Financial and analytical limitations

1. **Modeled estimates:** Replacement costs, cash-cover costs, and ramp-up productivity losses are based on project assumptions and synthetic inputs.
2. **Exposure is not savings:** The report identifies where modeled exposure is concentrated. It does not prove an intervention will prevent the full amount.
3. **No causal ROI claim:** The analysis does not establish that a retention initiative caused a reduction in attrition or generated a specific return.
4. **Thresholds are governance choices:** Department ceilings, SLA triggers, and verdict thresholds are configurable assumptions for this case study.
5. **Different time bases:** Financial exposure uses trailing 12 closed months, while active requisition backlog measures use the latest weekly snapshot.
6. **Synthetic scenario:** Findings are intended to demonstrate analytical methods and decision communication, not to represent actual labor-market benchmarks or an actual employer's workforce.

## 11. Repository Structure

The tree below is a proposed organization. Keep the paths and filenames in this README synchronized with the files actually committed to GitHub.

```text
northstar_workforce_economics/
├── README.md
├── data/
│   ├── source/                  # Synthetic operational input files, if distributed
│   ├── gold/                    # Curated Gold-layer extracts
│   └── rpt/                     # Reporting-layer extracts
├── docs/
│   ├── images/                  # Dashboard screenshots and ERD
│   ├── architecture/            # Source-to-reporting architecture diagrams
│   ├── dashboard_previews/      # PDF exports or other report previews
│   └── requirements/            # Business requirements, scope, and definitions
├── powerbi/
│   ├── *.pbip                   # Power BI Project entry point
│   ├── *.Report/                # Report pages, visuals, and theme
│   └── *.SemanticModel/         # Model metadata, relationships, and measures
├── scripts/
│   ├── python/                  # Synthetic data generation and validation
│   └── powershell/              # Measure inspection and maintenance utilities
└── sql/
    ├── database/                # Database and schema setup
    ├── wfe/                     # Operational source table creation and loading
    ├── gold/                    # Gold-layer DDL and transformations
    └── rpt/                     # Reporting-layer DDL and load scripts
```

## 12. Reproducing the Project

The exact script names, package versions, and local connection settings should match the repository. At a high level, the workflow is:

1. Clone the repository and review the project scope, requirements, and data definitions.
2. Install the required Python packages and generate the synthetic operational data using the scripts in `scripts/python/`.
3. Create the SQL Server database and load the operational tables into the `WFE` source schema using the scripts in `sql/`.
4. Run the SQL transformations in dependency order to build the Gold and reporting layers.
5. Open the `.pbip` project in Power BI Desktop and update the SQL Server connection for the local environment.
6. Refresh the model and validate row counts, key integrity, relationship coverage, date coverage, and KPI outputs against the documented definitions.

### Power BI access and refresh note

The supplied PBIX contains a reference to a remote Power BI artifact. A PBIX that depends on a Power BI Service semantic model may not refresh independently for a reviewer who does not have access to that model. For a reproducible GitHub portfolio, include the PBIP source and the required SQL and data-generation assets, and state any Power BI Service permissions needed to view the published report. Keep static screenshots or PDF previews in the repository so the project can still be assessed without Service access.

### Repository hygiene

Do not commit passwords, access tokens, personal data, private connection strings, or confidential organization data. Use parameterized or documented local connection settings, and provide synthetic data or generation scripts rather than real employee records.

---

*Built as an end-to-end Business Intelligence portfolio case study—from business framing and metric design to SQL transformation, dimensional modeling, DAX, and executive recommendations.*
