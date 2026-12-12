# KPI definitions

This is the written definition of every number in the Hiring and Retention Triage report. The wording in sections 2, 4 and 5 matches the Definitions page, which reads from the model tables `tbl_KPI_Definitions`, `tbl_Business_Terms` and `tbl_Verdict_Rules`. Sections 3 and 6 to 8 add the measure names and formulas behind them.

Related: [`business_requirements.md`](business_requirements.md), [`project_scope.md`](project_scope.md).

## 1. Conventions

| Item | Rule |
|---|---|
| Period | Rolling 12 closed months, locked: Oct 2025 to Sep 2026 (month offset -11 to 0). Open months are excluded. |
| Prior period | The 12 closed months before the report window, used for the change measure. |
| Currency | PHP. Heatmap values are in PHP millions. |
| Working day | Monday to Friday, excluding Philippine holidays. |
| Point-in-time measures | Seats and plan are read at the latest closed month-end. Requisitions are read at the latest closed Friday. |
| Flow measures | Exits and costs are summed over the 12 closed months. |
| Rate points | Gaps are in percentage points (pp). |
| Suppression | Small groups are hidden. See section 7. |
| Measure names | Shown in square brackets, for example `[Seats Short]`. |

## 2. Headline KPIs

| # | KPI | Domain | How it is defined | Source and as-of | Measure |
|---|---|---|---|---|---|
| 1 | Total exposure | Summary | Retention exposure + vacancy cash cost over the last 12 closed months. Opportunity risk is excluded. | Separation + vacancy, 12M flow | `[Total Exposure]` |
| 2 | Seats short | Summary | Per role x site: MAX(0, approved plan - active headcount), summed. A surplus never offsets a shortage. | Plan + employee, latest month-end | `[Seats Short]` |
| 3 | Uncovered seats | Hiring | Per role x site: MAX(0, seats short - active requisitions), summed. These need a requisition, not faster hiring. | Plan + employee + vacancy, latest Friday | `[Uncovered Seats]` |
| 4 | Past SLA % | Hiring | Active requisitions open longer than the role time-to-fill SLA, divided by active requisitions. Shown as X of Y (%) on Summary so small denominators (under 5) stay visible. | Vacancy + role SLA, latest Friday | `[Open Reqs Past SLA %]` |
| 5 | Escalated seats | Hiring | Active requisitions open over 60 calendar days in non-Support roles. | Vacancy, latest Friday | `[Watchlist Escalated Flag]` |
| 6 | Vacancy cost | Hiring | Sum of working days open x daily cash cover cost, active requisitions only. On Hold costs zero; opportunity risk is excluded. | Vacancy, 12M flow | `[Vacancy Cash Cost]` |
| 7 | Regrettable rate | Retention | Regrettable exits divided by average active headcount over 12 months. Gap = rate - department ceiling. | Separation + employee, 12M | `[Regrettable Rate]`, `[Regrettable Gap (pp)]` |
| 8 | Regrettable exits | Retention | Voluntary exits by employees rated Exceeds Expectations at exit. Counts of 1 to 2 are suppressed. | Separation, 12M | `[Regrettable Exits]`, `[Regrettable Exits (Display)]` |
| 9 | Retention exposure | Retention | Replacement cash + ramp-up cost of exits that are regrettable AND addressable. | Separation, 12M flow | `[Retention Exposure]` |
| 10 | Avg. high-performer replacement cost | Retention | Retention exposure divided by the number of regrettable, addressable exits. | Separation, 12M | `[Replacement Cost per Exit]` |
| 11 | Early-tenure exit share | Retention | Regrettable exits with under 1 year tenure (the under-90-days and under-1-year bands) divided by total regrettable exits. | Separation + tenure, 12M | `[Early-Tenure Exit Share]` |
| 12 | Role cumulative exposure % | Summary | Roles ranked by retention + vacancy exposure; the line tracks the running share across all roles (top 5 of 32 roles carry 53%). | Derived, 12M | `[Role Cumulative Exposure %]` |
| 13 | Change vs prior 12M | Summary | (Current 12M - prior 12M) divided by prior 12M, across consecutive 12-month closed windows. "Unchanged" when equal. | Summary card, YoY | `[Total Exposure YoY %]` |

## 3. How the measures are calculated

### 3.1 Cost

| Measure | Calculation |
|---|---|
| `[Retention Exposure (Cash)]` | Sum of `replacement_cash_cost_php` for regrettable and addressable exits in the window. Blank when a privacy guard fails. |
| `[Retention Exposure (Ramp-Up)]` | Sum of `replacement_ramp_up_cost_php` for the same exits. Blank when a privacy guard fails. |
| `[Retention Exposure]` | Cash + ramp-up. Blank if either part is blank. |
| `[Retention Exposure (Financial)]` | Same cost without the privacy guard. Used in roll-ups and rankings so totals tie. Returns 0 only when there is vacancy cost in the same context. |
| `[Vacancy Cash Cost]` | Sum of `weekly_vacancy_cash_cost_php` over the 12 closed months. |
| `[Vacancy Cash Cost (Financial)]` | Same, limited to active requisitions on week-end (Friday) rows. Used in cohort lever and recommended action. |
| `[Total Exposure]` | `[Retention Exposure]` + `[Vacancy Cash Cost]`. Blank when retention exposure is blank. |
| `[Total Exposure Impact]` | `[Retention Exposure (Financial)]` + `[Vacancy Cash Cost]`, unguarded. Drives the role ranking. |
| `[Replacement Cost per Exit]` | `[Retention Exposure]` divided by the count of regrettable, addressable exits. Blank if average headcount is under the minimum or the count is under the minimum exit count. |
| `[Exit Reason Replacement Cost (12M Regrettable)]` | Replacement cash + ramp-up cost of regrettable exits in the window, by exit reason. It does not require the exit to be addressable and has no privacy guard, so its total can exceed retention exposure. |

### 3.2 Hiring

| Measure | Calculation |
|---|---|
| `[Approved Plan Headcount]` | Sum of `approved_headcount_plan` at the latest closed month-end. |
| `[Seats Short]` | Per role and site: MAX(0, plan - count of employee rows at the latest closed month-end), summed. |
| `[Seats Short %]` | `[Seats Short]` divided by `[Approved Plan Headcount]`. |
| `[Active Requisitions]` | Count of vacancy rows at the latest closed Friday with `is_active_flag` = 1 (status Open or Offer Extended). |
| `[Uncovered Seats]` | Per role and site: MAX(0, seats short - active requisitions), summed. |
| `[Open Reqs Past SLA %]` | Active requisitions whose `cumulative_working_days_open` exceeds the role's `target_ttf_working_days`, divided by active requisitions. |
| `[Watchlist Escalated Flag]` | Count of vacancy rows at the latest closed Friday with `is_escalated_flag` = 1. |

### 3.3 Retention

| Measure | Calculation |
|---|---|
| `[Average Active Headcount]` | Average, across the closed month-ends in the window, of the count of employee rows. |
| `[Regrettable Exits]` | Count of separations with `is_regrettable_flag` = 1 in the window. |
| `[Regrettable Rate]` | `[Regrettable Exits]` divided by `[Average Active Headcount]`. Blank when a privacy guard fails. |
| `[Weighted Target Rate]` | Average of department `target_regrettable_rate`, weighted by each department's average headcount. |
| `[Regrettable Gap (pp)]` | (`[Regrettable Rate]` - `[Weighted Target Rate]`) x 100. |
| `[Early-Tenure Exit Share]` | Regrettable exits with `tenure_band_key` below 3, divided by all regrettable exits. |
| `[Regrettable Rate (Trailing 12M)]`, `[Regrettable Rate (Trailing 12M Prior Year)]`, `[Weighted Target Rate (Period Line)]` | Regrettable rate over the 12 closed months ending at each point on a monthly axis, the same rate 12 months earlier, and the target line. **Not used by any visual** since the Retention line chart was replaced by the bullet table. Kept in the model. |

### 3.4 Ranking

| Measure | Calculation |
|---|---|
| `[Role Cumulative Exposure %]` | Roles sorted by `[Total Exposure Impact]` descending; running sum divided by the total across all roles. |
| `[Roles to 50% Exposure]` | Number of roles needed for the running share to reach 50%. |
| `[Prior-Year Monthly Exposure Avg]` | Prior 12 closed months of regrettable, addressable replacement cost plus vacancy cash cost on active Friday rows, divided by 12. Used for the change measure. |
| `[Total Exposure YoY %]` | (`[Total Exposure]` - prior-year average x 12) divided by prior-year average x 12. Blank if either side is blank or the prior figure is zero. |

## 4. Business terms

| Term | Meaning |
|---|---|
| Active requisition / On Hold | Active = Open or Offer Extended. On Hold is paused: costs zero and covers no seat. |
| Growth / Backfill | Growth adds an approved seat; Backfill replaces someone who left. |
| Regrettable exit | Voluntary exit by a high performer (Exceeds Expectations). Nothing else qualifies. |
| Addressable exit | Reason is Compensation, Career Growth, Manager/Leadership, or Workload/Burnout. |
| Replacement cost | Cash (offboarding, backfill, onboarding) + ramp-up productivity deficit. Excludes vacancy cost. |
| Cash cost vs opportunity risk | Cash cover is a real outlay. Opportunity risk is notional margin, reported separately, never in exposure. |
| Exposure | Retention exposure + vacancy cash cost: one peso scale for both levers. |
| Period | Rolling 12 closed months, locked (Oct 2025 to Sep 2026). Working day = Mon to Fri excluding PH holidays. |
| Priority / Recommended action | Next step mapped to intake gap (50% or more short seats uncovered), SLA breach (33% or more past SLA), and dominant exit driver (50% or more of regrettable exits). |
| Lever | Larger peso cost line (Hire vs. Retain) for a role x site cohort; indicates where cost sits and can differ from the department verdict. |

## 5. Verdict rules

### 5.1 Signals

| Rule | Threshold and governance logic |
|---|---|
| Hiring signal | Seats short is 5.0% or more, OR (5 or more active requisitions AND 33% or more past SLA). |
| Retention signal | Regrettable gap is +2.0pp or more, with 5 or more exits. |

The retention signal is **Insufficient** when the rate or the exit count is suppressed.

### 5.2 Verdicts

| Verdict | Condition | Action |
|---|---|---|
| Both | Hiring signal AND retention signal both trigger. | Act on the top exit driver; clear the SLA backlog and open missing requisitions. |
| Hire | Hiring signal triggers while attrition stays within ceiling (also when the retention signal is Insufficient). | Open missing requisitions; clear the SLA backlog. |
| Targeted retention | Department gap is under +2.0pp, but a site has a gap of +2.0pp or more, 5 or more exits, and 50% or more of the department's exits. | Site-level exit-driver action. |
| Retain | Retention signal triggers with hiring within plan. | Act on the top exit driver (pay, career, manager or workload). |
| Hold | Staffing within plan and regrettable rate within ceiling. | Monitor monthly; no escalation. |
| Insufficient data | No other rule applies. | None. |

### 5.3 Decision order

The verdict measure applies these tests in order and stops at the first match:

1. Hiring signal true and retention signal true: **Both**.
2. Hiring signal true and retention signal false or insufficient: **Hire**.
3. Hiring signal false and retention signal true: **Retain**.
4. Hiring signal false, retention signal false, and a site tag exists: **Targeted retention**.
5. Hiring signal false and retention signal false: **Hold**.
6. Anything else: **Insufficient data**.

### 5.4 Site tag

A site is tagged when all of these hold: the department retention signal is not true, the department has regrettable exits, the site's average headcount is at least 5, the site has at least 5 regrettable exits, the site's gap is at least +2.0pp, and the site holds at least 50% of the department's regrettable exits. At department level the tag shows the qualifying site with the largest share.

### 5.5 Cohort lever

For a role x site cohort: **Retain** if retention exposure is higher than vacancy cash cost, otherwise **Hire**. Blank when both are zero.

## 6. Thresholds

All thresholds are rows in `cfg_threshold`. Measures in `Helpers\Thresholds` read them with a lookup by parameter name.

| Parameter | Value | Unit | Used by | Read by measure |
|---|---|---|---|---|
| `seat_short_trigger` | 0.05 | share of approved plan | Hiring signal (seats branch) | `[Seat Short Trigger]` |
| `past_sla_trigger` | 0.33 | share of active requisitions | Hiring signal (speed branch) | `[Past SLA Trigger]` |
| `past_sla_min_reqs` | 5 | requisitions | Hiring signal (speed branch) | `[Past SLA Min Reqs Threshold]` |
| `uncovered_share_trigger` | 0.5 | share of seats short | Hire sub-type | none |
| `regrettable_gap_trigger` | 0.02 | rate points | Retention signal and cohort test | `[Regrettable Gap Trigger]` |
| `regrettable_min_exits` | 5 | exits | Retention signal and cohort test | `[Regrettable Min Exits]` |
| `cohort_share_trigger` | 0.5 | share of department regrettable exits | Targeted-retention tag | `[Cohort Share Trigger]` |
| `escalation_calendar_days` | 60 | calendar days | Escalated seat | none |
| `privacy_min_avg_hc` | 5 | headcount | All privacy guards | `[Privacy Min Avg HC]` |
| `privacy_min_exit_count` | 3 | exits (counts of 1 to 2 suppressed, 0 shown) | All privacy guards | `[Privacy Min Exit Count]` |
| `breakeven_budget_default_m` | 10 | PHP millions | Break-even input default | none |
| `breakeven_budget_max_m` | 50 | PHP millions | Break-even input maximum | none |

### Known gaps between configuration and measures

| Item | Status |
|---|---|
| `breakeven_budget_default_m`, `breakeven_budget_max_m` | No measure reads them. This report has no break-even visual. |
| `uncovered_share_trigger` | No measure reads it. The 50% rule appears typed directly in the recommended-action measures. |
| `escalation_calendar_days` | No measure reads it. The 60-day rule is applied in the data, which arrives with `is_escalated_flag` already set. |
| `[Department Priority Action]` | Types the +2.0pp gap and the 5-exit minimum directly instead of reading `[Regrettable Gap Trigger]` and `[Regrettable Min Exits]`. Changing those two thresholds in `cfg_threshold` will not change this measure's hotspot choice. |
| `[Retention Bullet Gap Color]`, `[Retention Bullet SVG]` | Type the +2.0pp signal level directly instead of reading `[Regrettable Gap Trigger]`. |
| `[Retention Bullet SVG]` | Types two site notes: "all 4 sites over" for Engineering and "Cebu site: 10.7%" for Operations & Delivery. These do not update when the data changes. The Retention bullet title is also fixed text. |
| `[Exit Reason Chart Title]`, `[Exit Reason Label Detail]` | Type the four addressable reasons instead of reading `is_addressable_flag`. They must be edited if the reason mapping changes. |
| Unused measures | `[Regrettable Rate (Trailing 12M)]`, `[Regrettable Rate (Trailing 12M Prior Year)]` and `[Weighted Target Rate (Period Line)]` are not used by any visual or other measure. |

## 7. Privacy guards

| Guard | Rule |
|---|---|
| Minimum headcount | Rates, exits and costs are blank when average active headcount is under 5. |
| Minimum exit count | Exit counts of 1 to 2 are suppressed; 0 is shown. Matrices show `*` for a suppressed cell and a dash for zero. |
| Watch flag | A site that breaches the gap trigger with fewer than 5 exits is flagged `(n<5)` as a watch item. |
| Lowest grain | Role x site. Nothing is reported for individuals. |
| Roll-ups | Unguarded (Financial) measures are used for rankings and totals, so that suppressed cells still count toward the total. |

The Definitions page shows this rule as "Privacy/Suppression".

## 8. Measure inventory

The model has 82 measures in one table (`MeasuresTable`), organised in display folders. Of these, 55 are used directly by a visual, 24 are used only inside other measures and 3 are unused (section 6).

| Folder | Count | Purpose |
|---|---|---|
| Executive\KPIs | 6 | Total exposure, change, Pareto |
| Executive\Subtext & Titles | 4 | Header strip, card subtext, chart titles |
| Hiring\KPIs | 9 | Seats, requisitions, SLA, vacancy cost |
| Hiring\Subtext | 5 | Subtext for hiring cards |
| Retention\KPIs | 16 | Exits, rates, exposure, targets, bullet gap |
| Retention\Subtext | 7 | Subtext for retention cards, exit reason chart title and labels |
| Triage & Actions\Signals | 5 | Hiring signal, retention signal, site tag, verdict, lever |
| Triage & Actions\Recommendations | 5 | Priority and recommended action text, cohort labels |
| Helpers\Thresholds | 8 | Lookups into `cfg_threshold` |
| Helpers\Dates | 2 | Latest closed Friday and month-end keys |
| Display & Formatting\Table & Matrix | 10 | Suppressed display values, heatmap colours, bullet gap colour |
| Display & Formatting\SVG Pills | 5 | Verdict, lever, rule and domain pills, retention bullet |

## 9. Maintenance

- When a definition changes, update the model table that feeds the Definitions page and this file together.
- When a threshold changes, edit `cfg_threshold` and check the gaps listed in section 6.