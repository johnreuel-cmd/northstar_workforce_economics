/*=============================================================================
  Northstar Workforce Economics: Full reload from [gold] to [rpt]
=============================================================================*/

USE NorthstarWorkforce;
GO

IF SCHEMA_ID(N'rpt') IS NULL
    EXEC(N'CREATE SCHEMA rpt AUTHORIZATION dbo;');
GO

-- 1. Create tables if missing
IF OBJECT_ID(N'rpt.dim_date', N'U') IS NULL
BEGIN
    CREATE TABLE rpt.dim_date
    (
        date_key               INT          NOT NULL,
        full_date              DATE         NOT NULL,
        [year]                 SMALLINT     NOT NULL,
        month_number           TINYINT      NOT NULL,
        year_month             CHAR(7)      NOT NULL,
        year_month_sort        INT          NOT NULL,
        is_working_day         BIT          NOT NULL,
        is_month_end           BIT          NOT NULL,
        is_week_end            BIT          NOT NULL,
        is_closed_period       BIT          NOT NULL,
        relative_month_offset  SMALLINT     NOT NULL,
        CONSTRAINT PK_rpt_dim_date PRIMARY KEY (date_key),
        CONSTRAINT UQ_rpt_dim_date_full_date UNIQUE (full_date)
    );
END;
GO

IF OBJECT_ID(N'rpt.dim_role', N'U') IS NULL
BEGIN
    CREATE TABLE rpt.dim_role
    (
        job_role_key             INT            NOT NULL,
        department_name          NVARCHAR(100)  NOT NULL,
        business_unit            NVARCHAR(100)  NOT NULL,
        job_title                NVARCHAR(150)  NOT NULL,
        job_level                NVARCHAR(50)   NOT NULL,
        job_level_sort           TINYINT        NOT NULL,
        role_criticality         NVARCHAR(50)   NOT NULL,
        role_criticality_sort    TINYINT        NOT NULL,
        target_regrettable_rate  DECIMAL(9,6)   NOT NULL,
        target_ttf_working_days  SMALLINT       NOT NULL,
        CONSTRAINT PK_rpt_dim_role PRIMARY KEY (job_role_key)
    );
END;
GO

IF OBJECT_ID(N'rpt.dim_site', N'U') IS NULL
BEGIN
    CREATE TABLE rpt.dim_site
    (
        site_key   INT           NOT NULL,
        site_name  NVARCHAR(100) NOT NULL,
        site_sort  TINYINT       NOT NULL,
        CONSTRAINT PK_rpt_dim_site PRIMARY KEY (site_key)
    );
END;
GO

IF OBJECT_ID(N'rpt.dim_tenure_band', N'U') IS NULL
BEGIN
    CREATE TABLE rpt.dim_tenure_band
    (
        tenure_band_key   INT           NOT NULL,
        tenure_band       NVARCHAR(50)  NOT NULL,
        tenure_band_sort  TINYINT       NOT NULL,
        CONSTRAINT PK_rpt_dim_tenure_band PRIMARY KEY (tenure_band_key)
    );
END;
GO

IF OBJECT_ID(N'rpt.cfg_threshold', N'U') IS NULL
BEGIN
    CREATE TABLE rpt.cfg_threshold
    (
        parameter_name   NVARCHAR(100)  NOT NULL,
        parameter_value  DECIMAL(18,6)  NOT NULL,
        unit             NVARCHAR(100)  NOT NULL,
        used_by          NVARCHAR(200)  NOT NULL,
        CONSTRAINT PK_rpt_cfg_threshold PRIMARY KEY (parameter_name)
    );
END;
GO

IF OBJECT_ID(N'rpt.fact_employee_monthly', N'U') IS NULL
BEGIN
    CREATE TABLE rpt.fact_employee_monthly
    (
        emp_snapshot_key  INT NOT NULL,
        snapshot_date_key INT NOT NULL,
        employee_key      INT NOT NULL,
        job_role_key      INT NOT NULL,
        site_key          INT NOT NULL,
        tenure_band_key   INT NOT NULL,
        CONSTRAINT PK_rpt_fact_employee_monthly PRIMARY KEY (emp_snapshot_key),
        CONSTRAINT FK_rpt_fem_date FOREIGN KEY (snapshot_date_key) REFERENCES rpt.dim_date(date_key),
        CONSTRAINT FK_rpt_fem_role FOREIGN KEY (job_role_key) REFERENCES rpt.dim_role(job_role_key),
        CONSTRAINT FK_rpt_fem_site FOREIGN KEY (site_key) REFERENCES rpt.dim_site(site_key),
        CONSTRAINT FK_rpt_fem_tenure FOREIGN KEY (tenure_band_key) REFERENCES rpt.dim_tenure_band(tenure_band_key)
    );
END;
GO

IF OBJECT_ID(N'rpt.fact_headcount_plan_monthly', N'U') IS NULL
BEGIN
    CREATE TABLE rpt.fact_headcount_plan_monthly
    (
        plan_snapshot_key       INT NOT NULL,
        snapshot_date_key       INT NOT NULL,
        job_role_key            INT NOT NULL,
        site_key                INT NOT NULL,
        approved_headcount_plan INT NOT NULL,
        CONSTRAINT PK_rpt_fact_headcount_plan_monthly PRIMARY KEY (plan_snapshot_key),
        CONSTRAINT FK_rpt_fhcp_date FOREIGN KEY (snapshot_date_key) REFERENCES rpt.dim_date(date_key),
        CONSTRAINT FK_rpt_fhcp_role FOREIGN KEY (job_role_key) REFERENCES rpt.dim_role(job_role_key),
        CONSTRAINT FK_rpt_fhcp_site FOREIGN KEY (site_key) REFERENCES rpt.dim_site(site_key)
    );
END;
GO

IF OBJECT_ID(N'rpt.fact_separation', N'U') IS NULL
BEGIN
    CREATE TABLE rpt.fact_separation
    (
        separation_key                 INT            NOT NULL,
        exit_date_key                  INT            NOT NULL,
        employee_key                   INT            NOT NULL,
        job_role_key                   INT            NOT NULL,
        site_key                       INT            NOT NULL,
        tenure_band_key                INT            NOT NULL,
        exit_reason                    NVARCHAR(100)  NOT NULL,
        is_regrettable_flag            BIT            NOT NULL,
        is_addressable_flag            BIT            NOT NULL,
        replacement_cash_cost_php      DECIMAL(18,2)  NOT NULL,
        replacement_ramp_up_cost_php   DECIMAL(18,2)  NOT NULL,
        CONSTRAINT PK_rpt_fact_separation PRIMARY KEY (separation_key),
        CONSTRAINT FK_rpt_fs_date FOREIGN KEY (exit_date_key) REFERENCES rpt.dim_date(date_key),
        CONSTRAINT FK_rpt_fs_role FOREIGN KEY (job_role_key) REFERENCES rpt.dim_role(job_role_key),
        CONSTRAINT FK_rpt_fs_site FOREIGN KEY (site_key) REFERENCES rpt.dim_site(site_key),
        CONSTRAINT FK_rpt_fs_tenure FOREIGN KEY (tenure_band_key) REFERENCES rpt.dim_tenure_band(tenure_band_key)
    );
END;
GO

IF OBJECT_ID(N'rpt.fact_vacancy_weekly', N'U') IS NULL
BEGIN
    CREATE TABLE rpt.fact_vacancy_weekly
    (
        vacancy_week_key                INT            NOT NULL,
        snapshot_date_key               INT            NOT NULL,
        job_role_key                    INT            NOT NULL,
        site_key                        INT            NOT NULL,
        requisition_code                NVARCHAR(30)   NOT NULL,
        requisition_type                NVARCHAR(30)   NOT NULL,
        vacancy_status                  NVARCHAR(30)   NOT NULL,
        vacancy_age_bucket              NVARCHAR(10)   NOT NULL,
        vacancy_age_bucket_sort         TINYINT        NOT NULL,
        working_days_open_in_week       TINYINT        NOT NULL,
        cumulative_working_days_open    INT            NOT NULL,
        cumulative_calendar_days_open   INT            NOT NULL,
        weekly_vacancy_cash_cost_php    DECIMAL(18,2)  NOT NULL,
        weekly_opportunity_risk_php     DECIMAL(18,2)  NOT NULL,
        is_active_flag                  BIT            NOT NULL,
        is_escalated_flag               BIT            NOT NULL,
        CONSTRAINT PK_rpt_fact_vacancy_weekly PRIMARY KEY (vacancy_week_key),
        CONSTRAINT FK_rpt_fvw_date FOREIGN KEY (snapshot_date_key) REFERENCES rpt.dim_date(date_key),
        CONSTRAINT FK_rpt_fvw_role FOREIGN KEY (job_role_key) REFERENCES rpt.dim_role(job_role_key),
        CONSTRAINT FK_rpt_fvw_site FOREIGN KEY (site_key) REFERENCES rpt.dim_site(site_key)
    );
END;
GO

-- 2. Full refresh
SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    DELETE FROM rpt.fact_vacancy_weekly;
    DELETE FROM rpt.fact_separation;
    DELETE FROM rpt.fact_employee_monthly;
    DELETE FROM rpt.fact_headcount_plan_monthly;

    DELETE FROM rpt.cfg_threshold;
    DELETE FROM rpt.dim_tenure_band;
    DELETE FROM rpt.dim_site;
    DELETE FROM rpt.dim_role;
    DELETE FROM rpt.dim_date;

    INSERT INTO rpt.dim_date
    (
        date_key, full_date, [year], month_number, year_month,
        year_month_sort, is_working_day, is_month_end, is_week_end,
        is_closed_period, relative_month_offset
    )
    SELECT
        TRY_CONVERT(INT, date_key),
        TRY_CONVERT(DATE, full_date),
        TRY_CONVERT(SMALLINT, [year]),
        TRY_CONVERT(TINYINT, month_number),
        CONVERT(CHAR(7), year_month),
        TRY_CONVERT(INT, year_month_sort),
        TRY_CONVERT(BIT, is_working_day),
        TRY_CONVERT(BIT, is_month_end),
        TRY_CONVERT(BIT, is_week_end),
        TRY_CONVERT(BIT, is_closed_period),
        TRY_CONVERT(SMALLINT, relative_month_offset)
    FROM gold.dim_date;

    INSERT INTO rpt.dim_role
    (
        job_role_key, department_name, business_unit, job_title, job_level,
        job_level_sort, role_criticality, role_criticality_sort,
        target_regrettable_rate, target_ttf_working_days
    )
    SELECT
        TRY_CONVERT(INT, r.job_role_key),
        d.department_name,
        d.business_unit,
        r.job_title,
        r.job_level,
        TRY_CONVERT(TINYINT, r.job_level_sort),
        r.role_criticality,
        TRY_CONVERT(TINYINT, r.criticality_sort),
        TRY_CONVERT(DECIMAL(9,6), d.target_regrettable_rate),
        TRY_CONVERT(SMALLINT, d.target_ttf_working_days)
    FROM gold.dim_job_role AS r
    INNER JOIN gold.dim_department AS d
        ON d.department_key = r.department_key;

    INSERT INTO rpt.dim_site (site_key, site_name, site_sort)
    SELECT
        TRY_CONVERT(INT, location_key),
        CASE
            WHEN location_name = N'Remote Philippines-Wide' THEN N'Remote'
            ELSE location_name
        END,
        TRY_CONVERT(TINYINT, location_key)
    FROM gold.dim_location;

    INSERT INTO rpt.dim_tenure_band (tenure_band_key, tenure_band, tenure_band_sort)
    SELECT
        TRY_CONVERT(INT, tenure_band_key),
        tenure_band,
        TRY_CONVERT(TINYINT, tenure_band_sort)
    FROM gold.dim_tenure_band;

    INSERT INTO rpt.cfg_threshold (parameter_name, parameter_value, unit, used_by)
    VALUES
      (N'seat_short_trigger',          0.05, N'share of approved plan',       N'Hiring signal (seats branch)'),
      (N'past_sla_trigger',            0.33, N'share of active requisitions', N'Hiring signal (speed branch)'),
      (N'past_sla_min_reqs',           5.00, N'requisitions',                 N'Hiring signal (speed branch)'),
      (N'uncovered_share_trigger',     0.50, N'share of seats short',         N'Hire sub-type'),
      (N'regrettable_gap_trigger',     0.02, N'rate points',                  N'Retention signal and cohort test'),
      (N'regrettable_min_exits',       5.00, N'exits',                        N'Retention signal and cohort test'),
      (N'cohort_share_trigger',        0.50, N'share of department regrettable exits', N'Targeted-retention tag'),
      (N'escalation_calendar_days',   60.00, N'calendar days',                N'Escalated seat'),
      (N'privacy_min_avg_hc',          5.00, N'headcount',                    N'All privacy guards'),
      (N'privacy_min_exit_count',      3.00, N'exits (counts of 1-2 suppressed, 0 shown)', N'All privacy guards'),
      (N'breakeven_budget_default_m', 10.00, N'PHP millions',                 N'Break-even input default'),
      (N'breakeven_budget_max_m',     50.00, N'PHP millions',                 N'Break-even input maximum');

    INSERT INTO rpt.fact_employee_monthly
    (
        emp_snapshot_key, snapshot_date_key, employee_key,
        job_role_key, site_key, tenure_band_key
    )
    SELECT
        TRY_CONVERT(INT, emp_snapshot_key),
        TRY_CONVERT(INT, snapshot_date_key),
        TRY_CONVERT(INT, employee_key),
        TRY_CONVERT(INT, job_role_key),
        TRY_CONVERT(INT, location_key),
        TRY_CONVERT(INT, tenure_band_key)
    FROM gold.fact_employee_monthly;

    INSERT INTO rpt.fact_headcount_plan_monthly
    (
        plan_snapshot_key, snapshot_date_key, job_role_key,
        site_key, approved_headcount_plan
    )
    SELECT
        TRY_CONVERT(INT, plan_snapshot_key),
        TRY_CONVERT(INT, snapshot_date_key),
        TRY_CONVERT(INT, job_role_key),
        TRY_CONVERT(INT, location_key),
        TRY_CONVERT(INT, approved_headcount_plan)
    FROM gold.fact_headcount_plan_monthly;

    -- Recompute tenure_band_key from tenure_years; preserve gold regrettable/addressable flags
    INSERT INTO rpt.fact_separation
    (
        separation_key, exit_date_key, employee_key, job_role_key, site_key,
        tenure_band_key, exit_reason, is_regrettable_flag, is_addressable_flag,
        replacement_cash_cost_php, replacement_ramp_up_cost_php
    )
    SELECT
        TRY_CONVERT(INT, s.separation_key),
        TRY_CONVERT(INT, s.exit_date_key),
        TRY_CONVERT(INT, s.employee_key),
        TRY_CONVERT(INT, s.job_role_key),
        TRY_CONVERT(INT, s.location_key),
        CASE
            WHEN TRY_CONVERT(DECIMAL(10,4), s.tenure_years) < 0.25 THEN 1
            WHEN TRY_CONVERT(DECIMAL(10,4), s.tenure_years) < 1.00 THEN 2
            WHEN TRY_CONVERT(DECIMAL(10,4), s.tenure_years) < 3.00 THEN 3
            ELSE 4
        END,
        s.exit_reason,
        TRY_CONVERT(BIT, s.is_regrettable_flag),
        TRY_CONVERT(BIT, s.is_addressable_flag),
        TRY_CONVERT(DECIMAL(18,2), ROUND(
            TRY_CONVERT(DECIMAL(18,4), s.cash_offboarding_cost_php)
          + TRY_CONVERT(DECIMAL(18,4), s.expected_cash_backfill_cost_php)
          + TRY_CONVERT(DECIMAL(18,4), s.expected_onboarding_cost_php), 0)),
        TRY_CONVERT(DECIMAL(18,2), ROUND(
            TRY_CONVERT(DECIMAL(18,4), s.expected_ramp_up_cost_php), 0))
    FROM gold.fact_separation AS s;

    DECLARE @MaxCalendarSpan INT;
    DECLARE @NumberOfRows INT;

    SELECT
        @MaxCalendarSpan = MAX(DATEDIFF(DAY, op.open_date, d.full_date))
    FROM gold.fact_vacancy_weekly AS v
    INNER JOIN gold.dim_requisition AS r
        ON r.requisition_key = v.requisition_key
    INNER JOIN rpt.dim_date AS d
        ON d.date_key = TRY_CONVERT(INT, v.snapshot_date_key)
    CROSS APPLY
    (
        VALUES (TRY_CONVERT(DATE, CONVERT(VARCHAR(8), r.open_date_key), 112))
    ) AS op(open_date);

    SET @MaxCalendarSpan = ISNULL(@MaxCalendarSpan, 0);
    SET @NumberOfRows = @MaxCalendarSpan + 1;

    DROP TABLE IF EXISTS #Numbers;
    CREATE TABLE #Numbers (n INT NOT NULL PRIMARY KEY);

    ;WITH NumberList AS
    (
        SELECT TOP (@NumberOfRows)
            CONVERT(INT, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1) AS n
        FROM sys.all_objects AS a
        CROSS JOIN sys.all_objects AS b
    )
    INSERT INTO #Numbers (n)
    SELECT n
    FROM NumberList;

    ;WITH VacancyBase AS
    (
        SELECT
            TRY_CONVERT(INT, v.vacancy_snapshot_key) AS vacancy_week_key,
            TRY_CONVERT(INT, v.snapshot_date_key) AS snapshot_date_key,
            TRY_CONVERT(INT, v.job_role_key) AS job_role_key,
            TRY_CONVERT(INT, v.location_key) AS site_key,
            r.requisition_code,
            r.requisition_type,
            v.vacancy_status,
            TRY_CONVERT(TINYINT, v.working_days_open_in_week) AS working_days_open_in_week,
            TRY_CONVERT(DECIMAL(18,4), v.daily_cash_cover_cost_php) AS daily_cash_cover_cost_php,
            TRY_CONVERT(DECIMAL(18,4), v.daily_opportunity_risk_php) AS daily_opportunity_risk_php,
            TRY_CONVERT(BIT, v.is_critical_vacancy_flag) AS is_critical_vacancy_flag,
            op.open_date,
            d.full_date AS snapshot_date,
            DATEDIFF(DAY, op.open_date, d.full_date) AS cumulative_calendar_days_open,
            CASE WHEN v.vacancy_status IN (N'Open', N'Offer Extended') THEN CONVERT(BIT, 1)
                 ELSE CONVERT(BIT, 0) END AS is_active_flag
        FROM gold.fact_vacancy_weekly AS v
        INNER JOIN gold.dim_requisition AS r
            ON r.requisition_key = v.requisition_key
        INNER JOIN rpt.dim_date AS d
            ON d.date_key = TRY_CONVERT(INT, v.snapshot_date_key)
        CROSS APPLY
        (
            VALUES (TRY_CONVERT(DATE, CONVERT(VARCHAR(8), r.open_date_key), 112))
        ) AS op(open_date)
    )
    INSERT INTO rpt.fact_vacancy_weekly
    (
        vacancy_week_key, snapshot_date_key, job_role_key, site_key,
        requisition_code, requisition_type, vacancy_status,
        vacancy_age_bucket, vacancy_age_bucket_sort,
        working_days_open_in_week, cumulative_working_days_open,
        cumulative_calendar_days_open, weekly_vacancy_cash_cost_php,
        weekly_opportunity_risk_php, is_active_flag, is_escalated_flag
    )
    SELECT
        b.vacancy_week_key,
        b.snapshot_date_key,
        b.job_role_key,
        b.site_key,
        b.requisition_code,
        b.requisition_type,
        b.vacancy_status,
        CASE
            WHEN b.cumulative_calendar_days_open <= 30 THEN N'0-30'
            WHEN b.cumulative_calendar_days_open <= 60 THEN N'31-60'
            WHEN b.cumulative_calendar_days_open <= 90 THEN N'61-90'
            ELSE N'90+'
        END,
        CASE
            WHEN b.cumulative_calendar_days_open <= 30 THEN 1
            WHEN b.cumulative_calendar_days_open <= 60 THEN 2
            WHEN b.cumulative_calendar_days_open <= 90 THEN 3
            ELSE 4
        END,
        b.working_days_open_in_week,
        ISNULL(wd.cumulative_working_days_open, 0),
        b.cumulative_calendar_days_open,
        CASE WHEN b.is_active_flag = 0 THEN CONVERT(DECIMAL(18,2), 0)
             ELSE CONVERT(DECIMAL(18,2), ROUND(
                      ISNULL(b.daily_cash_cover_cost_php, 0)
                    * b.working_days_open_in_week, 0))
        END,
        CASE WHEN b.is_active_flag = 0 THEN CONVERT(DECIMAL(18,2), 0)
             ELSE CONVERT(DECIMAL(18,2), ROUND(
                      ISNULL(b.daily_opportunity_risk_php, 0)
                    * b.working_days_open_in_week, 0))
        END,
        b.is_active_flag,
        CASE
            WHEN b.is_active_flag = 1
             AND b.is_critical_vacancy_flag = 1
             AND b.cumulative_calendar_days_open >= 60
                THEN CONVERT(BIT, 1)
            ELSE CONVERT(BIT, 0)
        END
    FROM VacancyBase AS b
    OUTER APPLY
    (
        SELECT
            SUM
            (
                CASE
                    WHEN cal.full_date IS NOT NULL
                        THEN CONVERT(INT, cal.is_working_day)
                    -- Fallback to Mon-Fri for open dates predating dim_date (1900-01-01 = Monday)
                    WHEN (DATEDIFF(DAY, CONVERT(DATE, '19000101', 112), x.calendar_date) % 7) < 5
                        THEN 1
                    ELSE 0
                END
            ) AS cumulative_working_days_open
        FROM #Numbers AS n
        CROSS APPLY
        (
            VALUES (DATEADD(DAY, n.n, b.open_date))
        ) AS x(calendar_date)
        LEFT JOIN rpt.dim_date AS cal
            ON cal.full_date = x.calendar_date
        WHERE n.n <= b.cumulative_calendar_days_open
    ) AS wd;

    -- 3. Row-count and integrity checks
    IF (SELECT COUNT_BIG(*) FROM rpt.dim_date) <> (SELECT COUNT_BIG(*) FROM gold.dim_date)
        THROW 51001, 'Row-count check failed: rpt.dim_date.', 1;

    IF (SELECT COUNT_BIG(*) FROM rpt.dim_role) <> (SELECT COUNT_BIG(*) FROM gold.dim_job_role)
        THROW 51002, 'Row-count check failed: rpt.dim_role.', 1;

    IF (SELECT COUNT_BIG(*) FROM rpt.dim_site) <> (SELECT COUNT_BIG(*) FROM gold.dim_location)
        THROW 51003, 'Row-count check failed: rpt.dim_site.', 1;

    IF (SELECT COUNT_BIG(*) FROM rpt.dim_tenure_band) <> (SELECT COUNT_BIG(*) FROM gold.dim_tenure_band)
        THROW 51004, 'Row-count check failed: rpt.dim_tenure_band.', 1;

    IF (SELECT COUNT_BIG(*) FROM rpt.fact_employee_monthly) <> (SELECT COUNT_BIG(*) FROM gold.fact_employee_monthly)
        THROW 51005, 'Row-count check failed: rpt.fact_employee_monthly.', 1;

    IF (SELECT COUNT_BIG(*) FROM rpt.fact_headcount_plan_monthly) <> (SELECT COUNT_BIG(*) FROM gold.fact_headcount_plan_monthly)
        THROW 51006, 'Row-count check failed: rpt.fact_headcount_plan_monthly.', 1;

    IF (SELECT COUNT_BIG(*) FROM rpt.fact_separation) <> (SELECT COUNT_BIG(*) FROM gold.fact_separation)
        THROW 51007, 'Row-count check failed: rpt.fact_separation.', 1;

    IF (SELECT COUNT_BIG(*) FROM rpt.fact_vacancy_weekly) <> (SELECT COUNT_BIG(*) FROM gold.fact_vacancy_weekly)
        THROW 51008, 'Row-count check failed: rpt.fact_vacancy_weekly.', 1;

    IF EXISTS
    (
        SELECT 1
        FROM rpt.fact_vacancy_weekly
        WHERE working_days_open_in_week > 5
           OR weekly_vacancy_cash_cost_php < 0
           OR weekly_opportunity_risk_php < 0
           OR (is_active_flag = 0 AND (weekly_vacancy_cash_cost_php <> 0 OR weekly_opportunity_risk_php <> 0))
    )
        THROW 51009, 'Vacancy integrity check failed: weekly days/costs/status.', 1;

    IF EXISTS
    (
        SELECT 1
        FROM rpt.fact_separation
        WHERE replacement_cash_cost_php < 0
           OR replacement_ramp_up_cost_php < 0
    )
        THROW 51010, 'Separation integrity check failed: negative replacement cost.', 1;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- 4. Post-load row counts
SELECT 'rpt.dim_date' AS table_name, COUNT_BIG(*) AS row_count FROM rpt.dim_date
UNION ALL SELECT 'rpt.dim_role', COUNT_BIG(*) FROM rpt.dim_role
UNION ALL SELECT 'rpt.dim_site', COUNT_BIG(*) FROM rpt.dim_site
UNION ALL SELECT 'rpt.dim_tenure_band', COUNT_BIG(*) FROM rpt.dim_tenure_band
UNION ALL SELECT 'rpt.cfg_threshold', COUNT_BIG(*) FROM rpt.cfg_threshold
UNION ALL SELECT 'rpt.fact_employee_monthly', COUNT_BIG(*) FROM rpt.fact_employee_monthly
UNION ALL SELECT 'rpt.fact_headcount_plan_monthly', COUNT_BIG(*) FROM rpt.fact_headcount_plan_monthly
UNION ALL SELECT 'rpt.fact_separation', COUNT_BIG(*) FROM rpt.fact_separation
UNION ALL SELECT 'rpt.fact_vacancy_weekly', COUNT_BIG(*) FROM rpt.fact_vacancy_weekly
ORDER BY table_name;
GO