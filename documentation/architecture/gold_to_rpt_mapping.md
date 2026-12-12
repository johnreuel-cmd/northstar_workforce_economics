# Gold-to-rpt mapping

This document describes how the **gold model** (16 tables) becomes the **reporting model, rpt** (9 tables, reporting-ready). The rpt model is the one Power BI reads.

- Gold ERD: [`gold_erd.jpeg`](gold_erd.jpeg)
- Rpt ERD: [`rpt_erd.jpeg`](rpt_erd.jpeg)
- Run order and layers: [`data_flow.md`](data_flow.md)

## 1. Summary

| | Gold | Rpt (reporting) |
|---|---|---|
| Fact tables | 5 | 4 |
| Dimension tables | 10 | 4 |
| Other | 1 assumptions table | 1 configuration table |
| Total tables | 16 | 9 |
| Largest table | `fact_employee_monthly`, 58,680 rows | `fact_employee_monthly`, 58,680 rows |

What the transformation does:

1. **Keeps the grain** of the four facts that carry over (same row counts).
2. **Flattens** `dim_job_role` and `dim_department` into one `dim_role`.
3. **Renames** `dim_location` to `dim_site` and `location_key` to `site_key`.
4. **Minimizes reporting scope** by dropping employee-level payroll, role salary bands, plan budgets, performance ratings, employee profile attributes, and tables not used by the triage report (keeping only the vacancy and replacement cost columns required for exposure).5. 
5. **Recomputes** vacancy and exit fields from the calendar and requisition open dates (section 5).
6. **Adds** `cfg_threshold`, a configuration table with no gold equivalent.

## 2. Table-level mapping

| Rpt table | Gold table(s) | Rows | Treatment |
|---|---|---|---|
| `dim_date` | `dim_date` | 1,826 | Kept, 17 columns reduced to 11 |
| `dim_role` | `dim_job_role` + `dim_department` | 32 | Merged: department attributes copied onto each role |
| `dim_site` | `dim_location` | 4 | Renamed and reduced to 3 columns |
| `dim_tenure_band` | `dim_tenure_band` | 4 | Reduced to 3 columns |
| `fact_employee_monthly` | `fact_employee_monthly` | 58,680 | 15 columns reduced to 6 |
| `fact_headcount_plan_monthly` | `fact_headcount_plan_monthly` | 7,680 | 9 columns reduced to 5 |
| `fact_separation` | `fact_separation` | 979 | 19 columns reduced to 11, cost columns combined |
| `fact_vacancy_weekly` | `fact_vacancy_weekly` + `dim_requisition` | 10,545 | Requisition attributes added, fields recomputed |
| `cfg_threshold` | none | 12 | New configuration table |

### Gold tables not carried into rpt

| Gold table | Reason |
|---|---|
| `fact_hiring` | Not used by the reporting model. |
| `dim_requisition` | Folded into `fact_vacancy_weekly` as `requisition_code` and `requisition_type`. Requisition status comes only from the weekly snapshot. |
| `dim_department` | Merged into `dim_role`. |
| `dim_job_role` | Merged into `dim_role`. |
| `dim_employee_profile` | Personal-data columns removed. `employee_key` stays on the facts as an identifier with no dimension table. |
| `dim_employment_type` | Not used by the reporting model. |
| `dim_manager_team` | Not used by the reporting model. |
| `dim_performance_rating` | Not used by the reporting model. The correction in section 5 is applied before the column is dropped. |
| `dim_scenario_assumptions` | Not used by the reporting model. |

## 3. Column-level mapping

### `dim_date`

| Rpt column | Gold column | Note |
|---|---|---|
| `date_key` | `date_key` | Same key values (1,826 dates, 2022-01-01 to 2026-12-31) |
| `full_date` | `full_date` | |
| `year` | `year` | |
| `month_number` | `month_number` | |
| `year_month` | `year_month` | |
| `year_month_sort` | `year_month_sort` | |
| `is_working_day` | `is_working_day` | |
| `is_month_end` | `is_month_end` | |
| `is_week_end` | `is_week_end` | |
| `is_closed_period` | `is_closed_period` | |
| `relative_month_offset` | `relative_month_offset` | |

Dropped: `quarter_number`, `year_quarter`, `year_quarter_sort`, `month_short`, `is_ph_holiday`, `relative_week_offset`.

### `dim_role`

| Rpt column | Gold source | Note |
|---|---|---|
| `job_role_key` | `dim_job_role.job_role_key` | |
| `department_name` | `dim_department.department_name` | Joined through `department_key` |
| `business_unit` | `dim_department.business_unit` | Joined through `department_key` |
| `job_title` | `dim_job_role.job_title` | |
| `job_level` | `dim_job_role.job_level` | |
| `job_level_sort` | `dim_job_role.job_level_sort` | |
| `role_criticality` | `dim_job_role.role_criticality` | |
| `role_criticality_sort` | `dim_job_role.criticality_sort` | Renamed |
| `target_regrettable_rate` | `dim_department.target_regrettable_rate` | Copied onto each role of the department |
| `target_ttf_working_days` | `dim_department.target_ttf_working_days` | Copied onto each role of the department |

Dropped from `dim_job_role`: `department_key`, `job_family`, `salary_min_php`, `salary_mid_php`, `salary_max_php`, `ramp_up_months_min`, `ramp_up_months_max`, `daily_cover_cost_php`, `net_daily_margin_php`.

Dropped from `dim_department`: `department_key`, `target_total_attrition_rate`, `target_leakage_pct_payroll`.

### `dim_site`

| Rpt column | Gold column | Note |
|---|---|---|
| `site_key` | `dim_location.location_key` | Renamed |
| `site_name` | `dim_location.location_name` | Renamed |
| `site_sort` | none | New sort column (Metro Manila 1, Cebu 2, Cavite 3, Remote 4) |

Dropped: `region`, `pay_differential_min`, `pay_differential_max`, `working_days_per_year`.

### `dim_tenure_band`

| Rpt column | Gold column |
|---|---|
| `tenure_band_key` | `tenure_band_key` |
| `tenure_band` | `tenure_band` |
| `tenure_band_sort` | `tenure_band_sort` |

Dropped: `min_months`, `max_months`.

### `fact_employee_monthly`

Grain: one row per employee per month-end snapshot.

| Rpt column | Gold column | Note |
|---|---|---|
| `emp_snapshot_key` | `emp_snapshot_key` | |
| `snapshot_date_key` | `snapshot_date_key` | |
| `employee_key` | `employee_key` | Identifier only, no dimension table |
| `job_role_key` | `job_role_key` | |
| `site_key` | `location_key` | Renamed |
| `tenure_band_key` | `tenure_band_key` | |

Dropped: `employment_type_key`, `manager_team_key`, `performance_rating_key`, `monthly_base_salary_php`, `monthly_employer_burden_php`, `monthly_total_payroll_php`, `monthly_retention_spend_php`, `tenure_months`, `is_high_performer`.

### `fact_headcount_plan_monthly`

Grain: one row per month, role and site.

| Rpt column | Gold column | Note |
|---|---|---|
| `plan_snapshot_key` | `plan_snapshot_key` | |
| `snapshot_date_key` | `snapshot_date_key` | |
| `job_role_key` | `job_role_key` | |
| `site_key` | `location_key` | Renamed |
| `approved_headcount_plan` | `approved_headcount_plan` | Values identical to gold |

Dropped: `approved_growth_seats`, `hiring_budget_php`, `retention_budget_php`, `leakage_budget_ceiling_php`.

### `fact_separation`

Grain: one row per exit.

| Rpt column | Gold column | Note |
|---|---|---|
| `separation_key` | `separation_key` | |
| `exit_date_key` | `exit_date_key` | |
| `employee_key` | `employee_key` | Identifier only, no dimension table |
| `job_role_key` | `job_role_key` | |
| `site_key` | `location_key` | Renamed |
| `tenure_band_key` | `tenure_band_key` | Recomputed for 4 exits (section 5) |
| `exit_reason` | `exit_reason` | |
| `is_regrettable_flag` | `is_regrettable_flag` | Values identical to gold |
| `is_addressable_flag` | `is_addressable_flag` | Values identical to gold |
| `replacement_cash_cost_php` | `cash_offboarding_cost_php` + `expected_cash_backfill_cost_php` + `expected_onboarding_cost_php` | Sum of the three gold columns |
| `replacement_ramp_up_cost_php` | `expected_ramp_up_cost_php` | Renamed |

Dropped: `employment_type_key`, `manager_team_key`, `performance_rating_key`, `exit_type`, `tenure_years`, `total_replacement_cost_php`. The total can be rebuilt as `replacement_cash_cost_php + replacement_ramp_up_cost_php`.

### `fact_vacancy_weekly`

Grain: one row per requisition per week.

| Rpt column | Gold source | Note |
|---|---|---|
| `vacancy_week_key` | `fact_vacancy_weekly.vacancy_snapshot_key` | Renamed |
| `snapshot_date_key` | `fact_vacancy_weekly.snapshot_date_key` | |
| `job_role_key` | `fact_vacancy_weekly.job_role_key` | |
| `site_key` | `fact_vacancy_weekly.location_key` | Renamed |
| `requisition_code` | `dim_requisition.requisition_code` | Joined through `requisition_key`. Identifier only, no dimension table |
| `requisition_type` | `dim_requisition.requisition_type` | Joined through `requisition_key` |
| `vacancy_status` | `fact_vacancy_weekly.vacancy_status` | Weekly snapshot is the only status source |
| `vacancy_age_bucket` | `fact_vacancy_weekly.vacancy_age_bucket` | Recomputed |
| `vacancy_age_bucket_sort` | `fact_vacancy_weekly.vacancy_age_bucket_sort` | |
| `working_days_open_in_week` | `fact_vacancy_weekly.working_days_open_in_week` | Recomputed against the calendar |
| `cumulative_working_days_open` | `fact_vacancy_weekly.cumulative_working_days_open` | Recomputed from requisition open date |
| `cumulative_calendar_days_open` | none | New, computed from requisition open date |
| `weekly_vacancy_cash_cost_php` | `daily_cash_cover_cost_php` | Recomputed. Cash part of `weekly_vacancy_drag_php` |
| `weekly_opportunity_risk_php` | `daily_opportunity_risk_php` | Recomputed. Risk part of `weekly_vacancy_drag_php` |
| `is_active_flag` | `is_active_burn_flag` | Renamed |
| `is_escalated_flag` | `is_critical_vacancy_flag` | Renamed. Escalation threshold is `escalation_calendar_days` in `cfg_threshold` |

Dropped: `requisition_key`, `employment_type_key`, `daily_cash_cover_cost_php`, `daily_opportunity_risk_php`, `weekly_vacancy_drag_php`. The total drag can be rebuilt as `weekly_vacancy_cash_cost_php + weekly_opportunity_risk_php`, which equals the gold `weekly_vacancy_drag_php` on every row.

### `cfg_threshold`

No gold table. It holds 12 report parameters (`parameter_name`, `parameter_value`, `unit`, `used_by`), such as `seat_short_trigger`, `past_sla_trigger` and `escalation_calendar_days`.

## 4. Key mapping

| Gold key | Rpt key |
|---|---|
| `location_key` | `site_key` |
| `job_role_key` | `job_role_key` (now the key of `dim_role`) |
| `department_key` | removed (department attributes sit on `dim_role`) |
| `requisition_key` | `requisition_code` (text identifier on `fact_vacancy_weekly`) |
| `employee_key` | `employee_key` (identifier on two facts, no dimension) |
| `employment_type_key`, `manager_team_key`, `performance_rating_key` | removed |

## 5. Corrections applied during the transformation

| Area | Correction |
|---|---|
| Exit rating | 77 regrettable exits carried a "Meets Expectations" rating. The rating at exit was corrected to "Exceeds Expectations" so the regrettable flag equals voluntary exit plus high performer. The rating column is not in rpt. Flag values are the same in gold and rpt. |
| Exit tenure band | 4 exits had a tenure band that did not match `tenure_years`. The band was recomputed (`tenure_band_key` differs from gold on those 4 rows). |
| Vacancy fields | Calendar days, weekly working days, age bucket, escalated flag, weekly cash cost and opportunity risk were recomputed from requisition open dates and the calendar. Cumulative working days differ from gold on 155 of 10,545 rows. |
| Requisition status | Taken only from the weekly snapshot. The requisition dimension is removed. |

## 6. What rpt cannot answer

Because these tables and columns are not carried into rpt, the reporting model cannot show:

- Hiring volumes, time to fill by hire, offer acceptance or hiring cost (`fact_hiring`).
- Payroll, salary, retention spend or budget figures.
- Performance rating, manager team or employment type breakdowns.
- Total attrition or payroll leakage against target (the two department targets are dropped).
- Scenario analysis (`dim_scenario_assumptions`).

If a report needs any of these, add the table or columns to the rpt transformation and update this document and `rpt_erd.png`.
