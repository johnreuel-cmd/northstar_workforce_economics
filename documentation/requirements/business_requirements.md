# Business requirements

These requirements describe what the Hiring and Retention Triage report must do. Each one is traced to a report page and the measures that deliver it. Scope is in [`project_scope.md`](project_scope.md); measure definitions are in [`kpi_definitions.md`](kpi_definitions.md).

## 1. Business questions

| ID | Question | Answered on |
|---|---|---|
| BQ-01 | For each department, is the bigger cost in unfilled seats or in losing high performers? | Summary |
| BQ-02 | How much cost is at stake in total, and how does it compare with the prior 12 months? | Summary |
| BQ-03 | Which few roles carry most of the cost? | Summary |
| BQ-04 | Where is the plan not staffed, and which gaps need a new requisition rather than faster hiring? | Hiring |
| BQ-05 | Which open requisitions are too slow, or old enough to escalate? | Hiring |
| BQ-06 | Are regrettable exits above the department ceiling, and who is leaving (tenure, grade)? | Retention |
| BQ-07 | Why do high performers leave, and what does each reason cost? | Retention |
| BQ-08 | Is a retention problem concentrated in one site? | Retention |
| BQ-09 | What does each number mean and how is it calculated? | Definitions |

## 2. Functional requirements

### 2.1 Navigation and filters (all pages)

| ID | Requirement |
|---|---|
| FR-01 | The report has four pages in this order: Summary, Hiring, Retention, Definitions, with a page navigator on each. |
| FR-02 | Every analysis page has slicers for department, grade (job level) and site. |
| FR-03 | Every page shows a header strip with the report window and last-updated date. |
| FR-04 | The window is the rolling 12 closed months, locked. Open months are never included. |
| FR-05 | Visuals that should not respond to other visuals have interactions switched off, so headline figures stay fixed. |

### 2.2 Summary page

| ID | Requirement | Measures |
|---|---|---|
| FR-10 | Show five headline cards: total exposure, seats short, escalated seats, regrettable rate, replacement cost per exit. | `Total Exposure`, `Seats Short`, `Watchlist Escalated Flag`, `Regrettable Rate`, `Replacement Cost per Exit` |
| FR-11 | Show total exposure with its change against the prior 12 months. | `Total Exposure YoY %` |
| FR-12 | Show a verdict by department table with the verdict as a colour pill, past-SLA share, regrettable rate against target, seats short, uncovered seats, total exposure and a priority action. | `Verdict`, `Department Priority Action` |
| FR-13 | Show a Pareto of roles by exposure, with retention exposure and vacancy cost as columns and a running share line. | `Role Cumulative Exposure %`, `Roles to 50% Exposure` |
| FR-14 | Show a "where to act first" table at role by site level with the lead lever (Hire or Retain), both cost lines, total impact and a recommended action. | `Cohort Lead Lever`, `Role Recommended Action`, `Total Exposure Impact` |

### 2.3 Hiring page

| ID | Requirement | Measures |
|---|---|---|
| FR-20 | Show five cards: vacancy cash cost, seats short, uncovered seats, open requisitions past SLA, escalated seats. | `Vacancy Cash Cost`, `Seats Short`, `Uncovered Seats`, `Open Reqs Past SLA %`, `Watchlist Escalated Flag` |
| FR-21 | Show where to open requisitions: uncovered seats by department, role and site. | `Uncovered Seats` |
| FR-22 | Show active requisitions by age bucket and requisition type (Growth or Backfill), with past-SLA share and vacancy cost. | `Active Requisitions`, `Open Reqs Past SLA % (Display)` |
| FR-23 | Show an escalated seat watchlist listing requisition code, role, department, site, type, status and days open. | `requisition_code`, `cumulative_calendar_days_open` |
| FR-24 | Small denominators stay visible: past-SLA share is shown as "X of Y" so a percentage on fewer than 5 requisitions is not misread. | `Past SLA (Display)` |

### 2.4 Retention page

| ID | Requirement | Measures |
|---|---|---|
| FR-30 | Show five cards: regrettable rate, retention exposure, regrettable exits, replacement cost per exit, early-tenure exit share. | `Regrettable Rate`, `Retention Exposure`, `Regrettable Exits`, `Replacement Cost per Exit`, `Early-Tenure Exit Share` |
| FR-31 | Show regrettable attrition against the ceiling as a bullet table: one company-wide row and one row per department. Each row has a bar for the regrettable rate, a tick for the ceiling and the gap in percentage points. All rows share one scale so bar lengths can be compared. | `Retention Bullet SVG`, `Retention Bullet Gap`, `Retention Bullet Gap Color`, `Regrettable Rate`, `Weighted Target Rate` |
| FR-32 | Show a tenure by grade heatmap of retention exposure in PHP millions, with suppressed cells marked. | `Heatmap Matrix Cell (Display)`, `Heatmap Background Color` |
| FR-33 | Show exit reasons ranked by replacement cost for regrettable exits. | `Exit Reason Replacement Cost (12M Regrettable)` |
| FR-34 | Show a site hotspots table at department by site level with headcount, regrettable exits, rate against target, exposure and a recommended action. | `Site Hotspot Recommended Action`, `Cohort Dept x Site` |

### 2.5 Definitions page

| ID | Requirement |
|---|---|
| FR-40 | Show KPI definitions: name, domain, how it is defined, and the source and as-of basis. |
| FR-41 | Show business terms and their meanings. |
| FR-42 | Show verdict rules and privacy guards, with the threshold stated for each. |
| FR-43 | Definitions are held in model tables (`tbl_KPI_Definitions`, `tbl_Business_Terms`, `tbl_Verdict_Rules`) so they can be edited without changing visuals. |

## 3. Business rules

| ID | Rule |
|---|---|
| BR-01 | **Hiring signal** fires when seats short is at least 5.0% of approved plan, or when there are at least 5 active requisitions and at least 33% are past SLA. |
| BR-02 | **Retention signal** fires when the regrettable gap is at least +2.0 percentage points and there are at least 5 regrettable exits. |
| BR-03 | **Verdict:** both signals fire = Both; hiring only = Hire; retention only = Retain; neither, but one site breaches = Targeted retention; neither = Hold. A hiring signal with an insufficient retention signal gives Hire; otherwise insufficient data. |
| BR-04 | **Targeted retention:** the department gap is under +2.0pp, but a site has a gap of at least +2.0pp, at least 5 exits and at least 50% of the department's regrettable exits. |
| BR-05 | **Regrettable exit:** a voluntary exit by an employee rated Exceeds Expectations at exit. Nothing else qualifies. |
| BR-06 | **Addressable exit:** the reason is Compensation, Career Growth, Manager/Leadership or Workload/Burnout. |
| BR-07 | **Retention exposure:** replacement cash cost plus ramp-up cost of exits that are both regrettable and addressable. |
| BR-08 | **Total exposure:** retention exposure plus vacancy cash cost. Opportunity risk is never included. |
| BR-09 | **Seats short** is calculated per role and site as the larger of zero and (approved plan minus active headcount). A surplus never offsets a shortage elsewhere. |
| BR-10 | **Uncovered seats** are seats short minus active requisitions, per role and site, never below zero. They need a new requisition, not faster hiring. |
| BR-11 | **Active requisition:** status Open or Offer Extended. On Hold is paused, costs zero and covers no seat. |
| BR-12 | **Escalated seat:** an active requisition open more than 60 calendar days, in non-Support roles. |
| BR-13 | **Lead lever** for a role by site is the larger cost line: Retain if retention exposure is higher, otherwise Hire. |
| BR-14 | **Recommended action** follows the intake gap (50% or more of short seats uncovered), SLA breach (33% or more past SLA) and the dominant exit driver (50% or more of regrettable exits). |
| BR-15 | **Bullet gap and color:** gap = regrettable rate minus ceiling, each rounded to 0.1 percentage point first. The company-wide row is slate. A department is terracotta at +2.0pp or more, amber above the ceiling but under +2.0pp, and slate when within the ceiling. The row is blank when the rate is privacy-suppressed. |
| BR-16 | **Exit reason share:** a reason's replacement cost divided by total retention exposure. Reasons outside the addressable list show "(non-addressable)" instead of a share. |

All thresholds sit in the `cfg_threshold` table. See [`kpi_definitions.md`](kpi_definitions.md) for the full list.

## 4. Data requirements

| ID | Requirement |
|---|---|
| DR-01 | The report reads the 9-table rpt model: `dim_date`, `dim_role`, `dim_site`, `dim_tenure_band`, `fact_employee_monthly`, `fact_headcount_plan_monthly`, `fact_separation`, `fact_vacancy_weekly`, `cfg_threshold`. |
| DR-02 | The model has 14 many-to-one relationships, all single direction, from the four facts to the date, role, site and tenure-band dimensions (vacancy and plan facts have no tenure link). |
| DR-03 | Headcount is the count of employee rows at each closed month-end. Plan is read at the latest closed month-end. |
| DR-04 | Vacancy figures that describe the current state are read at the latest closed Friday. |
| DR-05 | Flow measures (exits, costs) cover the 12 closed months. |
| DR-06 | The model carries no personal data. |

## 5. Non-functional requirements

| ID | Requirement |
|---|---|
| NFR-01 | **Privacy:** exit counts of 1 or 2 are suppressed, and groups under 5 average headcount are suppressed, in every measure that can be shown at small grain. |
| NFR-02 | **Consistency:** a figure shown on more than one page gives the same value (see tie tests below). |
| NFR-03 | **Configurability:** thresholds should be read from `cfg_threshold`, not typed into measures. Known gaps are listed in `kpi_definitions.md`, section 6. |
| NFR-04 | **Transparency:** the report states that the data is synthetic, thresholds are assumptions, and the report does not show that retention spend reduces attrition. |
| NFR-05 | **Page size:** pages are 1920 by 1080 and fit to page. |

## 6. Acceptance criteria

| Test | Pass condition |
|---|---|
| G1 Keys | 14 relationships checked, no orphans, no NULL cells |
| G2 Headcount identity | Headcount(t) = Headcount(t-1) + joiners - exits for every month |
| G3 Exit linkage | Exits end a snapshot run |
| G4 Cost integrity | On-hold rows cost 0, weekly days at most 5, costs not negative |
| G5 Cost reconciliation | Role costs within 0.934 to 1.056 of staging hiring actuals |
| G6 Flag integrity | Regrettable = voluntary and rating 1; addressable follows the reason mapping |
| G7 Calendar integrity | Fridays flagged, working days Monday to Friday, offset 0 = Sep 2026 |
| G8 Plan and targets | 60 month-ends x 32 roles x 4 sites |
| G9 Status coherence | One row per requisition per week |
| G10 Privacy | No personal-data columns |
| T1 | Seats short for the enterprise equals the sum of departments; uncovered seats do not exceed seats short |
| T2 | Total exposure equals retention exposure plus vacancy cost; department exposure sums to enterprise; Pareto, tenure by grade and aging totals tie to their headline figures |

## 7. Traceability

| Requirement area | Page | Source tables |
|---|---|---|
| Headline cards and verdicts | Summary | `fact_separation`, `fact_vacancy_weekly`, `fact_employee_monthly`, `fact_headcount_plan_monthly`, `dim_role`, `cfg_threshold` |
| Seats, requisitions, SLA | Hiring | `fact_headcount_plan_monthly`, `fact_employee_monthly`, `fact_vacancy_weekly`, `dim_role` |
| Exits, rates, cost | Retention | `fact_separation`, `fact_employee_monthly`, `dim_role`, `dim_tenure_band`, `dim_date` |
| Definitions | Definitions | `tbl_KPI_Definitions`, `tbl_Business_Terms`, `tbl_Verdict_Rules` |
