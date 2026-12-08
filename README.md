# Northstar Digital Services — Workforce Economics: Hiring & Retention Triage

> **Unifying vacancy cash burn and preventable replacement cost on one ledger to prioritize workforce spend.**

![Power BI](https://img.shields.io/badge/Power%20BI-PBIP%20%2F%20TMDL-F2C811?style=flat-square&logo=powerbi&logoColor=black)
![DAX](https://img.shields.io/badge/DAX-Semantic%20Model-1F3864?style=flat-square)
![Data Model](https://img.shields.io/badge/Star%20Schema-17%20Tables%20%7C%2025%20Relationships-1F4E8C?style=flat-square)
![ETL](https://img.shields.io/badge/ETL-Python%20%26%20SQL-5B6675?style=flat-square)
![Governance](https://img.shields.io/badge/Privacy-RA%2010173%20(n%3C5)-C2410C?style=flat-square)

![Summary Page Preview](docs/images/01_summary_page.png)

---

## Executive Summary

Over the trailing 12 closed months (**Oct 2025 – Sep 2026**), Northstar Digital Services incurred **₱42.7M in direct workforce exposure** (+34% YoY vs. ₱31.8M prior 12M; running at **₱3.6M/month** vs. ₱2.6M prior year):

* **₱23.30M in Vacancy Cash Cost** across **58 seats short** (4.7% of approved plan), with **35 seats (60.3%) lacking an active requisition** and **16 escalated seats** open beyond 60 calendar days (burning **₱219.8K/week** in direct cash cover plus **₱486.7K/week** in separate notional opportunity risk).
* **₱19.45M in Retention Exposure** (₱9.6M hard replacement cash + ₱9.9M ramp-up productivity loss) from **51 addressable regrettable exits** (out of 56 total high-performer voluntary exits; **₱381K** avg. replacement cost per exit).
* **Extreme concentration:** **Engineering accounts for 56.9% (₱24.3M)** of company-wide exposure and is the only department triggering **Both** hiring and retention breaches. Company-wide, **14 of 32 roles carry 80% of total exposure**, led by *Senior Software Engineer* (₱8.3M) and *Cloud Infrastructure Engineer* (₱6.3M).
* **Executive verdict:** Do not split budget evenly across departments. Deploy dual hiring + retention intervention in **Engineering**, clear requisition intake and SLA bottlenecks in **Product & Design** and **Sales & Client Success**, execute site-targeted retention in **Operations & Delivery – Cebu**, and **Hold** in **People & Finance**.

---

## Client Background & Decision Context

**Northstar Digital Services** is a Philippines-based digital services organization operating across four delivery sites (**Metro Manila, Cebu, Cavite, and Remote**) and five core departments (*Engineering, Product & Design, Sales & Client Success, Operations & Delivery,* and *People & Finance*).

### The Executive Problem

HR and Finance tracked recruiting backlogs and high-performer attrition in separate silos—headcount variance on one spreadsheet, turnover rates on another—making it impossible for leadership to answer a single capital-allocation question:

> **Where is inaction costing us the most cash right now, and should each team hire faster, retain harder, do both, or hold?**

### Three Pillar Questions Answered

1. **Triage & Concentration (Summary):** Where is our ₱42.7M workforce exposure concentrated by department, role, and site, and which lever (`Both`, `Hire`, `Retain`, `Targeted retention`, `Hold`) moves the needle first?
2. **Hiring Bottlenecks (Hiring):** Are our 58 unfilled seats caused by missing requisition approvals (intake gap) or slow recruiting execution (SLA & escalation backlog)?
3. **Preventable Turnover (Retention):** Where is high-performer attrition breaching department ceilings despite a healthy company-wide average, and which tenure bands, sites, and addressable exit drivers account for the ₱19.45M cost?

*(A fourth **Definitions** page serves as an audited governance layer documenting every formula, business term, verdict threshold, and privacy rule.)*

---

## Dashboard Walkthrough

| Page | Purpose | Key Visuals |
| :--- | :--- | :--- |
| **1. Summary** | Executive triage & capital allocation | 5 headline KPIs, rule-based `Verdict by department` table with SVG pills & exposure bars, 12M cost trajectory vs. prior-year avg, 80% Pareto role breakdown, `Where to act first` cohort action table |
| **2. Hiring** | Intake vs. velocity diagnostics | `Uncovered seats` Department × Site matrix, `Open requisitions age` (Backfill vs. Growth), `Escalated seat watchlist` (`>60` calendar days) with weekly cash burn vs. opportunity risk |
| **3. Retention** | Hotspot & cost-driver diagnosis | 12M regrettable rate vs. ceiling & prior year, `Tenure × Grade` retention exposure heatmap, addressable vs. non-addressable exit reasons, `Site hotspots` table |
| **4. Definitions** | Governance & single source of truth | 14 standardized KPI definitions, business terms glossary, rule-based verdict thresholds, RA 10173 privacy guards & methodological limits |

<details>
<summary><strong>Click to view Hiring, Retention, and Definitions page previews</strong></summary>

#### Hiring — Intake Gaps & Escalation Watchlist
![Hiring Page Preview](docs/images/02_hiring_page.png)

#### Retention — Ceiling Breaches, Tenure × Grade Heatmap & Site Hotspots
![Retention Page Preview](docs/images/03_retention_page.png)

#### Definitions — Metric Governance, Verdict Rules & Privacy Guards
![Definitions Page Preview](docs/images/04_definitions_page.png)

</details>

---

## Insights Deep-Dive

### 1. Department Triage: One Dual Crisis, Two Hiring Backlogs, One Hidden Site Breach

| Department | Verdict | Past SLA % | Seats Short % | Uncovered Seats | Reg. Rate vs. Ceiling | Total Exposure |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| **Engineering** | `Both` | 37.0% | 3.8% | 4 | **8.3% vs. 5.0%** | **₱24.3M** |
| **Sales & Client Success** | `Hire` | 33.3% | 6.2% | 12 | 2.0% vs. 6.0% | **₱6.2M** |
| **Product & Design** | `Hire` | 55.6% | 10.2% | 14 | 2.7% vs. 4.5% | **₱6.0M** |
| **Operations & Delivery** | `Targeted retention` | n<5 | 2.1% | 5 | **5.9% vs. 5.5%** | **₱4.2M** |
| **People & Finance** | `Hold` | n<5 | 0.0% | — | 2.5% vs. 4.0% | **₱2.0M** |

* **Averages hide the risk:** Company-wide regrettable attrition sits at **4.9%**, safely beneath the **5.1% weighted ceiling**. Breaking it down by department and site exposes severe breaches in **Engineering** across every site (Cavite **15.8%**, Cebu **8.2%**, Metro Manila **7.9%**, Remote **6.5%** vs. 5.0% ceiling) and **Operations & Delivery – Cebu** (**10.7%** vs. 5.5% ceiling; 10 exits).
* **Pareto concentration:** Just **14 of 32 roles** generate 80% of total exposure. *Senior Software Engineer* (₱8.3M) and *Cloud Infrastructure Engineer* (₱6.3M) alone represent **₱14.6M (34%)**—and require opposite levers by site (*Hire* in Metro Manila & Cebu; *Retain* in Remote & Cavite).

### 2. Hiring: Intake Paralysis Is Larger Than Recruiting Velocity

* **60.3% of the shortage has no open requisition:** Out of **58 seats short**, **35 are uncovered**—meaning recruiters cannot solve them until leadership approves and opens requisitions. Uncovered seats cluster heavily in **Product & Design** (14 seats: 8 Remote, 6 Metro Manila) and **Sales & Client Success** (12 seats: 6 Cebu, 5 Metro Manila, 1 Remote).
* **Aging backlog drives weekly cash burn:** Among **48 active requisitions**, **17 (35.4%) are past SLA** and **16 are escalated past 60 calendar days** (including 6 open `90+` days). The longest-open seat (`REQ-2026-0161`, *Senior Product Manager – Metro Manila*, Growth) has been open **129 calendar days (92 working days)** at ₱14,053/week direct cash cover and ₱31,463/week opportunity risk. Notably, several escalated backfill requisitions sit in **Offer Extended** status—indicating closing-stage friction rather than sourcing failure.

### 3. Retention: Senior 1–3 Year Talent & Early-Tenure Churn Dominate Cost

* **Cost peaks in experienced Senior bands:** In the `Tenure × Grade` heatmap, **Senior (1–3 yrs)** is the single costliest cohort (**₱4.2M**), followed by **Senior (3+ yrs)** (**₱2.6M**), **Senior (<1 yr)** (**₱2.4M**), and **Mid (1–3 yrs)** (**₱2.3M**).
* **Early-tenure leakage:** **30.4% (17 of 56)** of regrettable exits leave within their first year (`<90 days` and `<1 yr`), accounting for **₱5.3M** in exposure—signaling onboarding and role-expectation gaps alongside mid-tenure retention risk.
* **Addressable exit drivers:** **Career Growth** and **Compensation** rank as the top two addressable drivers of separation cost, well ahead of *Manager/Leadership* and *Workload/Burnout*.

---

## Prioritized Recommendations

| Priority | Target Scope | Recommended Action | Expected Impact / KPI to Track |
| :---: | :--- | :--- | :--- |
| **P1** | **Engineering** (`Senior SWE` & `Cloud Infra Eng` across Metro Manila, Remote, Cavite, Cebu) | Launch dual-track intervention: fast-track closing on escalated `Offer Extended` backfills in Metro Manila/Cebu, and run targeted stay interviews + market-equity/career-pathing reviews for `Senior (1–3 yr)` cohorts in Remote and Cavite. | Addresses up to **₱14.6M** in top-2 role exposure; bring Engineering regrettable rate from **8.3%** toward the **5.0%** ceiling. |
| **P2** | **Product & Design** (14 uncovered) & **Sales & CS** (12 uncovered) | Clear requisition approval bottlenecks in Remote, Metro Manila, and Cebu—these teams are at **10.2%** and **6.2%** seats short with low attrition (`2.0%–2.7%`), so hiring is the pure lever. Escalate `REQ-2026-0161` (129 days open). | Closes **74% (26 of 35)** of company-wide uncovered seats and cuts Product & Design Past SLA from **55.6%** below 33%. |
| **P3** | **Operations & Delivery – Cebu** (`10.7% vs. 5.5%` ceiling, 10 exits) | Deploy site-specific retention intervention in Cebu (manager coaching, career progression review, and `<1 yr` onboarding audit) rather than department-wide spend. | Contains the single site driving Operations & Delivery's `Targeted retention` trigger without overspending on healthy sites. |
| **P4** | **Escalated Offer-Extended Requisitions** (`REQ-2026-0167`, `-0184`, `-0174`, `-0200`) | Audit compensation bands, counter-offer turnaround times, and hiring-manager sign-off delays on escalated roles already at `Offer Extended`. | Recovers immediate weekly cash burn (**₱53K+/wk** across those 4 reqs alone) and cuts `90+` day backlog fastest. |
| **P5** | **People & Finance** (`Hold`) | Maintain monthly monitoring only; reallocate HRBP and recruiting bandwidth to P1–P3. | Preserves focus and avoids unnecessary retention spend where staffing is at **0.0%** short and attrition is **2.5% vs. 4.0%**. |

---

## Northstar Metrics & Governance Rules

### Core KPIs

| KPI | Domain | Definition | Source · Cadence |
| :--- | :---: | :--- | :--- |
| **Total Exposure** | `Summary` | Retention exposure + vacancy cash cost over trailing 12 closed months. Notional opportunity risk is excluded. | Separation + Vacancy · 12M flow |
| **Seats Short** | `Summary` | Per `role × site`: `MAX(0, approved plan − active headcount)`, summed. Surpluses never offset shortages. | Plan + Employee · Month-end |
| **Uncovered Seats** | `Hiring` | Per `role × site`: `MAX(0, seats short − active requisitions)`, summed. Active = `Open` or `Offer Extended` (`On Hold` costs ₱0 and covers no seat). | Plan + Employee + Vacancy · Latest Friday |
| **Past SLA %** | `Hiring` | Active requisitions open longer than the role time-to-fill SLA ÷ active requisitions (`"n<5"` suppressed under 5 reqs). | Vacancy + Role SLA · Latest Friday |
| **Escalated Seats** | `Hiring` | Active requisitions open `>60` calendar days in non-Support roles. | Vacancy · Latest Friday |
| **Vacancy Cash Cost** | `Hiring` | `Σ (working days open × daily cash cover cost)` for active requisitions only (Mon–Fri excl. PH holidays). | Vacancy · 12M flow |
| **Regrettable Rate** | `Retention` | Voluntary exits rated *Exceeds Expectations* ÷ 12M average active headcount. `Gap = Rate − Department Ceiling`. | Separation + Employee · 12M |
| **Retention Exposure** | `Retention` | Hard replacement cash (offboarding, backfill, onboarding) + ramp-up productivity loss for exits that are **regrettable AND addressable** (*Compensation, Career Growth, Manager/Leadership, Workload/Burnout*). | Separation · 12M flow |
| **Early-Tenure Exit Share** | `Retention` | Regrettable exits with `<1 yr` tenure (`<90 days` + `<1 yr`) ÷ total regrettable exits. | Separation + Tenure · 12M |

### Rule-Based Verdict Engine & Privacy Guards

* **Hiring signal:** `Seats short ≥ 5.0%` **OR** (`≥ 5 active requisitions` **AND** `≥ 33% past SLA`).
* **Retention signal:** `Regrettable gap ≥ +2.0pp` **AND** `≥ 5 exits`.
* **Verdict routing:** Both signals → **`Both`** | Hiring only → **`Hire`** | Retention only → **`Retain`** | Site hotspot (`gap ≥ +2.0pp`, `≥ 5 exits`, `≥ 50%` of dept exits or small SLA cell `n < 5`) → **`Targeted retention`** | Neither → **`Hold`**.
* **Privacy compliance (RA 10173 — Philippine Data Privacy Act):** Any slice with `avg headcount < 5` or `1–2` exits is suppressed (`Insufficient data` / masked cell), and `Past SLA %` displays `n<5` below 5 requisitions. Lowest reporting grain is `role × site`.
* **Methodological limits:** Built on a realistic synthetic HRIS/ATS dataset; verdict thresholds represent governance assumptions, and the model quantifies cost exposure rather than establishing causal ROI of retention spend.

---

## Data Architecture & BI Engineering Highlights

### Gold-Layer Star Schema (ERD)

![Gold-Layer Star Schema ERD](docs/images/erd_star_schema.png)

* **17-table Gold-layer star schema** with **25 active single-direction `1:many` relationships** (no bi-directional filters):
  * **5 Fact Tables:** `fact_headcount_plan_monthly`, `fact_vacancy_weekly`, `fact_hiring`, `fact_employee_monthly`, `fact_separation`.
  * **9 Dimension Tables:** `dim_date`, `dim_department`, `dim_job_role`, `dim_location`, `dim_requisition`, `dim_recruiter`, `dim_manager_team`, `dim_tenure_band`, `dim_exit_reason`.
  * **3 Self-Contained Governance Tables:** `tbl_KPI_Definitions`, `tbl_Business_Terms`, `tbl_Verdict_Rules` (plus dedicated `_Measures` table organized into display folders).

### Engineering & Design Practices Applied

* **PBIP / TMDL Version Control:** Saved in Power BI Project (`.pbip`) format so semantic model definitions, DAX measures, and report JSON are human-readable and Git-diffable.
* **Custom Inline SVG Visuals:** Dynamic verdict and domain status pills rendered via `Image URL` DAX measures for crisp vector scaling without custom marketplace visuals.
* **Strict Financial Discipline:** Direct cash outlays (*Vacancy Cash Cost* + *Retention Exposure*) are unified on one peso ledger, while notional *Opportunity Risk* is tracked separately on the Escalated Watchlist so headline exposure is never inflated.
* **Restrained Executive UX:** Unified two-tier masthead (`#1F3864` Midnight Navy + `#C2410C` Burnt Terracotta accent), plain white table headers, single-source dynamic metadata strip, and semantic color discipline (Royal Navy = Hiring, Burnt Terracotta = Retention, Graphite Slate = Combined Exposure).

---

## Repository Structure

```text
northstar-workforce-economics/
├── README.md
├── data/
│   └── gold/                          # Curated Gold-layer CSVs (9 dims, 5 facts)
├── etl/                               # Python & SQL data generation / Gold-layer transformation scripts
├── powerbi/
│   ├── Workforce_Economics.pbip       # Power BI Project entry point
│   ├── Workforce_Economics.Report/    # Report pages, custom theme JSON, layout metadata
│   └── Workforce_Economics.SemanticModel/  # TMDL schema, relationships, and organized DAX measures
├── dashboard/                         # Interactive HTML design prototype / layout mockup
└── docs/
    ├── images/                        # High-resolution report previews & star schema ERD
    └── *.pdf                          # Executive summary / static report export
