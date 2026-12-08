#!/usr/bin/env python3
"""
Northstar Digital Services — Workforce Economics Gold Data Generator
======================================================================
Generates all 16 Power BI-ready gold CSV tables matching the Semantic Model ERD.
- Reproducible (deterministic NumPy RNG seed)
- Calibrated to 2026 Philippine IT-BPM / Digital Services compensation & statutory rules
- Enforces exact stock-flow conservation, working-day active-only vacancy costing,
  reconciled hiring-to-replacement economics, and 5 distinct department archetypes.
"""

import os
import math
import bisect
import zipfile
from datetime import date, timedelta
import numpy as np
import pandas as pd

SEED = 20260930
OUTPUT_DIR = "northstar_workforce_economics_gold"
ZIP_PATH = "northstar_workforce_economics_gold.zip"

# Horizon: Jan 1, 2022 .. Dec 31, 2026; Closed actuals through Sep 30, 2026
CAL_START = date(2022, 1, 1)
CAL_END = date(2026, 12, 31)
CLOSED_END = date(2026, 9, 30)
LATEST_CLOSED_FRIDAY = date(2026, 9, 25)  # Last closed Friday in Sep 2026


# ==============================================================================
# 1. PHILIPPINE REGULAR HOLIDAYS (2022–2026) FOR TRUE WORKING-DAY CALENDAR
# ==============================================================================
def get_ph_holidays(year: int) -> set:
    fixed = {
        date(year, 1, 1),   # New Year's Day
        date(year, 4, 9),   # Araw ng Kagitingan
        date(year, 5, 1),   # Labor Day
        date(year, 6, 12),  # Independence Day
        date(year, 11, 1),  # All Saints' Day
        date(year, 11, 30), # Bonifacio Day
        date(year, 12, 25), # Christmas Day
        date(year, 12, 30), # Rizal Day
    }
    # Last Monday of August (National Heroes Day)
    d = date(year, 8, 31)
    while d.weekday() != 0:
        d -= timedelta(days=1)
    fixed.add(d)
    holy_week = {
        2022: (date(2022, 4, 14), date(2022, 4, 15)),
        2023: (date(2023, 4, 6),  date(2023, 4, 7)),
        2024: (date(2024, 3, 28), date(2024, 3, 29)),
        2025: (date(2025, 4, 17), date(2025, 4, 18)),
        2026: (date(2026, 4, 2),  date(2026, 4, 3)),
    }
    if year in holy_week:
        fixed.update(holy_week[year])
    return fixed


def date_to_key(d: date) -> int:
    return d.year * 10000 + d.month * 100 + d.day


def calc_ph_employer_burden(monthly_base: float, emp_type_key: int, rng: np.random.Generator) -> float:
    """
    2026 Philippine employer statutory burden + benefits:
    - 13th Month Pay accrual (PD 851): 1/12 of monthly base (8.33%)
    - SSS Employer share (~10% capped at MSC ₱35,000 -> max ₱3,500/mo)
    - PhilHealth Employer share (2.5% capped at ₱100,000 -> max ₱2,500/mo)
    - Pag-IBIG Employer share (₱200/mo)
    - HMO + de minimis allowances (Regular: ₱3,500–₱6,800/mo; Probationary: ₱1,400–₱2,600; Contractual: ₱0–₱1,000)
    """
    thirteenth = monthly_base / 12.0
    sss_er = min(monthly_base, 35000.0) * 0.10
    philhealth_er = min(monthly_base, 100000.0) * 0.025
    pagibig_er = 200.0
    if emp_type_key == 1:  # Regular (tiered HMO + rice/laundry de minimis)
        base_ben = min(5200.0, 1800.0 + 0.022 * monthly_base)
        benefits = rng.uniform(base_ben * 0.88, base_ben * 1.12)
    elif emp_type_key == 2:  # Probationary (rice allowance only, HMO starts upon regularization)
        benefits = rng.uniform(1000.0, 1800.0)
    else:  # Contractual
        benefits = rng.uniform(0.0, 800.0)
        thirteenth *= 0.85
    return round(thirteenth + sss_er + philhealth_er + pagibig_er + benefits, 2)


def get_tenure_band_key(tenure_months: float) -> int:
    if tenure_months < 3.0:
        return 1
    elif tenure_months < 12.0:
        return 2
    elif tenure_months < 36.0:
        return 3
    else:
        return 4


def get_vacancy_age_bucket(cal_days_open: int):
    """Blueprint Section 1.B aging buckets (calendar days): 0-30, 31-60, 61-90, 90+."""
    if cal_days_open <= 30:
        return "0-30", 1
    elif cal_days_open <= 60:
        return "31-60", 2
    elif cal_days_open <= 90:
        return "61-90", 3
    else:
        return "90+", 4


def bounded_lognormal(rng: np.random.Generator, low: float, high: float, skew: float = 0.35) -> float:
    """Right-skewed realistic draw strictly bounded within [low, high]."""
    raw = rng.lognormal(mean=0.0, sigma=skew)
    lo_n, hi_n = math.exp(-2.0 * skew), math.exp(2.2 * skew)
    norm = max(0.0, min(1.0, (raw - lo_n) / (hi_n - lo_n)))
    return low + norm * (high - low)


# ==============================================================================
# 2. BUILD STATIC & REFERENCE DIMENSIONS
# ==============================================================================
def build_dim_date() -> pd.DataFrame:
    holidays = set()
    for yr in range(CAL_START.year, CAL_END.year + 1):
        holidays.update(get_ph_holidays(yr))

    rows = []
    cur = CAL_START
    month_names = ["", "Jan", "Feb", "Mar", "Apr", "May", "Jun",
                   "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    closed_ym_idx = CLOSED_END.year * 12 + CLOSED_END.month

    while cur <= CAL_END:
        nxt = cur + timedelta(days=1)
        is_hol = 1 if cur in holidays else 0
        is_wd = 1 if (cur.weekday() < 5 and is_hol == 0) else 0
        is_me = 1 if nxt.month != cur.month else 0
        is_we = 1 if cur.weekday() == 4 else 0
        is_closed = 1 if cur <= CLOSED_END else 0
        ym_idx = cur.year * 12 + cur.month
        rel_m = ym_idx - closed_ym_idx
        days_to_fri = (4 - cur.weekday()) % 7
        this_fri = cur + timedelta(days=days_to_fri)
        rel_w = (this_fri - LATEST_CLOSED_FRIDAY).days // 7
        q = (cur.month - 1) // 3 + 1

        rows.append({
            "date_key": date_to_key(cur),
            "full_date": cur.isoformat(),
            "year": cur.year,
            "quarter_number": q,
            "year_quarter": f"{cur.year}-Q{q}",
            "year_quarter_sort": cur.year * 10 + q,
            "month_number": cur.month,
            "month_short": month_names[cur.month],
            "year_month": f"{cur.year}-{cur.month:02d}",
            "year_month_sort": cur.year * 100 + cur.month,
            "is_working_day": is_wd,
            "is_ph_holiday": is_hol,
            "is_month_end": is_me,
            "is_week_end": is_we,
            "is_closed_period": is_closed,
            "relative_month_offset": rel_m,
            "relative_week_offset": rel_w,
        })
        cur = nxt
    return pd.DataFrame(rows)


def build_dim_department() -> pd.DataFrame:
    return pd.DataFrame([
        {
            "department_key": 1, "department_name": "Engineering",
            "business_unit": "Technology",
            "target_total_attrition_rate": 0.130, "target_regrettable_rate": 0.050,
            "target_ttf_working_days": 40, "target_leakage_pct_payroll": 0.115,
        },
        {
            "department_key": 2, "department_name": "Sales & Client Success",
            "business_unit": "Commercial",
            "target_total_attrition_rate": 0.160, "target_regrettable_rate": 0.060,
            "target_ttf_working_days": 34, "target_leakage_pct_payroll": 0.125,
        },
        {
            "department_key": 3, "department_name": "Product & Design",
            "business_unit": "Technology",
            "target_total_attrition_rate": 0.120, "target_regrettable_rate": 0.045,
            "target_ttf_working_days": 42, "target_leakage_pct_payroll": 0.105,
        },
        {
            "department_key": 4, "department_name": "Operations & Delivery",
            "business_unit": "Operations",
            "target_total_attrition_rate": 0.180, "target_regrettable_rate": 0.055,
            "target_ttf_working_days": 26, "target_leakage_pct_payroll": 0.100,
        },
        {
            "department_key": 5, "department_name": "People & Finance",
            "business_unit": "Corporate",
            "target_total_attrition_rate": 0.110, "target_regrettable_rate": 0.040,
            "target_ttf_working_days": 28, "target_leakage_pct_payroll": 0.080,
        },
    ])


def build_dim_location() -> pd.DataFrame:
    return pd.DataFrame([
        {"location_key": 1, "location_name": "Metro Manila", "region": "NCR",
         "pay_differential_min": 0.98, "pay_differential_max": 1.06, "working_days_per_year": 250},
        {"location_key": 2, "location_name": "Cebu", "region": "Central Visayas",
         "pay_differential_min": 0.88, "pay_differential_max": 0.96, "working_days_per_year": 250},
        {"location_key": 3, "location_name": "Cavite", "region": "CALABARZON",
         "pay_differential_min": 0.80, "pay_differential_max": 0.89, "working_days_per_year": 250},
        {"location_key": 4, "location_name": "Remote", "region": "Philippines-Wide",
         "pay_differential_min": 0.90, "pay_differential_max": 1.00, "working_days_per_year": 250},
    ])


def build_dim_employment_type() -> pd.DataFrame:
    return pd.DataFrame([
        {"employment_type_key": 1, "employment_type": "Regular", "employment_type_sort": 1,
         "max_probation_days": 0, "is_benefit_eligible": 1, "statutory_load_mult": 1.20},
        {"employment_type_key": 2, "employment_type": "Probationary", "employment_type_sort": 2,
         "max_probation_days": 180, "is_benefit_eligible": 0, "statutory_load_mult": 1.15},
        {"employment_type_key": 3, "employment_type": "Contractual", "employment_type_sort": 3,
         "max_probation_days": 0, "is_benefit_eligible": 0, "statutory_load_mult": 1.11},
    ])


def build_dim_performance_rating() -> pd.DataFrame:
    return pd.DataFrame([
        {"performance_rating_key": 1, "performance_rating": "Exceeds Expectations",
         "performance_rating_sort": 1, "is_hipo_tier": 1},
        {"performance_rating_key": 2, "performance_rating": "Meets Expectations",
         "performance_rating_sort": 2, "is_hipo_tier": 0},
        {"performance_rating_key": 3, "performance_rating": "Developing / Needs Focus",
         "performance_rating_sort": 3, "is_hipo_tier": 0},
        {"performance_rating_key": 4, "performance_rating": "Below Expectations",
         "performance_rating_sort": 4, "is_hipo_tier": 0},
    ])


def build_dim_tenure_band() -> pd.DataFrame:
    return pd.DataFrame([
        {"tenure_band_key": 1, "tenure_band": "<90 days", "tenure_band_sort": 1, "min_months": 0,  "max_months": 3},
        {"tenure_band_key": 2, "tenure_band": "<1 yr",    "tenure_band_sort": 2, "min_months": 3,  "max_months": 12},
        {"tenure_band_key": 3, "tenure_band": "1-3 yrs",  "tenure_band_sort": 3, "min_months": 12, "max_months": 36},
        {"tenure_band_key": 4, "tenure_band": "3+ yrs",   "tenure_band_sort": 4, "min_months": 36, "max_months": 999},
    ])


def build_dim_scenario_assumptions() -> pd.DataFrame:
    return pd.DataFrame([
        {
            "scenario_key": 1, "scenario_name": "Baseline", "scenario_sort": 1,
            "replacement_cost_mult": 1.00, "vacancy_drag_mult": 1.00,
            "retention_steepness_k": 2.80, "hiring_steepness_k": 2.50,
            "max_attrition_cut_cap": 0.36, "max_ttf_cut_cap": 0.34,
        },
        {
            "scenario_key": 2, "scenario_name": "Optimistic", "scenario_sort": 2,
            "replacement_cost_mult": 0.90, "vacancy_drag_mult": 0.90,
            "retention_steepness_k": 3.40, "hiring_steepness_k": 3.00,
            "max_attrition_cut_cap": 0.44, "max_ttf_cut_cap": 0.42,
        },
        {
            "scenario_key": 3, "scenario_name": "Conservative", "scenario_sort": 3,
            "replacement_cost_mult": 1.15, "vacancy_drag_mult": 1.15,
            "retention_steepness_k": 2.10, "hiring_steepness_k": 1.90,
            "max_attrition_cut_cap": 0.26, "max_ttf_cut_cap": 0.24,
        },
    ])


def build_dim_job_role():
    """
    32 Roles covering all 5 Departments x all 4 Grades.
    CFO-calibrated vacancy costing:
      - daily_cover_cost_php: overtime/contractor cover outlay (~0.30x–0.55x daily loaded payroll)
      - net_daily_margin_php: net unrecovered contribution margin AFTER unpaid salary savings
        (strictly ₱0 for Support roles; realistic ~0.40x–0.90x daily payroll for Revenue/Critical roles).
    """
    # (dept_key, title, family, level, lvl_sort, crit, crit_sort,
    #  sal_min, sal_mid, sal_max, ramp_min, ramp_max, cover_daily, net_margin_daily,
    #  ttf_wd_min, ttf_wd_max, init_hc, growth_2026_target)
    specs = [
        # --- Dept 1: Engineering (8 roles) ---
        (1, "Junior Software Engineer",     "Software Eng",  "Junior",  1, "Revenue-Linked", 2, 34000,  43000,  52000, 2.2, 3.2,  900, 1200, 18, 30, 34, 42),
        (1, "QA Automation Engineer",       "Quality Eng",   "Mid",     2, "Revenue-Linked", 2, 56000,  72000,  90000, 2.8, 4.0, 1400, 1900, 24, 40, 26, 34),
        (1, "Software Engineer",            "Software Eng",  "Mid",     2, "Revenue-Linked", 2, 62000,  79000,  98000, 3.0, 4.5, 1650, 2600, 28, 46, 72, 92),
        (1, "Data Engineer",                "Data & AI",     "Mid",     2, "Critical",       1, 66000,  84000, 102000, 3.2, 4.5, 1800, 3100, 32, 52, 24, 34),
        (1, "Senior Software Engineer",     "Software Eng",  "Senior",  3, "Critical",       1, 110000, 145000, 182000, 4.0, 6.0, 2800, 5600, 46, 76, 58, 78),
        (1, "Cloud Infrastructure Engineer","Platform/SRE",  "Senior",  3, "Critical",       1, 115000, 150000, 185000, 4.2, 6.0, 3000, 6200, 48, 80, 22, 32),
        (1, "Senior Analytics Engineer",    "Data & AI",     "Senior",  3, "Critical",       1, 105000, 138000, 174000, 4.0, 5.5, 2650, 5200, 44, 74, 18, 26),
        (1, "Engineering Manager",          "Eng Leadership","Manager", 4, "Critical",       1, 170000, 212000, 255000, 4.5, 6.5, 3600, 7400, 52, 86, 14, 18),

        # --- Dept 2: Sales & Client Success (7 roles) ---
        (2, "Sales Development Rep (SDR)",  "Inside Sales",  "Junior",  1, "Revenue-Linked", 2, 26000,  33000,  42000, 1.8, 2.8,  750,  950, 15, 28, 38, 50),
        (2, "Client Support Specialist",    "Client Success","Junior",  1, "Support",        3, 25000,  31000,  39000, 1.5, 2.5,  950,    0, 14, 24, 28, 34),
        (2, "Account Executive",            "Direct Sales",  "Mid",     2, "Critical",       1, 52000,  67000,  84000, 3.0, 4.5, 1450, 3800, 26, 44, 42, 54),
        (2, "Customer Success Manager",     "Client Success","Mid",     2, "Revenue-Linked", 2, 48000,  62000,  78000, 2.8, 4.0, 1350, 2500, 24, 40, 34, 44),
        (2, "Enterprise Account Executive", "Direct Sales",  "Senior",  3, "Critical",       1, 95000, 122000, 152000, 4.0, 5.8, 2400, 8800, 46, 76, 24, 44),
        (2, "Solutions Architect (Pre-Sales)","Direct Sales","Senior",  3, "Critical",       1, 92000, 118000, 146000, 3.8, 5.5, 2250, 6400, 42, 70, 12, 20),
        (2, "Sales & CS Manager",           "Commercial Ldr","Manager", 4, "Critical",       1, 138000, 172000, 208000, 4.5, 6.0, 3100, 7800, 48, 80, 10, 14),

        # --- Dept 3: Product & Design (6 roles) ---
        (3, "Associate Product Analyst",    "Product Mgmt",  "Junior",  1, "Revenue-Linked", 2, 35000,  42000,  50000, 2.2, 3.2,  900, 1100, 22, 34, 22, 30),
        (3, "Product Designer (UI/UX)",     "Design",        "Mid",     2, "Revenue-Linked", 2, 56000,  71000,  88000, 3.0, 4.5, 1550, 2400, 36, 56, 34, 48),
        (3, "Product Manager",              "Product Mgmt",  "Mid",     2, "Critical",       1, 62000,  78000,  94000, 3.2, 4.5, 1750, 3300, 38, 58, 30, 46),
        (3, "Senior Product Manager",       "Product Mgmt",  "Senior",  3, "Critical",       1, 100000, 128000, 154000, 4.0, 5.8, 2600, 6000, 50, 82, 22, 38),
        (3, "Staff UX / Design Systems Lead","Design",       "Senior",  3, "Critical",       1, 96000, 120000, 148000, 4.0, 5.5, 2450, 5100, 48, 78, 10, 19),
        (3, "Group Product Manager",        "Product Ldr",   "Manager", 4, "Critical",       1, 148000, 182000, 215000, 4.5, 6.2, 3300, 7000, 54, 88,  8, 13),

        # --- Dept 4: Operations & Delivery (6 roles) ---
        (4, "Delivery Operations Associate","Service Delivery","Junior",1, "Support",        3, 22000,  28000,  35000, 1.2, 2.2,  900,    0, 12, 22, 74, 88),
        (4, "Technical Support Analyst",    "Service Delivery","Junior",1, "Revenue-Linked", 2, 26000,  33000,  40000, 1.8, 2.8, 1050,  650, 14, 26, 48, 60),
        (4, "Operations Specialist",        "Service Delivery","Mid",   2, "Support",        3, 38000,  48000,  60000, 2.0, 3.2, 1500,    0, 18, 32, 46, 56),
        (4, "Project Coordinator / Scrum",  "Delivery Mgmt", "Mid",     2, "Revenue-Linked", 2, 42000,  53000,  66000, 2.2, 3.5, 1600, 1300, 20, 36, 26, 34),
        (4, "Senior Delivery Lead",         "Delivery Mgmt", "Senior",  3, "Revenue-Linked", 2, 64000,  80000,  98000, 2.8, 4.0, 2150, 2300, 28, 46, 22, 28),
        (4, "Delivery Manager",             "Delivery Mgmt", "Manager", 4, "Critical",       1, 100000, 128000, 158000, 3.5, 5.0, 2900, 3900, 36, 60, 12, 16),

        # --- Dept 5: People & Finance (5 roles) ---
        (5, "HR & Payroll Associate",       "People Ops",    "Junior",  1, "Support",        3, 24000,  30000,  38000, 1.2, 2.2,  850,    0, 14, 24, 26, 30),
        (5, "Accounting & Billing Analyst", "Finance",       "Mid",     2, "Support",        3, 42000,  55000,  70000, 2.2, 3.2, 1450,    0, 20, 34, 34, 40),
        (5, "Talent Acquisition Partner",   "People Ops",    "Mid",     2, "Support",        3, 45000,  58000,  72000, 2.2, 3.2, 1550,    0, 22, 36, 18, 24),
        (5, "Senior FP&A / HRBP",           "Finance & HR",  "Senior",  3, "Support",        3, 76000,  98000, 122000, 2.8, 4.0, 2550,    0, 30, 48, 16, 20),
        (5, "People / Finance Manager",     "Corp Leadership","Manager",4, "Support",        3, 120000, 152000, 188000, 3.2, 4.8, 3800,    0, 40, 64, 10, 12),
    ]

    rows, meta = [], {}
    for idx, s in enumerate(specs, start=1):
        (dk, title, fam, lvl, lv_s, crit, cr_s, smin, smid, smax,
         rmin, rmax, cov, mgn, tmin, tmax, ihc, thc) = s
        rows.append({
            "job_role_key": idx, "department_key": dk, "job_title": title,
            "job_family": fam, "job_level": lvl, "job_level_sort": lv_s,
            "role_criticality": crit, "criticality_sort": cr_s,
            "salary_min_php": float(smin), "salary_mid_php": float(smid), "salary_max_php": float(smax),
            "ramp_up_months_min": float(rmin), "ramp_up_months_max": float(rmax),
            "daily_cover_cost_php": float(cov), "net_daily_margin_php": float(mgn),
        })
        meta[idx] = {
            "dept_key": dk, "title": title, "level": lvl, "lvl_sort": lv_s,
            "crit": crit, "smin": smin, "smid": smid, "smax": smax,
            "rmin": rmin, "rmax": rmax, "cov": cov, "mgn": mgn,
            "ttf_min": tmin, "ttf_max": tmax, "init_hc": ihc, "target_hc": thc,
        }
    return pd.DataFrame(rows), meta


def build_dim_manager_team():
    dept_names = {1: "Engineering", 2: "Sales & Client Success", 3: "Product & Design",
                  4: "Operations & Delivery", 5: "People & Finance"}
    loc_names = {1: "Metro Manila", 2: "Cebu", 3: "Cavite", 4: "Remote"}
    loc_codes = {1: "MNL", 2: "CEB", 3: "CAV", 4: "REM"}
    dept_codes = {1: "ENG", 2: "SLS", 3: "PRD", 4: "OPS", 5: "PPL"}

    layout = [
        (1, 1, 5, {3}),       # 5 MNL Eng teams (team #3 stretched)
        (1, 2, 2, set()),     # 2 Cebu Eng
        (1, 3, 1, set()),     # 1 Cavite Eng
        (1, 4, 2, set()),     # 2 Remote Eng -> 10
        (2, 1, 4, set()),     # 4 MNL Sales
        (2, 2, 2, set()),     # 2 Cebu Sales
        (2, 3, 1, set()),     # 1 Cavite Sales
        (2, 4, 1, set()),     # 1 Remote Sales -> 8
        (3, 1, 3, set()),     # 3 MNL Product
        (3, 2, 1, set()),     # 1 Cebu Product
        (3, 4, 1, set()),     # 1 Remote Product -> 5
        (4, 1, 3, set()),     # 3 MNL Ops
        (4, 2, 4, {1, 2}),    # 4 Cebu Ops (2 overloaded outlier teams!)
        (4, 3, 3, {1}),       # 3 Cavite Ops (1 overloaded outlier team!)
        (4, 4, 1, set()),     # 1 Remote Ops -> 11
        (5, 1, 2, set()),     # 2 MNL People/Fin
        (5, 2, 1, set()),     # 1 Cebu People/Fin
        (5, 3, 1, set()),     # 1 Cavite People/Fin -> 4
    ]

    rows, team_meta = [], {}
    tkey = 1
    dept_seq = {d: 1 for d in range(1, 6)}

    for dk, lk, cnt, risk_set in layout:
        for i in range(1, cnt + 1):
            is_outlier = (i in risk_set)
            code = f"{dept_codes[dk]}-{loc_codes[lk]}-{dept_seq[dk]:02d}"
            dept_seq[dk] += 1

            if dk == 4 and is_outlier:
                span, mten, risk_mult = "Overloaded (35+)", "<1 yr", 2.95
            elif dk == 1 and is_outlier:
                span, mten, risk_mult = "Stretched (22-34)", "1-3 yrs", 1.45
            elif dk == 5:
                span, mten, risk_mult = "Small (6-14)", "3+ yrs", 0.85
            else:
                span = "Optimal (12-22)" if (tkey % 3 != 0) else "Small (6-14)"
                mten = "3+ yrs" if (tkey % 2 == 0) else "1-3 yrs"
                risk_mult = 0.62 if dk == 4 else 1.00

            rows.append({
                "manager_team_key": tkey,
                "team_code": code,
                "team_department_label": dept_names[dk],
                "team_location_label": loc_names[lk],
                "span_of_control_band": span,
                "manager_tenure_band": mten,
            })
            team_meta[tkey] = {
                "dept_key": dk, "loc_key": lk, "code": code,
                "is_outlier": is_outlier, "risk_mult": risk_mult,
            }
            tkey += 1

    assert len(rows) == 38
    return pd.DataFrame(rows), team_meta


# ==============================================================================
# 3. CORE SIMULATION ENGINE (JAN 2022 – SEP 2026)
# ==============================================================================
def run_simulation():
    rng = np.random.default_rng(SEED)

    dim_date = build_dim_date()
    dim_department = build_dim_department()
    dim_location = build_dim_location()
    dim_emp_type = build_dim_employment_type()
    dim_perf = build_dim_performance_rating()
    dim_tenure = build_dim_tenure_band()
    dim_scenario = build_dim_scenario_assumptions()
    dim_role, role_meta = build_dim_job_role()
    dim_team, team_meta = build_dim_manager_team()

    wd_dates = [date.fromisoformat(s) for s in dim_date.loc[dim_date["is_working_day"] == 1, "full_date"]]
    wd_index = {d: i for i, d in enumerate(wd_dates)}

    def add_working_days(start_d: date, n_wd: int) -> date:
        cur = start_d
        while cur not in wd_index and cur < CAL_END:
            cur += timedelta(days=1)
        if cur not in wd_index:
            return CAL_END
        idx = min(len(wd_dates) - 1, wd_index[cur] + max(0, n_wd))
        return wd_dates[idx]

    def count_working_days(d1: date, d2: date) -> int:
        if d2 < d1:
            return 0
        lo = bisect.bisect_left(wd_dates, d1)
        hi = bisect.bisect_right(wd_dates, d2)
        return max(0, hi - lo)

    dept_loc_probs = {
        1: [0.50, 0.22, 0.08, 0.20],
        2: [0.60, 0.18, 0.10, 0.12],
        3: [0.64, 0.16, 0.02, 0.18],
        4: [0.28, 0.38, 0.28, 0.06],
        5: [0.62, 0.20, 0.14, 0.04],
    }
    loc_pay_range = {
        int(r["location_key"]): (float(r["pay_differential_min"]), float(r["pay_differential_max"]))
        for _, r in dim_location.iterrows()
    }

    teams_by_dept_loc = {}
    teams_by_dept = {d: [] for d in range(1, 6)}
    for tk, tm in team_meta.items():
        teams_by_dept_loc.setdefault((tm["dept_key"], tm["loc_key"]), []).append(tk)
        teams_by_dept[tm["dept_key"]].append(tk)

    def pick_team(dk: int, lk: int) -> int:
        cand = teams_by_dept_loc.get((dk, lk)) or teams_by_dept[dk]
        return int(rng.choice(cand))

    def sample_salary(rk: int, lk: int) -> float:
        rm = role_meta[rk]
        lo_d, hi_d = loc_pay_range[lk]
        if rm["dept_key"] == 1 and rm["lvl_sort"] >= 3 and lk == 2:
            lo_d, hi_d = 0.93, 0.99
        loc_mult = rng.uniform(lo_d, hi_d)
        raw = bounded_lognormal(rng, rm["smin"], rm["smax"], skew=0.28)
        sal = raw * loc_mult
        return round(max(rm["smin"] * 0.82, min(rm["smax"] * 1.12, sal)), 2)

    def pick_perf_rating(is_new: bool = False) -> int:
        if is_new:
            return int(rng.choice([1, 2, 3, 4], p=[0.14, 0.68, 0.14, 0.04]))
        return int(rng.choice([1, 2, 3, 4], p=[0.21, 0.61, 0.13, 0.05]))

    recruiters_by_dept = {
        1: ["Recruiter A (Tech)", "Recruiter B (Tech)"],
        2: ["Recruiter C (Commercial)", "Recruiter D (Commercial)"],
        3: ["Recruiter A (Tech)", "Recruiter E (Product)"],
        4: ["Recruiter F (Ops Volume)", "Recruiter D (Commercial)"],
        5: ["Recruiter E (Product)", "Recruiter F (Ops Volume)"],
    }

    CHANNELS = ["Internal Mobility", "Referral", "Direct", "Job Board", "Agency"]
    def pick_hire_source(dk: int, lvl_sort: int) -> str:
        if dk == 1:
            probs = {1: [0.06, 0.30, 0.24, 0.34, 0.06], 2: [0.16, 0.32, 0.22, 0.16, 0.14],
                     3: [0.14, 0.28, 0.20, 0.08, 0.30], 4: [0.22, 0.22, 0.18, 0.04, 0.34]}[lvl_sort]
        elif dk == 2:
            probs = {1: [0.04, 0.18, 0.14, 0.60, 0.04], 2: [0.18, 0.28, 0.20, 0.24, 0.10],
                     3: [0.10, 0.26, 0.22, 0.10, 0.32], 4: [0.20, 0.22, 0.20, 0.06, 0.32]}[lvl_sort]
        elif dk == 3:
            probs = {1: [0.04, 0.26, 0.28, 0.36, 0.06], 2: [0.06, 0.24, 0.30, 0.22, 0.18],
                     3: [0.04, 0.20, 0.26, 0.10, 0.40], 4: [0.08, 0.22, 0.24, 0.06, 0.40]}[lvl_sort]
        elif dk == 4:
            probs = {1: [0.03, 0.26, 0.15, 0.54, 0.02], 2: [0.26, 0.28, 0.16, 0.26, 0.04],
                     3: [0.30, 0.26, 0.18, 0.18, 0.08], 4: [0.28, 0.22, 0.22, 0.12, 0.16]}[lvl_sort]
        else:
            probs = {1: [0.06, 0.30, 0.24, 0.38, 0.02], 2: [0.18, 0.32, 0.24, 0.22, 0.04],
                     3: [0.22, 0.30, 0.24, 0.14, 0.10], 4: [0.24, 0.28, 0.22, 0.08, 0.18]}[lvl_sort]
        return str(rng.choice(CHANNELS, p=probs))

    CHAN_TTF_MULT = {
        "Internal Mobility": (0.55, 0.72),
        "Referral":          (0.72, 0.88),
        "Direct":            (0.88, 1.08),
        "Job Board":         (0.95, 1.20),
        "Agency":            (1.05, 1.35),
    }
    CHAN_OFFER_ACC = {
        "Internal Mobility": 0.94,
        "Referral":          0.89,
        "Direct":            0.82,
        "Job Board":         0.78,
        "Agency":            0.80,
    }

    # --------------------------------------------------------------------------
    # A. INITIALIZE WORKFORCE AS OF DEC 31, 2021
    # --------------------------------------------------------------------------
    employees = {}
    next_emp_key = 1
    for rk, rm in role_meta.items():
        dk = rm["dept_key"]
        for _ in range(rm["init_hc"]):
            lk = int(rng.choice([1, 2, 3, 4], p=dept_loc_probs[dk]))
            tk = pick_team(dk, lk)
            days_prior = int(bounded_lognormal(rng, 45, 1750, skew=0.55))
            hdate = date(2021, 12, 31) - timedelta(days=days_prior)
            etk = 2 if (date(2021, 12, 31) - hdate).days < 180 else (3 if rng.random() < (0.10 if dk == 4 else 0.06) else 1)
            sal = round(sample_salary(rk, lk) * 0.88, 2)
            prk = pick_perf_rating(is_new=False)
            orig_src = str(rng.choice(["Referral", "Direct", "Job Board", "Agency"], p=[0.30, 0.25, 0.30, 0.15]))

            employees[next_emp_key] = {
                "employee_key": next_emp_key,
                "employee_code": f"EMP-{next_emp_key:05d}",
                "hire_date": hdate,
                "original_hire_source": orig_src,
                "is_internal_hire": 0,
                "termination_date": None,
                "current_status": "Active",
                "dept_key": dk,
                "job_role_key": rk,
                "location_key": lk,
                "employment_type_key": etk,
                "manager_team_key": tk,
                "performance_rating_key": prk,
                "monthly_base_salary_php": sal,
                "latest_hire_date": hdate,
                "latest_hire_source": orig_src,
            }
            next_emp_key += 1

    # --------------------------------------------------------------------------
    # B. MONTHLY SIMULATION LOOP (JAN 2022 – SEP 2026)
    # --------------------------------------------------------------------------
    closed_months = sorted(dim_date.loc[dim_date["is_closed_period"] == 1, "year_month"].unique())
    month_bounds = {
        ym: (
            date.fromisoformat(dim_date.loc[dim_date["year_month"] == ym, "full_date"].iloc[0]),
            date.fromisoformat(dim_date.loc[dim_date["year_month"] == ym, "full_date"].iloc[-1]),
        )
        for ym in closed_months
    }

    requisitions, hiring_events, separation_events, emp_monthly_rows = [], [], [], []
    next_req_key, next_hire_key, next_sep_key, next_emp_snap_key = 1, 1, 1, 1
    req_seq_by_yr = {}

    # Seed carry-over pipeline from Nov–Dec 2021
    for _ in range(24):
        rk = int(rng.choice(list(role_meta.keys())))
        rm = role_meta[rk]
        dk = rm["dept_key"]
        lk = int(rng.choice([1, 2, 3, 4], p=dept_loc_probs[dk]))
        req_type = "Backfill" if rng.random() < 0.55 else "Growth"
        src = pick_hire_source(dk, rm["lvl_sort"])
        mult_lo, mult_hi = CHAN_TTF_MULT[src]
        ttf_wd = int(round(bounded_lognormal(rng, rm["ttf_min"], rm["ttf_max"], skew=0.35) * rng.uniform(mult_lo, mult_hi)))
        open_d = date(2021, 11, 15) + timedelta(days=int(rng.integers(0, 42)))
        close_d = max(date(2022, 1, 5), add_working_days(open_d, ttf_wd))
        req_seq_by_yr[2021] = req_seq_by_yr.get(2021, 0) + 1
        requisitions.append({
            "requisition_key": next_req_key, "requisition_code": f"REQ-2021-{req_seq_by_yr[2021]:04d}",
            "requisition_type": req_type, "job_role_key": rk, "dept_key": dk, "location_key": lk,
            "employment_type_key": 2 if src != "Internal Mobility" else 1, "hire_source": src,
            "recruiter_name": str(rng.choice(recruiters_by_dept[dk])),
            "open_date": open_d, "planned_close_date": close_d, "close_date": None,
            "working_days_to_fill": ttf_wd, "is_on_hold": False, "hold_start": None, "hold_end": None,
            "backfill_for_separation_key": None, "status": "Open",
        })
        next_req_key += 1

    PH_EXIT_SEASON = {1: 1.48, 2: 1.56, 3: 1.38, 4: 0.98, 5: 0.94, 6: 0.92,
                      7: 1.22, 8: 1.18, 9: 0.96, 10: 0.92, 11: 0.65, 12: 0.58}
    DEPT_BASE_MONTHLY_HAZARD = {1: 0.0138, 2: 0.0155, 3: 0.0088, 4: 0.0185, 5: 0.0078}

    def create_requisition(rk, lk, req_type, open_d, backfill_sep_key=None, delay_boost=1.0):
        nonlocal next_req_key
        rm = role_meta[rk]
        dk = rm["dept_key"]
        src = pick_hire_source(dk, rm["lvl_sort"])
        mult_lo, mult_hi = CHAN_TTF_MULT[src]
        ttf_raw = bounded_lognormal(rng, rm["ttf_min"], rm["ttf_max"], skew=0.38) * rng.uniform(mult_lo, mult_hi) * delay_boost
        ttf_wd = max(8, int(round(ttf_raw)))

        hold_prob = 0.13 if req_type == "Growth" else 0.06
        is_hold = rng.random() < hold_prob
        hold_start, hold_end = None, None
        if is_hold:
            hold_start = open_d + timedelta(days=int(rng.integers(14, 36)))
            hold_end = hold_start + timedelta(days=int(rng.integers(28, 76)))
            planned_close = add_working_days(open_d, ttf_wd + count_working_days(hold_start, hold_end))
        else:
            planned_close = add_working_days(open_d, ttf_wd)

        etk = 1 if src == "Internal Mobility" else (3 if rng.random() < (0.09 if dk == 4 else 0.05) else 2)
        yr = open_d.year
        req_seq_by_yr[yr] = req_seq_by_yr.get(yr, 0) + 1
        req = {
            "requisition_key": next_req_key, "requisition_code": f"REQ-{yr}-{req_seq_by_yr[yr]:04d}",
            "requisition_type": req_type, "job_role_key": rk, "dept_key": dk, "location_key": lk,
            "employment_type_key": etk, "hire_source": src,
            "recruiter_name": str(rng.choice(recruiters_by_dept[dk])),
            "open_date": open_d, "planned_close_date": planned_close, "close_date": None,
            "working_days_to_fill": ttf_wd, "is_on_hold": is_hold, "hold_start": hold_start, "hold_end": hold_end,
            "backfill_for_separation_key": backfill_sep_key, "status": "Open",
        }
        requisitions.append(req)
        next_req_key += 1
        return req

    monthly_hc_by_role_loc = {}

    for m_idx, ym in enumerate(closed_months):
        m_start, m_end = month_bounds[ym]
        yr, mo = m_start.year, m_start.month
        m_wds = [d for d in wd_dates if m_start <= d <= m_end]

        if mo == 2:
            for e in employees.values():
                if e["current_status"] == "Active":
                    e["performance_rating_key"] = pick_perf_rating(is_new=False)
        if mo == 4:
            for e in employees.values():
                if e["current_status"] == "Active" and e["employment_type_key"] == 1:
                    if (m_start - e["hire_date"]).days >= 180:
                        pr = e["performance_rating_key"]
                        bump = {1: rng.uniform(0.055, 0.095), 2: rng.uniform(0.035, 0.060),
                                3: rng.uniform(0.015, 0.030), 4: 0.0}[pr]
                        e["monthly_base_salary_php"] = round(e["monthly_base_salary_php"] * (1.0 + bump), 2)

        for e in employees.values():
            if e["current_status"] == "Active" and e["employment_type_key"] == 2:
                if (m_end - e["hire_date"]).days >= 180:
                    e["employment_type_key"] = 1

        # Separations during month m
        active_keys = [k for k, e in employees.items() if e["current_status"] == "Active"]
        yr_pressure = 1.0 + 0.045 * (yr - 2022)

        for ek in active_keys:
            e = employees[ek]
            dk, rk, tk = e["dept_key"], e["job_role_key"], e["manager_team_key"]
            rm, tm = role_meta[rk], team_meta[tk]
            ten_m = max(0.2, (m_end - e["hire_date"]).days / 30.4375)
            days_since_role_move = (m_end - e["latest_hire_date"]).days

            p_exit = DEPT_BASE_MONTHLY_HAZARD[dk] * PH_EXIT_SEASON[mo]

            # Freshly internally promoted/transferred staff almost never quit inside 120 days!
            if e["latest_hire_source"] == "Internal Mobility" and days_since_role_move <= 120:
                p_exit *= 0.14

            # Archetype 1: Engineering 18-36m poaching cliff in Mid/Senior
            elif dk == 1:
                if ten_m < 3.5:
                    p_exit *= 0.35
                elif 14.0 <= ten_m <= 40.0 and rm["lvl_sort"] in (2, 3):
                    p_exit *= 1.90 * yr_pressure
                elif rm["lvl_sort"] == 4:
                    p_exit *= 0.65
                if e["performance_rating_key"] == 1:
                    p_exit *= 1.25

            # Archetype 2: Sales Split-Grade (SDR Job-Board 90d churn vs Ent AE healthy retention)
            elif dk == 2:
                if rm["title"] == "Sales Development Rep (SDR)" and ten_m < 3.0:
                    p_exit = 0.068 if e["latest_hire_source"] == "Job Board" else 0.016
                elif rm["title"] == "Enterprise Account Executive":
                    p_exit *= (0.20 if ten_m < 4.0 else 0.85)
                elif ten_m < 3.5:
                    p_exit *= 0.42
                elif rm["lvl_sort"] == 2 and 12.0 <= ten_m <= 36.0:
                    p_exit *= 1.55 * yr_pressure
                    if e["performance_rating_key"] == 1:
                        p_exit *= 1.30

            # Archetype 3: Product & Design (low attrition & strong onboarding; pure growth bottleneck)
            elif dk == 3:
                if ten_m < 4.0:
                    p_exit *= 0.15
                elif rm["lvl_sort"] >= 3:
                    p_exit *= 0.85

            # Archetype 4: Ops & Delivery (3 overloaded outlier teams drive >55% of regrettable exits!)
            elif dk == 4:
                p_exit *= tm["risk_mult"]
                if ten_m < 3.5:
                    p_exit *= (0.95 if e["latest_hire_source"] == "Job Board" else 0.45)
                elif rm["lvl_sort"] == 1:
                    p_exit *= 1.15

            # Archetype 5: People & Finance (healthy control group)
            elif dk == 5:
                if ten_m < 3.5:
                    p_exit *= 0.30

            # Universal performance & channel stickiness modifiers
            if e["performance_rating_key"] == 4:
                p_exit *= 2.25
            if ten_m < 12.0:
                if e["latest_hire_source"] == "Referral":
                    p_exit *= 0.55
                elif e["latest_hire_source"] == "Agency" and ten_m < 3.5:
                    p_exit *= 0.58

            if rng.random() < min(0.22, p_exit):
                exit_d = m_wds[int(rng.integers(0, len(m_wds)))]
                if (exit_d - e["hire_date"]).days < 14:
                    continue

                pr = e["performance_rating_key"]
                invol_prob = 0.62 if pr == 4 else (0.26 if pr == 3 else 0.06)
                if dk == 2 and rm["title"] == "Sales Development Rep (SDR)" and ten_m < 3.5:
                    invol_prob = 0.28
                exit_type = "Involuntary" if rng.random() < invol_prob else "Voluntary"

                if exit_type == "Involuntary":
                    reason = "Performance/Restructuring"
                else:
                    if dk == 1:
                        reason = str(rng.choice(
                            ["Compensation", "Career Growth", "Manager/Leadership", "Workload/Burnout", "Relocation"],
                            p=[0.44, 0.30, 0.08, 0.11, 0.07]))
                    elif dk == 2:
                        reason = str(rng.choice(
                            ["Compensation", "Career Growth", "Manager/Leadership", "Workload/Burnout", "Relocation"],
                            p=[0.34, 0.24, 0.14, 0.21, 0.07]))
                    elif dk == 4 and tm["is_outlier"]:
                        reason = str(rng.choice(
                            ["Compensation", "Career Growth", "Manager/Leadership", "Workload/Burnout", "Relocation"],
                            p=[0.10, 0.08, 0.48, 0.30, 0.04]))
                    elif dk == 4:
                        reason = str(rng.choice(
                            ["Compensation", "Career Growth", "Manager/Leadership", "Workload/Burnout", "Relocation"],
                            p=[0.32, 0.24, 0.14, 0.18, 0.12]))
                    else:
                        reason = str(rng.choice(
                            ["Compensation", "Career Growth", "Manager/Leadership", "Workload/Burnout", "Relocation"],
                            p=[0.28, 0.32, 0.12, 0.12, 0.16]))

                if exit_type == "Voluntary":
                    if pr == 1:
                        is_reg = 1
                    elif dk == 4 and tm["is_outlier"] and pr == 2 and rng.random() < 0.45:
                        is_reg = 1
                    elif dk != 4 and pr == 2 and rm["crit"] == "Critical" and rng.random() < 0.30:
                        is_reg = 1
                    else:
                        is_reg = 0
                else:
                    is_reg = 0

                is_addr = 1 if reason in ("Compensation", "Career Growth", "Manager/Leadership", "Workload/Burnout") else 0
                exact_ten_m = max(0.5, (exit_d - e["hire_date"]).days / 30.4375)
                e["termination_date"] = exit_d
                e["current_status"] = "Separated"

                separation_events.append({
                    "separation_key": next_sep_key, "exit_date": exit_d,
                    "exit_date_key": date_to_key(exit_d), "employee_key": ek,
                    "job_role_key": rk, "location_key": e["location_key"],
                    "employment_type_key": e["employment_type_key"], "manager_team_key": tk,
                    "performance_rating_key": pr, "tenure_band_key": get_tenure_band_key(exact_ten_m),
                    "exit_type": exit_type, "exit_reason": reason,
                    "is_regrettable_flag": is_reg, "is_addressable_flag": is_addr,
                    "tenure_years": round(exact_ten_m / 12.0, 2),
                    "monthly_base_at_exit": e["monthly_base_salary_php"],
                })

                bf_prob = 0.94 if rm["crit"] != "Support" else 0.84
                if rng.random() < bf_prob:
                    req_open = max(CAL_START, exit_d + timedelta(days=int(rng.integers(-6, 6))))
                    if req_open <= CLOSED_END:
                        d_boost = 1.42 if (yr == 2026 and mo >= 5 and ((dk == 1 and rm["lvl_sort"] >= 3) or rm["title"] in ("Enterprise Account Executive", "Solutions Architect (Pre-Sales)"))) else (1.24 if (yr >= 2025 and ((dk == 1 and rm["lvl_sort"] >= 3) or rm["title"] == "Enterprise Account Executive")) else 1.0)
                        create_requisition(rk, e["location_key"], "Backfill", req_open, backfill_sep_key=next_sep_key, delay_boost=d_boost)

                next_sep_key += 1

        # Open approved Growth requisitions
        frac = (m_idx + 1) / len(closed_months)
        active_by_role = {}
        for e in employees.values():
            if e["current_status"] == "Active":
                active_by_role[e["job_role_key"]] = active_by_role.get(e["job_role_key"], 0) + 1
        open_reqs_by_role = {}
        for r in requisitions:
            if r["status"] == "Open":
                open_reqs_by_role[r["job_role_key"]] = open_reqs_by_role.get(r["job_role_key"], 0) + 1

        for rk, rm in role_meta.items():
            dk = rm["dept_key"]
            desired = rm["init_hc"] + (rm["target_hc"] - rm["init_hc"]) * frac
            if dk == 3 and yr >= 2025:
                desired += (rm["target_hc"] - rm["init_hc"]) * 0.16 * ((m_idx - 35) / 22.0)
            if rm["title"] == "Enterprise Account Executive" and yr >= 2025:
                desired += 6.0 * ((m_idx - 35) / 22.0)
            if rm["title"] == "Senior Software Engineer" and yr >= 2025:
                desired += 4.0 * ((m_idx - 35) / 22.0)

            cur_pipeline = active_by_role.get(rk, 0) + open_reqs_by_role.get(rk, 0)
            gap = int(round(desired - cur_pipeline))
            for _ in range(max(0, min(gap, 3))):
                lk = int(rng.choice([1, 2, 3, 4], p=dept_loc_probs[dk]))
                open_d = m_wds[int(rng.integers(0, len(m_wds)))]
                d_boost = 1.45 if (yr == 2026 and mo >= 5 and (dk == 3 or rm["title"] in ("Enterprise Account Executive", "Senior Software Engineer", "Cloud Infrastructure Engineer", "Solutions Architect (Pre-Sales)"))) else (1.30 if (yr >= 2025 and (dk == 3 or rm["title"] in ("Enterprise Account Executive", "Senior Software Engineer", "Cloud Infrastructure Engineer"))) else 1.0)
                if mo == 12:
                    d_boost *= 1.18
                create_requisition(rk, lk, "Growth", open_d, backfill_sep_key=None, delay_boost=d_boost)

        # Complete requisitions closing in month m
        for req in requisitions:
            if req["status"] != "Open":
                continue
            if req["planned_close_date"] <= m_end:
                close_d = max(m_start, req["planned_close_date"])
                if close_d > CLOSED_END:
                    continue
                req["close_date"] = close_d
                req["status"] = "Closed"

                rk, lk, src = req["job_role_key"], req["location_key"], req["hire_source"]
                rm = role_meta[rk]
                dk = rm["dept_key"]
                is_int = 1 if src == "Internal Mobility" else 0

                hired_emp_key = None
                if is_int == 1:
                    cands = [
                        k for k, e in employees.items()
                        if e["current_status"] == "Active" and e["dept_key"] == dk
                        and role_meta[e["job_role_key"]]["lvl_sort"] <= rm["lvl_sort"]
                        and e["job_role_key"] != rk and (close_d - e["hire_date"]).days >= 300
                    ]
                    if cands:
                        hired_emp_key = int(rng.choice(cands))
                        emp = employees[hired_emp_key]
                        old_rk = emp["job_role_key"]
                        emp["job_role_key"] = rk
                        emp["location_key"] = lk
                        emp["manager_team_key"] = pick_team(dk, lk)
                        emp["employment_type_key"] = 1
                        new_sal = max(emp["monthly_base_salary_php"] * rng.uniform(1.08, 1.18), rm["smin"] * loc_pay_range[lk][0])
                        emp["monthly_base_salary_php"] = round(min(new_sal, rm["smax"] * 1.05), 2)
                        emp["latest_hire_date"] = close_d
                        emp["latest_hire_source"] = "Internal Mobility"
                        if rng.random() < 0.70 and close_d <= CLOSED_END:
                            create_requisition(old_rk, emp["location_key"], "Backfill", close_d, backfill_sep_key=None)
                    else:
                        is_int, src, req["hire_source"] = 0, "Referral", "Referral"

                if is_int == 0:
                    sal = sample_salary(rk, lk)
                    hired_emp_key = next_emp_key
                    employees[hired_emp_key] = {
                        "employee_key": hired_emp_key, "employee_code": f"EMP-{hired_emp_key:05d}",
                        "hire_date": close_d, "original_hire_source": src, "is_internal_hire": 0,
                        "termination_date": None, "current_status": "Active",
                        "dept_key": dk, "job_role_key": rk, "location_key": lk,
                        "employment_type_key": req["employment_type_key"],
                        "manager_team_key": pick_team(dk, lk),
                        "performance_rating_key": pick_perf_rating(is_new=True),
                        "monthly_base_salary_php": sal,
                        "latest_hire_date": close_d, "latest_hire_source": src,
                    }
                    next_emp_key += 1

                emp = employees[hired_emp_key]
                ann_base = emp["monthly_base_salary_php"] * 12.0
                emp_burden = calc_ph_employer_burden(emp["monthly_base_salary_php"], emp["employment_type_key"], rng)
                monthly_loaded = emp["monthly_base_salary_php"] + emp_burden

                if src == "Internal Mobility":
                    cash_rec = round(rng.uniform(8000, 22000), 2)
                elif src == "Referral":
                    ref_band = {1: (18000, 28000), 2: (28000, 44000), 3: (42000, 62000), 4: (50000, 72000)}[rm["lvl_sort"]]
                    cash_rec = round(rng.uniform(*ref_band), 2)
                elif src == "Direct":
                    dir_band = {1: (26000, 44000), 2: (38000, 62000), 3: (52000, 82000), 4: (60000, 92000)}[rm["lvl_sort"]]
                    cash_rec = round(rng.uniform(*dir_band), 2)
                elif src == "Job Board":
                    jb_band = {1: (20000, 34000), 2: (28000, 46000), 3: (36000, 58000), 4: (42000, 64000)}[rm["lvl_sort"]]
                    cash_rec = round(rng.uniform(*jb_band), 2)
                else:
                    cash_rec = round(ann_base * rng.uniform(0.16, 0.28), 2)

                onb_band = {1: (20000, 38000), 2: (36000, 64000), 3: (55000, 95000), 4: (68000, 115000)}[rm["lvl_sort"]]
                cash_onb = round(rng.uniform(*onb_band) * (0.55 if is_int else 1.0), 2)

                # Ramp productivity deficit: 42%–58% deficit over sampled ramp_up_months (internal = 50% shorter)
                ramp_m = rng.uniform(rm["rmin"], rm["rmax"]) * (0.50 if is_int else 1.0)
                avg_prod = rng.uniform(0.42, 0.58)
                ramp_cost = round(monthly_loaded * ramp_m * (1.0 - avg_prod), 2)
                tot_hire_cost = round(cash_rec + cash_onb + ramp_cost, 2)

                acc_p = CHAN_OFFER_ACC[src]
                offers_made = 1
                while rng.random() > acc_p and offers_made < 4:
                    offers_made += 1

                cal_ttf = max(5, (close_d - req["open_date"]).days)
                wd_ttf = max(4, count_working_days(req["open_date"], close_d))

                hiring_events.append({
                    "hire_key": next_hire_key, "hire_date": close_d,
                    "hire_date_key": date_to_key(close_d), "requisition_key": req["requisition_key"],
                    "employee_key": hired_emp_key, "job_role_key": rk, "location_key": lk,
                    "employment_type_key": emp["employment_type_key"], "hire_source": src,
                    "is_internal_fill": is_int, "working_days_to_fill": wd_ttf,
                    "calendar_days_to_fill": cal_ttf, "offers_made": offers_made, "offers_accepted": 1,
                    "cash_recruiting_cost_php": cash_rec, "cash_onboarding_cost_php": cash_onb,
                    "ramp_up_productivity_cost_php": ramp_cost, "total_hiring_cost_php": tot_hire_cost,
                    "is_90d_eligible": 1 if close_d <= (CLOSED_END - timedelta(days=90)) else 0,
                    "left_within_90d_flag": 0,
                    "is_12m_eligible": 1 if close_d <= (CLOSED_END - timedelta(days=365)) else 0,
                    "left_within_12m_flag": 0,
                })
                next_hire_key += 1

        # Month-end Employee Snapshot
        snap_dk = date_to_key(m_end)
        ret_season = 1.45 if mo in (4, 5, 11, 12) else (1.10 if mo in (6, 9) else 0.78)
        dept_ret_band = {1: (0.026, 0.044), 2: (0.024, 0.040), 3: (0.022, 0.034),
                         4: (0.013, 0.021), 5: (0.021, 0.032)}

        for ek, e in employees.items():
            if e["current_status"] != "Active":
                continue
            dk, rk, lk, etk = e["dept_key"], e["job_role_key"], e["location_key"], e["employment_type_key"]
            ten_m = round(max(0.1, (m_end - e["hire_date"]).days / 30.4375), 1)
            base_sal = e["monthly_base_salary_php"]
            burden = calc_ph_employer_burden(base_sal, etk, rng)
            tot_pay = round(base_sal + burden, 2)

            r_lo, r_hi = dept_ret_band[dk]
            perf_mult = 1.35 if e["performance_rating_key"] == 1 else (0.95 if e["performance_rating_key"] == 2 else 0.55)
            et_mult = 1.0 if etk == 1 else 0.40
            ret_spend = round(tot_pay * rng.uniform(r_lo, r_hi) * ret_season * perf_mult * et_mult, 2)

            emp_monthly_rows.append({
                "emp_snapshot_key": next_emp_snap_key, "snapshot_date_key": snap_dk,
                "employee_key": ek, "job_role_key": rk, "location_key": lk,
                "employment_type_key": etk, "manager_team_key": e["manager_team_key"],
                "performance_rating_key": e["performance_rating_key"],
                "tenure_band_key": get_tenure_band_key(ten_m),
                "monthly_base_salary_php": base_sal, "monthly_employer_burden_php": burden,
                "monthly_total_payroll_php": tot_pay, "monthly_retention_spend_php": ret_spend,
                "tenure_months": ten_m, "is_high_performer": 1 if e["performance_rating_key"] == 1 else 0,
            })
            next_emp_snap_key += 1
            monthly_hc_by_role_loc[(snap_dk, rk, lk)] = monthly_hc_by_role_loc.get((snap_dk, rk, lk), 0) + 1

    # --------------------------------------------------------------------------
    # C. EXACT COHORT FLAGS & AGENCY 90-DAY REFUND CREDIT
    # --------------------------------------------------------------------------
    df_hiring = pd.DataFrame(hiring_events)
    df_sep = pd.DataFrame(separation_events)
    term_map = {ek: e["termination_date"] for ek, e in employees.items() if e["termination_date"] is not None}

    for idx, row in df_hiring.iterrows():
        ek, hd = int(row["employee_key"]), row["hire_date"]
        td = term_map.get(ek)
        if td is not None and td >= hd:
            days_stayed = (td - hd).days
            if row["is_90d_eligible"] == 1 and days_stayed <= 90:
                df_hiring.at[idx, "left_within_90d_flag"] = 1
                if row["hire_source"] == "Agency":
                    refunded_rec = round(row["cash_recruiting_cost_php"] * 0.25, 2)
                    df_hiring.at[idx, "cash_recruiting_cost_php"] = refunded_rec
                    df_hiring.at[idx, "total_hiring_cost_php"] = round(
                        refunded_rec + row["cash_onboarding_cost_php"] + row["ramp_up_productivity_cost_php"], 2
                    )
            if row["is_12m_eligible"] == 1 and days_stayed <= 365:
                df_hiring.at[idx, "left_within_12m_flag"] = 1

    # --------------------------------------------------------------------------
    # D. RECONCILED REPLACEMENT COST IN fact_separation
    # --------------------------------------------------------------------------
    ext_hires = df_hiring[df_hiring["is_internal_fill"] == 0]
    role_ext_stats = ext_hires.groupby("job_role_key").agg(
        avg_rec=("cash_recruiting_cost_php", "mean"),
        avg_onb=("cash_onboarding_cost_php", "mean"),
        avg_ramp=("ramp_up_productivity_cost_php", "mean"),
    ).to_dict("index")
    g_rec = float(ext_hires["cash_recruiting_cost_php"].mean())
    g_onb = float(ext_hires["cash_onboarding_cost_php"].mean())
    g_ramp = float(ext_hires["ramp_up_productivity_cost_php"].mean())

    sep_final_rows = []
    for _, row in df_sep.iterrows():
        rk = int(row["job_role_key"])
        st = role_ext_stats.get(rk, {"avg_rec": g_rec, "avg_onb": g_onb, "avg_ramp": g_ramp})
        ann_base = float(row["monthly_base_at_exit"]) * 12.0
        offb = round(ann_base * rng.uniform(0.025, 0.055), 2)
        exp_rec = round(st["avg_rec"] * rng.uniform(0.86, 1.14), 2)
        exp_onb = round(st["avg_onb"] * rng.uniform(0.88, 1.12), 2)
        exp_ramp = round(st["avg_ramp"] * rng.uniform(0.86, 1.14), 2)
        tot_rep = round(offb + exp_rec + exp_onb + exp_ramp, 2)

        sep_final_rows.append({
            "separation_key": int(row["separation_key"]), "exit_date_key": int(row["exit_date_key"]),
            "employee_key": int(row["employee_key"]), "job_role_key": rk,
            "location_key": int(row["location_key"]), "employment_type_key": int(row["employment_type_key"]),
            "manager_team_key": int(row["manager_team_key"]), "performance_rating_key": int(row["performance_rating_key"]),
            "tenure_band_key": int(row["tenure_band_key"]), "exit_type": row["exit_type"],
            "exit_reason": row["exit_reason"], "is_regrettable_flag": int(row["is_regrettable_flag"]),
            "is_addressable_flag": int(row["is_addressable_flag"]), "tenure_years": float(row["tenure_years"]),
            "cash_offboarding_cost_php": offb, "expected_cash_backfill_cost_php": exp_rec,
            "expected_onboarding_cost_php": exp_onb, "expected_ramp_up_cost_php": exp_ramp,
            "total_replacement_cost_php": tot_rep,
        })
    fact_separation = pd.DataFrame(sep_final_rows)

    # --------------------------------------------------------------------------
    # E. WEEKLY VACANCY SNAPSHOTS -> fact_vacancy_weekly
    # --------------------------------------------------------------------------
    closed_fridays = [
        date.fromisoformat(s)
        for s in dim_date.loc[(dim_date["is_week_end"] == 1) & (dim_date["is_closed_period"] == 1), "full_date"]
    ]
    vac_rows, next_vac_key = [], 1

    for req in requisitions:
        rk, lk = req["job_role_key"], req["location_key"]
        rm = role_meta[rk]
        lo_d, hi_d = loc_pay_range[lk]
        loc_mid = (lo_d + hi_d) / 2.0
        req_daily_cov = round(rm["cov"] * loc_mid * rng.uniform(0.92, 1.08), 2)
        req_daily_opp = 0.0 if rm["crit"] == "Support" else round(rm["mgn"] * loc_mid * rng.uniform(0.90, 1.10), 2)

        open_d, close_d = req["open_date"], req["close_date"]
        if close_d is not None and close_d <= CLOSED_END:
            req["final_status"] = "Closed"
        elif req["is_on_hold"] and req["hold_start"] <= LATEST_CLOSED_FRIDAY <= req["hold_end"]:
            req["final_status"] = "On Hold"
        elif (req["planned_close_date"] - LATEST_CLOSED_FRIDAY).days <= 12:
            req["final_status"] = "Offer Extended"
        else:
            req["final_status"] = "Open"

        for fri in closed_fridays:
            if fri < open_d or (close_d is not None and close_d <= fri):
                continue
            eff_start = max(open_d, fri - timedelta(days=6))
            wd_in_week = min(5, count_working_days(eff_start, fri))
            if wd_in_week <= 0:
                continue

            cum_wd = max(1, count_working_days(open_d, fri))
            cal_age = max(1, (fri - open_d).days)
            bkt_lbl, bkt_sort = get_vacancy_age_bucket(cal_age)

            if req["is_on_hold"] and req["hold_start"] <= fri <= req["hold_end"]:
                v_status, is_active = "On Hold", 0
            elif (req["planned_close_date"] - fri).days <= 12:
                v_status, is_active = "Offer Extended", 1
            else:
                v_status, is_active = "Open", 1

            # Blueprint Critical Vacancy: Active + open > 60 calendar days (in 61-90 or 90+ bucket) + Non-Support!
            is_crit = 1 if (is_active == 1 and cal_age > 60 and rm["crit"] != "Support") else 0
            weekly_drag = 0.0 if is_active == 0 else round(wd_in_week * (req_daily_cov + req_daily_opp), 2)

            vac_rows.append({
                "vacancy_snapshot_key": next_vac_key, "snapshot_date_key": date_to_key(fri),
                "requisition_key": req["requisition_key"], "job_role_key": rk, "location_key": lk,
                "employment_type_key": req["employment_type_key"], "vacancy_status": v_status,
                "working_days_open_in_week": int(wd_in_week), "cumulative_working_days_open": int(cum_wd),
                "vacancy_age_bucket": bkt_lbl, "vacancy_age_bucket_sort": int(bkt_sort),
                "is_active_burn_flag": int(is_active), "is_critical_vacancy_flag": int(is_crit),
                "daily_cash_cover_cost_php": req_daily_cov, "daily_opportunity_risk_php": req_daily_opp,
                "weekly_vacancy_drag_php": weekly_drag,
            })
            next_vac_key += 1

    fact_vacancy_weekly = pd.DataFrame(vac_rows)

    # --------------------------------------------------------------------------
    # F. BUILD fact_headcount_plan_monthly (7,680 ROWS)
    # --------------------------------------------------------------------------
    all_month_ends = dim_date.loc[dim_date["is_month_end"] == 1, ["date_key", "year", "month_number", "is_closed_period"]]
    fact_emp_monthly = pd.DataFrame(emp_monthly_rows)
    actual_pay_map = fact_emp_monthly.groupby(["snapshot_date_key", "job_role_key", "location_key"])["monthly_total_payroll_php"].sum().to_dict()
    dept_target_leak = dict(zip(dim_department["department_key"], dim_department["target_leakage_pct_payroll"]))
    last_closed_dk = date_to_key(CLOSED_END)

    plan_rows, next_plan_key = [], 1
    for _, mrow in all_month_ends.iterrows():
        dk_date, yr, mo, is_cl = int(mrow["date_key"]), int(mrow["year"]), int(mrow["month_number"]), int(mrow["is_closed_period"])
        ref_dk = dk_date if is_cl == 1 else last_closed_dk

        for rk, rm in role_meta.items():
            dkey = rm["dept_key"]
            for lk in (1, 2, 3, 4):
                act_hc = monthly_hc_by_role_loc.get((ref_dk, rk, lk), 0)
                # Realistic approved expansion seat deficits matching our 5 department archetypes:
                # Product (~10-12% deficit), Sales (~6-8% deficit in Ent AE/SA/AE), Eng (~4-5% in Sr/Mid), Ops (~2%), P&F (~1%)
                extra_seats = 0
                if yr >= 2025:
                    if dkey == 3 and lk in (1, 4):
                        extra_seats = 2 if rm["lvl_sort"] >= 2 else 1
                    elif dkey == 2 and rm["title"] in ("Enterprise Account Executive", "Solutions Architect (Pre-Sales)", "Account Executive") and lk in (1, 2, 4):
                        extra_seats = 4 if (rm["title"] == "Enterprise Account Executive" and lk == 1) else (2 if lk in (1, 2) else 1)
                    elif dkey == 1 and rm["lvl_sort"] in (2, 3) and lk in (1, 2):
                        extra_seats = 2 if (rm["title"] == "Senior Software Engineer" and lk == 1) else 1
                    elif dkey == 4 and rm["lvl_sort"] in (2, 3) and lk in (2, 3) and mo >= 7:
                        extra_seats = 1
                elif act_hc > 0 and rng.random() < 0.06:
                    extra_seats = 1

                plan_hc = act_hc + extra_seats
                growth_seats = extra_seats if (mo in (1, 4, 7, 10) and extra_seats > 0) else 0
                act_pay = actual_pay_map.get((ref_dk, rk, lk), 0.0)
                if act_pay == 0.0 and plan_hc > 0:
                    act_pay = plan_hc * rm["smid"] * 1.18

                hir_bud = round(max(0.0, act_pay * rng.uniform(0.032, 0.055) + growth_seats * rm["smid"] * 1.25), 2)
                ret_bud = round(act_pay * rng.uniform(0.020, 0.034), 2)
                leak_ceil = round(act_pay * dept_target_leak[dkey] * rng.uniform(0.96, 1.04), 2)

                plan_rows.append({
                    "plan_snapshot_key": next_plan_key, "snapshot_date_key": dk_date,
                    "job_role_key": rk, "location_key": lk,
                    "approved_headcount_plan": int(plan_hc), "approved_growth_seats": int(growth_seats),
                    "hiring_budget_php": hir_bud, "retention_budget_php": ret_bud,
                    "leakage_budget_ceiling_php": leak_ceil,
                })
                next_plan_key += 1

    fact_headcount_plan = pd.DataFrame(plan_rows)

    # --------------------------------------------------------------------------
    # G. FINALIZE dim_employee_profile & dim_requisition
    # --------------------------------------------------------------------------
    dim_employee_profile = pd.DataFrame([
        {
            "employee_key": ek, "employee_code": e["employee_code"],
            "hire_year_month": e["hire_date"].strftime("%Y-%m"),
            "original_hire_source": e["original_hire_source"],
            "is_internal_hire": int(e["is_internal_hire"]),
            "termination_year_month": e["termination_date"].strftime("%Y-%m") if e["termination_date"] else "",
            "current_status": e["current_status"],
        }
        for ek, e in sorted(employees.items())
    ])

    req_rows = []
    for r in requisitions:
        if r["open_date"] > CLOSED_END:
            continue
        is_closed = (r["close_date"] is not None and r["close_date"] <= CLOSED_END)
        fill_ch = ("Internal" if r["hire_source"] == "Internal Mobility" else "External") if is_closed else "Open"
        req_rows.append({
            "requisition_key": int(r["requisition_key"]), "requisition_code": r["requisition_code"],
            "requisition_type": r["requisition_type"], "fill_channel_type": fill_ch,
            "current_status": r["final_status"], "recruiter_name": r["recruiter_name"],
            "open_date_key": date_to_key(r["open_date"]),
            "close_date_key": date_to_key(r["close_date"]) if is_closed else "",
            "backfill_for_separation_key": int(r["backfill_for_separation_key"]) if r["backfill_for_separation_key"] is not None else "",
        })
    dim_requisition = pd.DataFrame(req_rows)
    fact_hiring = df_hiring.drop(columns=["hire_date"])

    # --------------------------------------------------------------------------
    # H. EXPORT ALL 16 GOLD CSVs + ZIP ARCHIVE
    # --------------------------------------------------------------------------
    tables = {
        "dim_date": dim_date, "dim_department": dim_department, "dim_job_role": dim_role,
        "dim_location": dim_location, "dim_employment_type": dim_emp_type, "dim_manager_team": dim_team,
        "dim_performance_rating": dim_perf, "dim_tenure_band": dim_tenure,
        "dim_employee_profile": dim_employee_profile, "dim_requisition": dim_requisition,
        "dim_scenario_assumptions": dim_scenario,
        "fact_headcount_plan_monthly": fact_headcount_plan,
        "fact_employee_monthly": fact_emp_monthly, "fact_hiring": fact_hiring,
        "fact_vacancy_weekly": fact_vacancy_weekly, "fact_separation": fact_separation,
    }

    os.makedirs(OUTPUT_DIR, exist_ok=True)
    with zipfile.ZipFile(ZIP_PATH, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for name, df in tables.items():
            csv_path = os.path.join(OUTPUT_DIR, f"{name}.csv")
            df.to_csv(csv_path, index=False)
            zf.write(csv_path, arcname=f"{name}.csv")

    print("=" * 78)
    print(f"NORTHSTAR WORKFORCE ECONOMICS GOLD EXPORT COMPLETE -> {ZIP_PATH}")
    print("=" * 78)
    for name, df in tables.items():
        print(f"  {name:<30} | {len(df):>7,} rows | {len(df.columns):>2} cols")
    print("=" * 78)
    return tables


if __name__ == "__main__":
    run_simulation()
