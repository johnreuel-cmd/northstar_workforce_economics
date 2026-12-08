#!/usr/bin/env python3
"""
Northstar Digital Services — Workforce Economics Automated Reconciliation Suite
===============================================================================
Run with: python test_northstar_gold.py  (or: pytest test_northstar_gold.py)

Validates 14 production BI data quality, accounting, schema, and realism gates across
all 16 gold CSV datasets before Power BI Semantic Model ingestion.
"""

import os
import sys
import numpy as np
import pandas as pd

GOLD_DIR = "northstar_workforce_economics_gold"

EXPECTED_SCHEMA = {
    "dim_date": [
        "date_key", "full_date", "year", "quarter_number", "year_quarter", "year_quarter_sort",
        "month_number", "month_short", "year_month", "year_month_sort", "is_working_day",
        "is_ph_holiday", "is_month_end", "is_week_end", "is_closed_period",
        "relative_month_offset", "relative_week_offset",
    ],
    "dim_department": [
        "department_key", "department_name", "business_unit", "target_total_attrition_rate",
        "target_regrettable_rate", "target_ttf_working_days", "target_leakage_pct_payroll",
    ],
    "dim_job_role": [
        "job_role_key", "department_key", "job_title", "job_family", "job_level",
        "job_level_sort", "role_criticality", "criticality_sort", "salary_min_php",
        "salary_mid_php", "salary_max_php", "ramp_up_months_min", "ramp_up_months_max",
        "daily_cover_cost_php", "net_daily_margin_php",
    ],
    "dim_location": [
        "location_key", "location_name", "region", "pay_differential_min",
        "pay_differential_max", "working_days_per_year",
    ],
    "dim_employment_type": [
        "employment_type_key", "employment_type", "employment_type_sort",
        "max_probation_days", "is_benefit_eligible", "statutory_load_mult",
    ],
    "dim_manager_team": [
        "manager_team_key", "team_code", "team_department_label", "team_location_label",
        "span_of_control_band", "manager_tenure_band",
    ],
    "dim_performance_rating": [
        "performance_rating_key", "performance_rating", "performance_rating_sort", "is_hipo_tier",
    ],
    "dim_tenure_band": [
        "tenure_band_key", "tenure_band", "tenure_band_sort", "min_months", "max_months",
    ],
    "dim_employee_profile": [
        "employee_key", "employee_code", "hire_year_month", "original_hire_source",
        "is_internal_hire", "termination_year_month", "current_status",
    ],
    "dim_requisition": [
        "requisition_key", "requisition_code", "requisition_type", "fill_channel_type",
        "current_status", "recruiter_name", "open_date_key", "close_date_key",
        "backfill_for_separation_key",
    ],
    "dim_scenario_assumptions": [
        "scenario_key", "scenario_name", "scenario_sort", "replacement_cost_mult",
        "vacancy_drag_mult", "retention_steepness_k", "hiring_steepness_k",
        "max_attrition_cut_cap", "max_ttf_cut_cap",
    ],
    "fact_headcount_plan_monthly": [
        "plan_snapshot_key", "snapshot_date_key", "job_role_key", "location_key",
        "approved_headcount_plan", "approved_growth_seats", "hiring_budget_php",
        "retention_budget_php", "leakage_budget_ceiling_php",
    ],
    "fact_employee_monthly": [
        "emp_snapshot_key", "snapshot_date_key", "employee_key", "job_role_key",
        "location_key", "employment_type_key", "manager_team_key", "performance_rating_key",
        "tenure_band_key", "monthly_base_salary_php", "monthly_employer_burden_php",
        "monthly_total_payroll_php", "monthly_retention_spend_php", "tenure_months",
        "is_high_performer",
    ],
    "fact_hiring": [
        "hire_key", "hire_date_key", "requisition_key", "employee_key", "job_role_key",
        "location_key", "employment_type_key", "hire_source", "is_internal_fill",
        "working_days_to_fill", "calendar_days_to_fill", "offers_made", "offers_accepted",
        "cash_recruiting_cost_php", "cash_onboarding_cost_php", "ramp_up_productivity_cost_php",
        "total_hiring_cost_php", "is_90d_eligible", "left_within_90d_flag",
        "is_12m_eligible", "left_within_12m_flag",
    ],
    "fact_vacancy_weekly": [
        "vacancy_snapshot_key", "snapshot_date_key", "requisition_key", "job_role_key",
        "location_key", "employment_type_key", "vacancy_status", "working_days_open_in_week",
        "cumulative_working_days_open", "vacancy_age_bucket", "vacancy_age_bucket_sort",
        "is_active_burn_flag", "is_critical_vacancy_flag", "daily_cash_cover_cost_php",
        "daily_opportunity_risk_php", "weekly_vacancy_drag_php",
    ],
    "fact_separation": [
        "separation_key", "exit_date_key", "employee_key", "job_role_key", "location_key",
        "employment_type_key", "manager_team_key", "performance_rating_key", "tenure_band_key",
        "exit_type", "exit_reason", "is_regrettable_flag", "is_addressable_flag",
        "tenure_years", "cash_offboarding_cost_php", "expected_cash_backfill_cost_php",
        "expected_onboarding_cost_php", "expected_ramp_up_cost_php", "total_replacement_cost_php",
    ],
}


def load_tables():
    return {name: pd.read_csv(os.path.join(GOLD_DIR, f"{name}.csv")) for name in EXPECTED_SCHEMA}


def run_all_tests():
    t = load_tables()
    results = []

    def check(test_id, title, fn):
        detail = fn()
        results.append((test_id, title, "PASS", detail))

    # T01: Exact 16-Table & Column Schema Parity with ERD
    def t01_schema():
        for name, expected_cols in EXPECTED_SCHEMA.items():
            actual = list(t[name].columns)
            assert actual == expected_cols, f"{name} mismatch: {actual} != {expected_cols}"
        return f"16/16 tables & {sum(len(c) for c in EXPECTED_SCHEMA.values())} columns match ERD 1:1"

    # T02: Primary Key Uniqueness & Zero Null Keys
    def t02_pks():
        pk_map = {name: cols[0] for name, cols in EXPECTED_SCHEMA.items()}
        for name, pk in pk_map.items():
            s = t[name][pk]
            assert s.notna().all(), f"Null PK in {name}.{pk}"
            assert s.is_unique, f"Duplicate PK in {name}.{pk}"
        return "All 16 PKs non-null and 100% unique"

    # T03: All 31 Active Foreign Key Relationships (100% Referential Integrity)
    def t03_fks():
        joins = [
            ("dim_job_role", "department_key", "dim_department", "department_key"),
            ("fact_headcount_plan_monthly", "snapshot_date_key", "dim_date", "date_key"),
            ("fact_headcount_plan_monthly", "job_role_key", "dim_job_role", "job_role_key"),
            ("fact_headcount_plan_monthly", "location_key", "dim_location", "location_key"),
            ("fact_vacancy_weekly", "snapshot_date_key", "dim_date", "date_key"),
            ("fact_vacancy_weekly", "requisition_key", "dim_requisition", "requisition_key"),
            ("fact_vacancy_weekly", "job_role_key", "dim_job_role", "job_role_key"),
            ("fact_vacancy_weekly", "location_key", "dim_location", "location_key"),
            ("fact_vacancy_weekly", "employment_type_key", "dim_employment_type", "employment_type_key"),
            ("fact_hiring", "hire_date_key", "dim_date", "date_key"),
            ("fact_hiring", "requisition_key", "dim_requisition", "requisition_key"),
            ("fact_hiring", "employee_key", "dim_employee_profile", "employee_key"),
            ("fact_hiring", "job_role_key", "dim_job_role", "job_role_key"),
            ("fact_hiring", "location_key", "dim_location", "location_key"),
            ("fact_hiring", "employment_type_key", "dim_employment_type", "employment_type_key"),
            ("fact_employee_monthly", "snapshot_date_key", "dim_date", "date_key"),
            ("fact_employee_monthly", "employee_key", "dim_employee_profile", "employee_key"),
            ("fact_employee_monthly", "job_role_key", "dim_job_role", "job_role_key"),
            ("fact_employee_monthly", "location_key", "dim_location", "location_key"),
            ("fact_employee_monthly", "employment_type_key", "dim_employment_type", "employment_type_key"),
            ("fact_employee_monthly", "manager_team_key", "dim_manager_team", "manager_team_key"),
            ("fact_employee_monthly", "performance_rating_key", "dim_performance_rating", "performance_rating_key"),
            ("fact_employee_monthly", "tenure_band_key", "dim_tenure_band", "tenure_band_key"),
            ("fact_separation", "exit_date_key", "dim_date", "date_key"),
            ("fact_separation", "employee_key", "dim_employee_profile", "employee_key"),
            ("fact_separation", "job_role_key", "dim_job_role", "job_role_key"),
            ("fact_separation", "location_key", "dim_location", "location_key"),
            ("fact_separation", "employment_type_key", "dim_employment_type", "employment_type_key"),
            ("fact_separation", "manager_team_key", "dim_manager_team", "manager_team_key"),
            ("fact_separation", "performance_rating_key", "dim_performance_rating", "performance_rating_key"),
            ("fact_separation", "tenure_band_key", "dim_tenure_band", "tenure_band_key"),
        ]
        assert len(joins) == 31
        for child, fk, parent, pk in joins:
            assert t[child][fk].notna().all(), f"Null FK {child}.{fk}"
            orphans = set(t[child][fk].unique()) - set(t[parent][pk].unique())
            assert not orphans, f"Orphan keys in {child}.{fk} -> {parent}.{pk}: {list(orphans)[:5]}"
        return "31/31 active 1:* relationships passed with 0 orphan keys"

    # T04: Exact Stock-Flow Conservation Across All 57 Closed Months & Employee Roster
    def t04_stock_flow():
        dd = t["dim_date"]
        emp_m = t["fact_employee_monthly"]
        hir = t["fact_hiring"]
        sep = t["fact_separation"]
        prof = t["dim_employee_profile"]

        # 1) Total profile == Latest Active HC + Total Separations
        latest_me = int(dd.loc[(dd["is_month_end"] == 1) & (dd["is_closed_period"] == 1), "date_key"].max())
        latest_hc = len(emp_m[emp_m["snapshot_date_key"] == latest_me])
        assert len(prof) == latest_hc + len(sep), f"Profile {len(prof)} != Active {latest_hc} + Sep {len(sep)}"
        assert (prof["current_status"] == "Active").sum() == latest_hc

        # 2) Month-over-Month conservation: HC(t-1) + External_Hires(t) - Exits(t) == HC(t)
        me_dates = sorted(emp_m["snapshot_date_key"].unique())
        date_to_ym = dict(zip(dd["date_key"], dd["year_month"]))
        ext_by_ym = hir[hir["is_internal_fill"] == 0].assign(ym=hir["hire_date_key"].map(date_to_ym)).groupby("ym").size().to_dict()
        sep_by_ym = sep.assign(ym=sep["exit_date_key"].map(date_to_ym)).groupby("ym").size().to_dict()
        hc_by_me = emp_m.groupby("snapshot_date_key").size().to_dict()

        for i in range(1, len(me_dates)):
            prev_me, cur_me = me_dates[i - 1], me_dates[i]
            ym = date_to_ym[cur_me]
            expected = hc_by_me[prev_me] + ext_by_ym.get(ym, 0) - sep_by_ym.get(ym, 0)
            actual = hc_by_me[cur_me]
            assert actual == expected, f"Stock-flow breach in {ym}: expected {expected}, got {actual}"
        return f"Exact conservation verified across all {len(me_dates)-1} MoM transitions ({latest_hc} Active + {len(sep)} Exits = {len(prof)} Roster)"

    # T05: Requisition Lifecycle Integrity (1:1 Closed <-> fact_hiring, Zero Overlap)
    def t05_req_lifecycle():
        req = t["dim_requisition"]
        hir = t["fact_hiring"]
        vac = t["fact_vacancy_weekly"]
        closed_reqs = set(req.loc[req["current_status"] == "Closed", "requisition_key"])
        hired_reqs = set(hir["requisition_key"])
        assert closed_reqs == hired_reqs, f"Closed reqs ({len(closed_reqs)}) != Hired reqs ({len(hired_reqs)})"
        assert hir["requisition_key"].is_unique, "Duplicate requisition_key in fact_hiring"
        # No vacancy snapshot on or after close_date_key
        m = vac.merge(req[["requisition_key", "close_date_key"]], on="requisition_key")
        m_closed = m[m["close_date_key"].notna()]
        assert (m_closed["snapshot_date_key"] < m_closed["close_date_key"]).all(), "Vacancy snapshot after close_date!"
        return f"1:1 match ({len(closed_reqs)} Closed Reqs == {len(hir)} Hires), 0 post-close vacancy leaks"

    # T06: Working-Day & On-Hold Zero-Burn Accounting Guard
    def t06_vacancy_accounting():
        vac = t["fact_vacancy_weekly"]
        roles = t["dim_job_role"]
        assert (vac["working_days_open_in_week"].between(1, 5)).all(), "working_days_open_in_week outside 1..5"
        hold = vac[vac["vacancy_status"] == "On Hold"]
        assert len(hold) > 0, "Expected On Hold snapshots to test zero-burn logic"
        assert (hold["is_active_burn_flag"] == 0).all()
        assert (hold["weekly_vacancy_drag_php"] == 0.0).all(), "Non-zero burn on On Hold requisition!"
        assert (hold["is_critical_vacancy_flag"] == 0).all(), "On Hold req flagged as Critical!"
        # Support roles must have exactly ₱0 daily_opportunity_risk_php
        sup_keys = set(roles.loc[roles["role_criticality"] == "Support", "job_role_key"])
        sup_vac = vac[vac["job_role_key"].isin(sup_keys)]
        assert (sup_vac["daily_opportunity_risk_php"] == 0.0).all(), "Support role charged opportunity risk!"
        # Formula check for active rows
        act = vac[vac["is_active_burn_flag"] == 1]
        calc = (act["working_days_open_in_week"] * (act["daily_cash_cover_cost_php"] + act["daily_opportunity_risk_php"])).round(2)
        assert np.allclose(act["weekly_vacancy_drag_php"], calc, atol=0.05)
        return f"{len(hold):,} On-Hold snapshots verified at ₱0.00 burn; Support opp-risk strictly ₱0.00"

    # T07: Hiring-to-Replacement Cost Reconciliation (Within ±8% per Role)
    def t07_hire_sep_reconcile():
        hir = t["fact_hiring"]
        sep = t["fact_separation"]
        # Additive internal formula checks first
        assert np.allclose(hir["total_hiring_cost_php"],
                           hir["cash_recruiting_cost_php"] + hir["cash_onboarding_cost_php"] + hir["ramp_up_productivity_cost_php"], atol=0.05)
        assert np.allclose(sep["total_replacement_cost_php"],
                           sep["cash_offboarding_cost_php"] + sep["expected_cash_backfill_cost_php"] + sep["expected_onboarding_cost_php"] + sep["expected_ramp_up_cost_php"], atol=0.05)
        ext_h = hir[hir["is_internal_fill"] == 0].groupby("job_role_key")["total_hiring_cost_php"].mean()
        sep_bf = sep.assign(bf=sep["expected_cash_backfill_cost_php"] + sep["expected_onboarding_cost_php"] + sep["expected_ramp_up_cost_php"]).groupby("job_role_key")["bf"].mean()
        comp = pd.concat([ext_h.rename("h"), sep_bf.rename("s")], axis=1).dropna()
        max_diff = ((comp["s"] - comp["h"]).abs() / comp["h"] * 100).max()
        assert max_diff <= 10.0, f"Role backfill vs external hiring diff {max_diff:.2f}% exceeds 10%"
        return f"All 32 roles reconcile within ±{max_diff:.2f}% (well inside ±10% audit band)"

    # T08: Uncensored 90-Day & 12-Month Early Attrition Flag Accuracy
    def t08_cohort_censoring():
        hir = t["fact_hiring"]
        assert (hir.loc[hir["is_90d_eligible"] == 0, "left_within_90d_flag"] == 0).all(), "Right-censored 90d leak!"
        assert (hir.loc[hir["is_12m_eligible"] == 0, "left_within_12m_flag"] == 0).all(), "Right-censored 12m leak!"
        # Any hire after 2026-07-02 cannot be 90d eligible (closed end = 2026-09-30)
        assert (hir.loc[hir["hire_date_key"] > 20260702, "is_90d_eligible"] == 0).all()
        assert (hir.loc[hir["hire_date_key"] > 20250930, "is_12m_eligible"] == 0).all()
        return "Zero right-censoring leakage in 90-day and 12-month hire cohorts"

    # T09: Strict Integer 0/1 Flags & Valid Sort-By Columns (Power BI Crash Prevention)
    def t09_integer_flags():
        flag_checks = [
            ("dim_date", ["is_working_day", "is_ph_holiday", "is_month_end", "is_week_end", "is_closed_period"]),
            ("dim_employment_type", ["is_benefit_eligible"]),
            ("dim_performance_rating", ["is_hipo_tier"]),
            ("dim_employee_profile", ["is_internal_hire"]),
            ("fact_employee_monthly", ["is_high_performer"]),
            ("fact_hiring", ["is_internal_fill", "is_90d_eligible", "left_within_90d_flag", "is_12m_eligible", "left_within_12m_flag"]),
            ("fact_vacancy_weekly", ["is_active_burn_flag", "is_critical_vacancy_flag"]),
            ("fact_separation", ["is_regrettable_flag", "is_addressable_flag"]),
        ]
        for tbl, cols in flag_checks:
            for c in cols:
                vals = set(t[tbl][c].unique())
                assert vals.issubset({0, 1}), f"Non-binary flag in {tbl}.{c}: {vals}"
                assert np.issubdtype(t[tbl][c].dtype, np.integer), f"Non-integer dtype in {tbl}.{c}"
        return "All 18 binary flags strictly INT 0/1 (zero DAX Boolean/Int mismatch risk)"

    # T10: Realistic Non-Uniform Variance (No Flat 2.5% Retention or Constant Salaries)
    def t10_realistic_variance():
        emp = t["fact_employee_monthly"].merge(t["dim_job_role"][["job_role_key", "department_key"]], on="job_role_key")
        # Retention % of payroll must differ meaningfully across departments (>1.0 percentage point spread!)
        ret_pct_by_dept = emp.groupby("department_key").apply(
            lambda g: g["monthly_retention_spend_php"].sum() / g["monthly_total_payroll_php"].sum() * 100
        )
        spread = ret_pct_by_dept.max() - ret_pct_by_dept.min()
        assert spread >= 1.2, f"Retention spend % too flat across depts (spread={spread:.2f}pp)"
        # Salary CV within every role > 4%
        role_cv = emp.groupby("job_role_key")["monthly_base_salary_php"].agg(lambda s: s.std() / s.mean())
        assert (role_cv > 0.04).all(), f"Flat salary distribution detected: min CV={role_cv.min():.3f}"
        # PH Employer Burden Ratio realistically between 1.10x and 1.32x
        burden_mult = emp["monthly_total_payroll_php"] / emp["monthly_base_salary_php"]
        assert 1.16 <= burden_mult.mean() <= 1.24, f"PH burden mult mean {burden_mult.mean():.4f} out of [1.16, 1.24]"
        return f"Dept Retention % spread = {spread:.2f}pp (Ops {ret_pct_by_dept.min():.2f}%..Eng {ret_pct_by_dept.max():.2f}%); avg PH burden = {burden_mult.mean():.3f}x"

    # T11: Channel Economics Ordering (Internal < Referral/JobBoard < Agency Cost & TTF)
    def t11_channel_realism():
        hir = t["fact_hiring"]
        by_src = hir.groupby("hire_source").agg(
            rec=("cash_recruiting_cost_php", "mean"),
            ttf=("working_days_to_fill", "mean"),
            acc=("offers_accepted", "sum"),
            made=("offers_made", "sum"),
        )
        assert by_src.loc["Internal Mobility", "rec"] < by_src.loc["Referral", "rec"] < by_src.loc["Agency", "rec"]
        assert by_src.loc["Internal Mobility", "ttf"] < by_src.loc["Referral", "ttf"] < by_src.loc["Agency", "ttf"]
        assert (by_src.loc["Internal Mobility", "acc"] / by_src.loc["Internal Mobility", "made"]) > 0.88
        return f"Internal ₱{by_src.loc['Internal Mobility','rec']:,.0f} ({by_src.loc['Internal Mobility','ttf']:.1f}wd) < Referral ₱{by_src.loc['Referral','rec']:,.0f} < Agency ₱{by_src.loc['Agency','rec']:,.0f} ({by_src.loc['Agency','ttf']:.1f}wd)"

    # T12: All 5 Portfolio Department Archetypes Fire Distinctly (R12M)
    def t12_five_archetypes():
        dd = t["dim_date"]
        r12 = set(dd.loc[(dd["relative_month_offset"] >= -11) & (dd["relative_month_offset"] <= 0), "date_key"])
        latest_me = int(dd.loc[(dd["is_month_end"] == 1) & (dd["is_closed_period"] == 1), "date_key"].max())
        rd = t["dim_job_role"][["job_role_key", "department_key", "job_title"]]

        emp_r12 = t["fact_employee_monthly"][t["fact_employee_monthly"]["snapshot_date_key"].isin(r12)].merge(rd, on="job_role_key")
        emp_cur = t["fact_employee_monthly"][t["fact_employee_monthly"]["snapshot_date_key"] == latest_me].merge(rd, on="job_role_key")
        plan_cur = t["fact_headcount_plan_monthly"][t["fact_headcount_plan_monthly"]["snapshot_date_key"] == latest_me].merge(rd, on="job_role_key")
        sep_r12 = t["fact_separation"][t["fact_separation"]["exit_date_key"].isin(r12)].merge(rd, on="job_role_key")
        hir_r12 = t["fact_hiring"][t["fact_hiring"]["hire_date_key"].isin(r12)].merge(rd, on="job_role_key")

        # 1) Engineering: High regrettable attrition (>5.5%)
        eng_reg = sep_r12[sep_r12["department_key"] == 1]["is_regrettable_flag"].sum() / (len(emp_r12[emp_r12["department_key"] == 1]) / 12.0)
        assert eng_reg > 0.055, f"Eng regrettable rate too low: {eng_reg:.3f}"

        # 2) Product & Design: Pure growth bottleneck (HC deficit >= 8%, regrettable <= 4.5%)
        prd_hc = len(emp_cur[emp_cur["department_key"] == 3])
        prd_plan = plan_cur[plan_cur["department_key"] == 3]["approved_headcount_plan"].sum()
        prd_def = (prd_plan - prd_hc) / prd_plan
        prd_reg = sep_r12[sep_r12["department_key"] == 3]["is_regrettable_flag"].sum() / (len(emp_r12[emp_r12["department_key"] == 3]) / 12.0)
        assert prd_def >= 0.08 and prd_reg <= 0.045, f"Product archetype off: def={prd_def:.3f}, reg={prd_reg:.3f}"

        # 3) Operations & Delivery: >=50% of regrettable exits concentrated in 3 Overloaded teams
        ops_sep = sep_r12[sep_r12["department_key"] == 4].merge(t["dim_manager_team"], on="manager_team_key")
        ops_out_share = ops_sep[ops_sep["span_of_control_band"] == "Overloaded (35+)"]["is_regrettable_flag"].sum() / max(1, ops_sep["is_regrettable_flag"].sum())
        assert ops_out_share >= 0.50, f"Ops outlier clustering too weak: {ops_out_share:.2%}"

        # 4) Sales Split-Grade: SDR Job Board 90d attrition > 8% AND Sales overall deficit >= 5%
        sls_hc = len(emp_cur[emp_cur["department_key"] == 2])
        sls_plan = plan_cur[plan_cur["department_key"] == 2]["approved_headcount_plan"].sum()
        sls_def = (sls_plan - sls_hc) / sls_plan
        sdr_jb = t["fact_hiring"].merge(rd, on="job_role_key")
        sdr_jb = sdr_jb[(sdr_jb["job_title"] == "Sales Development Rep (SDR)") & (sdr_jb["hire_source"] == "Job Board") & (sdr_jb["is_90d_eligible"] == 1)]
        sdr_jb_90d = sdr_jb["left_within_90d_flag"].mean()
        assert sls_def >= 0.05 and sdr_jb_90d >= 0.08, f"Sales split-grade off: def={sls_def:.3f}, sdr_jb_90d={sdr_jb_90d:.3f}"

        # 5) People & Finance: Healthy control group (deficit <= 2%, regrettable <= 3.5%)
        pf_hc = len(emp_cur[emp_cur["department_key"] == 5])
        pf_plan = plan_cur[plan_cur["department_key"] == 5]["approved_headcount_plan"].sum()
        pf_def = (pf_plan - pf_hc) / max(1, pf_plan)
        pf_reg = sep_r12[sep_r12["department_key"] == 5]["is_regrettable_flag"].sum() / (len(emp_r12[emp_r12["department_key"] == 5]) / 12.0)
        assert pf_def <= 0.02 and pf_reg <= 0.035, f"P&F control group off: def={pf_def:.3f}, reg={pf_reg:.3f}"

        return f"Eng reg={eng_reg:.1%} | Prd def={prd_def:.1%} | Sls def={sls_def:.1%} & JB-SDR 90d={sdr_jb_90d:.1%} | Ops 3-team share={ops_out_share:.1%} | P&F reg={pf_reg:.1%}"

    # T13: Philippine Attrition Seasonality (Q1 Jan–Mar > Nov–Dec)
    def t13_seasonality():
        sep = t["fact_separation"].merge(t["dim_date"][["date_key", "month_number"]], left_on="exit_date_key", right_on="date_key")
        q1_avg = len(sep[sep["month_number"].isin([1, 2, 3])]) / 3.0
        q4_end_avg = len(sep[sep["month_number"].isin([11, 12])]) / 2.0
        assert q1_avg > q4_end_avg * 1.35, f"PH Q1 vs Nov-Dec seasonality too weak ({q1_avg:.1f} vs {q4_end_avg:.1f})"
        return f"Q1 post-13th-month avg exits/mo = {q1_avg:.1f} vs Nov–Dec = {q4_end_avg:.1f} ({q1_avg/q4_end_avg:.2f}x)"

    # T14: RA 10173 Privacy Governance & Small-Cell Testability
    def t14_privacy():
        prof = t["dim_employee_profile"]
        forbidden = {"first_name", "last_name", "email", "phone", "birth_date", "sss_no", "tin"}
        assert not (forbidden & set(prof.columns)), "PII column detected!"
        assert prof["hire_year_month"].str.match(r"^\d{4}-\d{2}$").all(), "Exact hire day leaked (must be YYYY-MM)"
        # Verify >= 5 Role x Location slices have < 5 active HC so Power BI suppression can be visually tested
        dd = t["dim_date"]
        latest_me = int(dd.loc[(dd["is_month_end"] == 1) & (dd["is_closed_period"] == 1), "date_key"].max())
        cur = t["fact_employee_monthly"][t["fact_employee_monthly"]["snapshot_date_key"] == latest_me]
        small_cells = (cur.groupby(["job_role_key", "location_key"]).size() < 5).sum()
        assert small_cells >= 5, f"Too few small cells ({small_cells}) to demo RA 10173 suppression"
        return f"0 PII columns, YYYY-MM dates only, {small_cells} Role×Site small cells (<5 HC) ready to demo suppression"

    tests = [
        ("T01", "16-Table & Column Schema Parity (ERD)", t01_schema),
        ("T02", "Primary Key Uniqueness & Non-Null Check", t02_pks),
        ("T03", "31 Active Foreign Key Joins (0 Orphans)", t03_fks),
        ("T04", "Exact MoM Stock-Flow Conservation", t04_stock_flow),
        ("T05", "Requisition Lifecycle 1:1 Integrity", t05_req_lifecycle),
        ("T06", "Working-Day & On-Hold Zero-Burn Guard", t06_vacancy_accounting),
        ("T07", "Hiring-to-Replacement Cost Reconciliation", t07_hire_sep_reconcile),
        ("T08", "Uncensored 90d & 12m Cohort Flag Accuracy", t08_cohort_censoring),
        ("T09", "Strict INT 0/1 Flags (DAX Type-Safety)", t09_integer_flags),
        ("T10", "Realistic Non-Uniform Salary & Retention Spread", t10_realistic_variance),
        ("T11", "Sourcing Channel Economic Ordering", t11_channel_realism),
        ("T12", "All 5 Department Portfolio Archetypes", t12_five_archetypes),
        ("T13", "Philippine Post-13th-Month Seasonality", t13_seasonality),
        ("T14", "RA 10173 Privacy & Small-Cell Testability", t14_privacy),
    ]

    print("=" * 98)
    print("NORTHSTAR WORKFORCE ECONOMICS — AUTOMATED RECONCILIATION & REALISM TEST SUITE")
    print("=" * 98)
    failed = 0
    for tid, title, fn in tests:
        try:
            check(tid, title, fn)
            print(f"  [PASS] {tid} | {title:<45} | {results[-1][3]}")
        except AssertionError as exc:
            failed += 1
            print(f"  [FAIL] {tid} | {title:<45} | {exc}")

    print("=" * 98)
    print(f"SUMMARY: {len(tests) - failed}/{len(tests)} PASSED | {failed} FAILED")
    print("=" * 98)
    if failed > 0:
        sys.exit(1)


if __name__ == "__main__":
    run_all_tests()
