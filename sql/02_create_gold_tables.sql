/*=============================================================================
  02_create_gold_tables.sql
  Northstar Digital Services — Workforce Economics
  Creates all 16 [gold] dimension and fact tables (11 dims + 5 facts)
  with primary keys and all 31 active foreign key constraints.
=============================================================================*/

USE NorthstarWorkforce;
GO

IF SCHEMA_ID(N'gold') IS NULL
    EXEC(N'CREATE SCHEMA gold AUTHORIZATION dbo;');
GO

-- ============================================================================
-- 1. DIMENSION TABLES (11)
-- ============================================================================

IF OBJECT_ID(N'gold.dim_date', N'U') IS NULL
BEGIN
    CREATE TABLE gold.dim_date
    (
        date_key               INT       NOT NULL,
        full_date              DATE      NOT NULL,
        [year]                 SMALLINT  NOT NULL,
        quarter_number         TINYINT   NOT NULL,
        year_quarter           CHAR(7)   NOT NULL,
        year_quarter_sort      INT       NOT NULL,
        month_number           TINYINT   NOT NULL,
        month_short            CHAR(3)   NOT NULL,
        year_month             CHAR(7)   NOT NULL,
        year_month_sort        INT       NOT NULL,
        is_working_day         BIT       NOT NULL,
        is_ph_holiday          BIT       NOT NULL,
        is_month_end           BIT       NOT NULL,
        is_week_end            BIT       NOT NULL,
        is_closed_period       BIT       NOT NULL,
        relative_month_offset  SMALLINT  NOT NULL,
        relative_week_offset   SMALLINT  NOT NULL,
        CONSTRAINT PK_gold_dim_date PRIMARY KEY (date_key),
        CONSTRAINT UQ_gold_dim_date_full_date UNIQUE (full_date)
    );
END;
GO

IF OBJECT_ID(N'gold.dim_department', N'U') IS NULL
BEGIN
    CREATE TABLE gold.dim_department
    (
        department_key               INT            NOT NULL,
        department_name              NVARCHAR(100)  NOT NULL,
        business_unit                NVARCHAR(100)  NOT NULL,
        target_total_attrition_rate  DECIMAL(9,6)   NOT NULL,
        target_regrettable_rate      DECIMAL(9,6)   NOT NULL,
        target_ttf_working_days      SMALLINT       NOT NULL,
        target_leakage_pct_payroll   DECIMAL(9,6)   NOT NULL,
        CONSTRAINT PK_gold_dim_department PRIMARY KEY (department_key)
    );
END;
GO

IF OBJECT_ID(N'gold.dim_job_role', N'U') IS NULL
BEGIN
    CREATE TABLE gold.dim_job_role
    (
        job_role_key          INT            NOT NULL,
        department_key        INT            NOT NULL,
        job_title             NVARCHAR(150)  NOT NULL,
        job_family            NVARCHAR(100)  NOT NULL,
        job_level             NVARCHAR(50)   NOT NULL,
        job_level_sort        TINYINT        NOT NULL,
        role_criticality      NVARCHAR(50)   NOT NULL,
        criticality_sort      TINYINT        NOT NULL,
        salary_min_php        DECIMAL(18,2)  NOT NULL,
        salary_mid_php        DECIMAL(18,2)  NOT NULL,
        salary_max_php        DECIMAL(18,2)  NOT NULL,
        ramp_up_months_min    DECIMAL(5,2)   NOT NULL,
        ramp_up_months_max    DECIMAL(5,2)   NOT NULL,
        daily_cover_cost_php  DECIMAL(18,2)  NOT NULL,
        net_daily_margin_php  DECIMAL(18,2)  NOT NULL,
        CONSTRAINT PK_gold_dim_job_role PRIMARY KEY (job_role_key),
        CONSTRAINT FK_gold_djr_department FOREIGN KEY (department_key) REFERENCES gold.dim_department(department_key)
    );
END;
GO

IF OBJECT_ID(N'gold.dim_location', N'U') IS NULL
BEGIN
    CREATE TABLE gold.dim_location
    (
        location_key           INT            NOT NULL,
        location_name          NVARCHAR(100)  NOT NULL,
        region                 NVARCHAR(100)  NOT NULL,
        pay_differential_min   DECIMAL(6,4)   NOT NULL,
        pay_differential_max   DECIMAL(6,4)   NOT NULL,
        working_days_per_year  SMALLINT       NOT NULL,
        CONSTRAINT PK_gold_dim_location PRIMARY KEY (location_key)
    );
END;
GO

IF OBJECT_ID(N'gold.dim_employment_type', N'U') IS NULL
BEGIN
    CREATE TABLE gold.dim_employment_type
    (
        employment_type_key   INT           NOT NULL,
        employment_type       NVARCHAR(50)  NOT NULL,
        employment_type_sort  TINYINT       NOT NULL,
        max_probation_days    SMALLINT      NOT NULL,
        is_benefit_eligible   BIT           NOT NULL,
        statutory_load_mult   DECIMAL(6,4)  NOT NULL,
        CONSTRAINT PK_gold_dim_employment_type PRIMARY KEY (employment_type_key)
    );
END;
GO

IF OBJECT_ID(N'gold.dim_manager_team', N'U') IS NULL
BEGIN
    CREATE TABLE gold.dim_manager_team
    (
        manager_team_key       INT            NOT NULL,
        team_code              NVARCHAR(30)   NOT NULL,
        team_department_label  NVARCHAR(100)  NOT NULL,
        team_location_label    NVARCHAR(100)  NOT NULL,
        span_of_control_band   NVARCHAR(50)   NOT NULL,
        manager_tenure_band    NVARCHAR(50)   NOT NULL,
        CONSTRAINT PK_gold_dim_manager_team PRIMARY KEY (manager_team_key)
    );
END;
GO

IF OBJECT_ID(N'gold.dim_performance_rating', N'U') IS NULL
BEGIN
    CREATE TABLE gold.dim_performance_rating
    (
        performance_rating_key   INT           NOT NULL,
        performance_rating       NVARCHAR(50)  NOT NULL,
        performance_rating_sort  TINYINT       NOT NULL,
        is_hipo_tier             BIT           NOT NULL,
        CONSTRAINT PK_gold_dim_performance_rating PRIMARY KEY (performance_rating_key)
    );
END;
GO

IF OBJECT_ID(N'gold.dim_tenure_band', N'U') IS NULL
BEGIN
    CREATE TABLE gold.dim_tenure_band
    (
        tenure_band_key   INT           NOT NULL,
        tenure_band       NVARCHAR(50)  NOT NULL,
        tenure_band_sort  TINYINT       NOT NULL,
        min_months        SMALLINT      NOT NULL,
        max_months        SMALLINT      NOT NULL,
        CONSTRAINT PK_gold_dim_tenure_band PRIMARY KEY (tenure_band_key)
    );
END;
GO

IF OBJECT_ID(N'gold.dim_employee_profile', N'U') IS NULL
BEGIN
    CREATE TABLE gold.dim_employee_profile
    (
        employee_key            INT           NOT NULL,
        employee_code           NVARCHAR(30)  NOT NULL,
        hire_year_month         CHAR(7)       NOT NULL,
        original_hire_source    NVARCHAR(50)  NOT NULL,
        is_internal_hire        BIT           NOT NULL,
        termination_year_month  CHAR(7)       NULL,
        current_status          NVARCHAR(30)  NOT NULL,
        CONSTRAINT PK_gold_dim_employee_profile PRIMARY KEY (employee_key)
    );
END;
GO

IF OBJECT_ID(N'gold.dim_requisition', N'U') IS NULL
BEGIN
    CREATE TABLE gold.dim_requisition
    (
        requisition_key              INT            NOT NULL,
        requisition_code             NVARCHAR(30)   NOT NULL,
        requisition_type             NVARCHAR(30)   NOT NULL,
        fill_channel_type            NVARCHAR(30)   NOT NULL,
        current_status               NVARCHAR(30)   NOT NULL,
        recruiter_name               NVARCHAR(100)  NOT NULL,
        open_date_key                INT            NOT NULL,  -- May predate dim_date (Nov-Dec 2021 carry-over)
        close_date_key               INT            NULL,
        backfill_for_separation_key  INT            NULL,
        CONSTRAINT PK_gold_dim_requisition PRIMARY KEY (requisition_key)
    );
END;
GO

IF OBJECT_ID(N'gold.dim_scenario_assumptions', N'U') IS NULL
BEGIN
    CREATE TABLE gold.dim_scenario_assumptions
    (
        scenario_key           INT           NOT NULL,
        scenario_name          NVARCHAR(50)  NOT NULL,
        scenario_sort          TINYINT       NOT NULL,
        replacement_cost_mult  DECIMAL(6,4)  NOT NULL,
        vacancy_drag_mult      DECIMAL(6,4)  NOT NULL,
        retention_steepness_k  DECIMAL(6,4)  NOT NULL,
        hiring_steepness_k     DECIMAL(6,4)  NOT NULL,
        max_attrition_cut_cap  DECIMAL(6,4)  NOT NULL,
        max_ttf_cut_cap        DECIMAL(6,4)  NOT NULL,
        CONSTRAINT PK_gold_dim_scenario_assumptions PRIMARY KEY (scenario_key)
    );
END;
GO

-- ============================================================================
-- 2. FACT TABLES (5)
-- ============================================================================

IF OBJECT_ID(N'gold.fact_headcount_plan_monthly', N'U') IS NULL
BEGIN
    CREATE TABLE gold.fact_headcount_plan_monthly
    (
        plan_snapshot_key           INT            NOT NULL,
        snapshot_date_key           INT            NOT NULL,
        job_role_key                INT            NOT NULL,
        location_key                INT            NOT NULL,
        approved_headcount_plan     INT            NOT NULL,
        approved_growth_seats       INT            NOT NULL,
        hiring_budget_php           DECIMAL(18,2)  NOT NULL,
        retention_budget_php        DECIMAL(18,2)  NOT NULL,
        leakage_budget_ceiling_php  DECIMAL(18,2)  NOT NULL,
        CONSTRAINT PK_gold_fact_headcount_plan_monthly PRIMARY KEY (plan_snapshot_key),
        CONSTRAINT FK_gold_fhcp_date     FOREIGN KEY (snapshot_date_key) REFERENCES gold.dim_date(date_key),
        CONSTRAINT FK_gold_fhcp_role     FOREIGN KEY (job_role_key)      REFERENCES gold.dim_job_role(job_role_key),
        CONSTRAINT FK_gold_fhcp_location FOREIGN KEY (location_key)      REFERENCES gold.dim_location(location_key)
    );
END;
GO

IF OBJECT_ID(N'gold.fact_employee_monthly', N'U') IS NULL
BEGIN
    CREATE TABLE gold.fact_employee_monthly
    (
        emp_snapshot_key             INT            NOT NULL,
        snapshot_date_key            INT            NOT NULL,
        employee_key                 INT            NOT NULL,
        job_role_key                 INT            NOT NULL,
        location_key                 INT            NOT NULL,
        employment_type_key          INT            NOT NULL,
        manager_team_key             INT            NOT NULL,
        performance_rating_key       INT            NOT NULL,
        tenure_band_key              INT            NOT NULL,
        monthly_base_salary_php      DECIMAL(18,2)  NOT NULL,
        monthly_employer_burden_php  DECIMAL(18,2)  NOT NULL,
        monthly_total_payroll_php    DECIMAL(18,2)  NOT NULL,
        monthly_retention_spend_php  DECIMAL(18,2)  NOT NULL,
        tenure_months                DECIMAL(6,2)   NOT NULL,
        is_high_performer            BIT            NOT NULL,
        CONSTRAINT PK_gold_fact_employee_monthly PRIMARY KEY (emp_snapshot_key),
        CONSTRAINT FK_gold_fem_date     FOREIGN KEY (snapshot_date_key)      REFERENCES gold.dim_date(date_key),
        CONSTRAINT FK_gold_fem_employee FOREIGN KEY (employee_key)           REFERENCES gold.dim_employee_profile(employee_key),
        CONSTRAINT FK_gold_fem_role     FOREIGN KEY (job_role_key)           REFERENCES gold.dim_job_role(job_role_key),
        CONSTRAINT FK_gold_fem_location FOREIGN KEY (location_key)           REFERENCES gold.dim_location(location_key),
        CONSTRAINT FK_gold_fem_emptype  FOREIGN KEY (employment_type_key)    REFERENCES gold.dim_employment_type(employment_type_key),
        CONSTRAINT FK_gold_fem_team     FOREIGN KEY (manager_team_key)       REFERENCES gold.dim_manager_team(manager_team_key),
        CONSTRAINT FK_gold_fem_perf     FOREIGN KEY (performance_rating_key) REFERENCES gold.dim_performance_rating(performance_rating_key),
        CONSTRAINT FK_gold_fem_tenure   FOREIGN KEY (tenure_band_key)        REFERENCES gold.dim_tenure_band(tenure_band_key)
    );
END;
GO

IF OBJECT_ID(N'gold.fact_hiring', N'U') IS NULL
BEGIN
    CREATE TABLE gold.fact_hiring
    (
        hire_key                       INT            NOT NULL,
        hire_date_key                  INT            NOT NULL,
        requisition_key                INT            NOT NULL,
        employee_key                   INT            NOT NULL,
        job_role_key                   INT            NOT NULL,
        location_key                   INT            NOT NULL,
        employment_type_key            INT            NOT NULL,
        hire_source                    NVARCHAR(50)   NOT NULL,
        is_internal_fill               BIT            NOT NULL,
        working_days_to_fill           INT            NOT NULL,
        calendar_days_to_fill          INT            NOT NULL,
        offers_made                    TINYINT        NOT NULL,
        offers_accepted                TINYINT        NOT NULL,
        cash_recruiting_cost_php       DECIMAL(18,2)  NOT NULL,
        cash_onboarding_cost_php       DECIMAL(18,2)  NOT NULL,
        ramp_up_productivity_cost_php  DECIMAL(18,2)  NOT NULL,
        total_hiring_cost_php          DECIMAL(18,2)  NOT NULL,
        is_90d_eligible                BIT            NOT NULL,
        left_within_90d_flag           BIT            NOT NULL,
        is_12m_eligible                BIT            NOT NULL,
        left_within_12m_flag           BIT            NOT NULL,
        CONSTRAINT PK_gold_fact_hiring PRIMARY KEY (hire_key),
        CONSTRAINT FK_gold_fh_date     FOREIGN KEY (hire_date_key)       REFERENCES gold.dim_date(date_key),
        CONSTRAINT FK_gold_fh_req      FOREIGN KEY (requisition_key)     REFERENCES gold.dim_requisition(requisition_key),
        CONSTRAINT FK_gold_fh_employee FOREIGN KEY (employee_key)        REFERENCES gold.dim_employee_profile(employee_key),
        CONSTRAINT FK_gold_fh_role     FOREIGN KEY (job_role_key)        REFERENCES gold.dim_job_role(job_role_key),
        CONSTRAINT FK_gold_fh_location FOREIGN KEY (location_key)        REFERENCES gold.dim_location(location_key),
        CONSTRAINT FK_gold_fh_emptype  FOREIGN KEY (employment_type_key) REFERENCES gold.dim_employment_type(employment_type_key)
    );
END;
GO

IF OBJECT_ID(N'gold.fact_vacancy_weekly', N'U') IS NULL
BEGIN
    CREATE TABLE gold.fact_vacancy_weekly
    (
        vacancy_snapshot_key          INT            NOT NULL,
        snapshot_date_key             INT            NOT NULL,
        requisition_key               INT            NOT NULL,
        job_role_key                  INT            NOT NULL,
        location_key                  INT            NOT NULL,
        employment_type_key           INT            NOT NULL,
        vacancy_status                NVARCHAR(30)   NOT NULL,
        working_days_open_in_week     TINYINT        NOT NULL,
        cumulative_working_days_open  INT            NOT NULL,
        vacancy_age_bucket            NVARCHAR(10)   NOT NULL,
        vacancy_age_bucket_sort       TINYINT        NOT NULL,
        is_active_burn_flag           BIT            NOT NULL,
        is_critical_vacancy_flag      BIT            NOT NULL,
        daily_cash_cover_cost_php     DECIMAL(18,2)  NOT NULL,
        daily_opportunity_risk_php    DECIMAL(18,2)  NOT NULL,
        weekly_vacancy_drag_php       DECIMAL(18,2)  NOT NULL,
        CONSTRAINT PK_gold_fact_vacancy_weekly PRIMARY KEY (vacancy_snapshot_key),
        CONSTRAINT FK_gold_fvw_date     FOREIGN KEY (snapshot_date_key)   REFERENCES gold.dim_date(date_key),
        CONSTRAINT FK_gold_fvw_req      FOREIGN KEY (requisition_key)     REFERENCES gold.dim_requisition(requisition_key),
        CONSTRAINT FK_gold_fvw_role     FOREIGN KEY (job_role_key)        REFERENCES gold.dim_job_role(job_role_key),
        CONSTRAINT FK_gold_fvw_location FOREIGN KEY (location_key)        REFERENCES gold.dim_location(location_key),
        CONSTRAINT FK_gold_fvw_emptype  FOREIGN KEY (employment_type_key) REFERENCES gold.dim_employment_type(employment_type_key)
    );
END;
GO

IF OBJECT_ID(N'gold.fact_separation', N'U') IS NULL
BEGIN
    CREATE TABLE gold.fact_separation
    (
        separation_key                   INT            NOT NULL,
        exit_date_key                    INT            NOT NULL,
        employee_key                     INT            NOT NULL,
        job_role_key                     INT            NOT NULL,
        location_key                     INT            NOT NULL,
        employment_type_key              INT            NOT NULL,
        manager_team_key                 INT            NOT NULL,
        performance_rating_key           INT            NOT NULL,
        tenure_band_key                  INT            NOT NULL,
        exit_type                        NVARCHAR(30)   NOT NULL,
        exit_reason                      NVARCHAR(100)  NOT NULL,
        is_regrettable_flag              BIT            NOT NULL,
        is_addressable_flag              BIT            NOT NULL,
        tenure_years                     DECIMAL(6,2)   NOT NULL,
        cash_offboarding_cost_php        DECIMAL(18,2)  NOT NULL,
        expected_cash_backfill_cost_php  DECIMAL(18,2)  NOT NULL,
        expected_onboarding_cost_php     DECIMAL(18,2)  NOT NULL,
        expected_ramp_up_cost_php        DECIMAL(18,2)  NOT NULL,
        total_replacement_cost_php       DECIMAL(18,2)  NOT NULL,
        CONSTRAINT PK_gold_fact_separation PRIMARY KEY (separation_key),
        CONSTRAINT FK_gold_fs_date     FOREIGN KEY (exit_date_key)          REFERENCES gold.dim_date(date_key),
        CONSTRAINT FK_gold_fs_employee FOREIGN KEY (employee_key)           REFERENCES gold.dim_employee_profile(employee_key),
        CONSTRAINT FK_gold_fs_role     FOREIGN KEY (job_role_key)           REFERENCES gold.dim_job_role(job_role_key),
        CONSTRAINT FK_gold_fs_location FOREIGN KEY (location_key)           REFERENCES gold.dim_location(location_key),
        CONSTRAINT FK_gold_fs_emptype  FOREIGN KEY (employment_type_key)    REFERENCES gold.dim_employment_type(employment_type_key),
        CONSTRAINT FK_gold_fs_team     FOREIGN KEY (manager_team_key)       REFERENCES gold.dim_manager_team(manager_team_key),
        CONSTRAINT FK_gold_fs_perf     FOREIGN KEY (performance_rating_key) REFERENCES gold.dim_performance_rating(performance_rating_key),
        CONSTRAINT FK_gold_fs_tenure   FOREIGN KEY (tenure_band_key)        REFERENCES gold.dim_tenure_band(tenure_band_key)
    );
END;
GO
