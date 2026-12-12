/*=============================================================================
  05_validate_rpt.sql
  Northstar Digital Services - Workforce Economics

  Post-load validation suite for the [rpt] reporting layer (9 tables),
  which is loaded from the [gold] workforce-economics layer (16 tables).

  Schema naming:
      gold  = the 16-table model loaded from the generated CSVs
      rpt   = the 9-table reporting model that Power BI reads

  Gates G1-G10 are the ten gates documented in data_flow.md. Extra checks
  that passed against the loaded data are folded into the gate they fit:

      G1   Keys                 relationships, NULL cells, key uniqueness,
                                table inventory, row counts and content vs gold
      G2   Headcount identity   + one row per employee per month
      G3   Exit linkage
      G4   Cost integrity       + weekly days vs the calendar week
      G5   Cost reconciliation
      G6   Flag integrity       + documented rating correction (77)
      G7   Calendar integrity
      G8   Plan and targets     + department targets, site order, cfg_threshold
      G9   Status coherence     + documented cumulative-day change (155), escalation
      G10  Privacy

  Design rules
    * Every check is a row in #Checks with expected and actual values.
    * A NULL result is a FAIL
    * A gate with zero checks is a FAIL.
    * Comparisons between gold and rpt use EXCEPT, which is NULL-safe.
    * Expected constants live in the CONFIG block only.

  Requires SQL Server 2017+ (STRING_AGG).
=============================================================================*/

USE NorthstarWorkforce;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

/* ============================================================================
   CONFIG - every expected constant in one place
   ============================================================================ */
DECLARE @exp_relationships    INT = 14;
DECLARE @exp_month_ends       INT = 60;
DECLARE @exp_roles            INT = 32;
DECLARE @exp_sites            INT = 4;
DECLARE @exp_transitions      INT = 56;
DECLARE @exp_snapshot_exits   INT = 955;
DECLARE @exp_intramonth_exits INT = 24;
DECLARE @exp_rpt_tables      INT = 9;
DECLARE @exp_gold_tables       INT = 16;

DECLARE @exp_rows_dim_date    INT = 1826;
DECLARE @exp_rows_dim_role    INT = 32;
DECLARE @exp_rows_dim_site    INT = 4;
DECLARE @exp_rows_dim_tenure  INT = 4;
DECLARE @exp_rows_emp_monthly INT = 58680;
DECLARE @exp_rows_plan        INT = 7680;
DECLARE @exp_rows_separation  INT = 979;
DECLARE @exp_rows_vacancy     INT = 10545;
DECLARE @exp_rows_cfg         INT = 12;

DECLARE @cal_start            DATE = '20220101';
DECLARE @cal_end              DATE = '20261231';

DECLARE @g5_ratio_low         DECIMAL(9,4) = 0.934;
DECLARE @g5_ratio_high        DECIMAL(9,4) = 1.056;

/* Documented corrections (gold_to_rpt_mapping.md, section 5) */
DECLARE @exp_tenure_band_fixes   INT = 4;
DECLARE @exp_cum_wd_changes      INT = 155;
DECLARE @exp_rating_fixes        INT = 77;
/* Rating keys as used by the original script. Confirm against gold.dim_performance_rating. */
DECLARE @rating_top_key          INT = 1;
DECLARE @rating_second_key       INT = 2;

/* Cumulative working days count the open date; cumulative calendar days may
   not. Data shows calendar days trail working days by at most 1 (G9). */
DECLARE @max_calendar_shortfall  INT = 1;

/* ============================================================================
   WORK TABLES
   ============================================================================ */
IF OBJECT_ID('tempdb..#Gates')       IS NOT NULL DROP TABLE #Gates;
IF OBJECT_ID('tempdb..#Checks')      IS NOT NULL DROP TABLE #Checks;
IF OBJECT_ID('tempdb..#ExpRpt')     IS NOT NULL DROP TABLE #ExpRpt;
IF OBJECT_ID('tempdb..#NullCells')   IS NOT NULL DROP TABLE #NullCells;
IF OBJECT_ID('tempdb..#Flow')        IS NOT NULL DROP TABLE #Flow;
IF OBJECT_ID('tempdb..#RoleRecon')   IS NOT NULL DROP TABLE #RoleRecon;
IF OBJECT_ID('tempdb..#PrivacyHits') IS NOT NULL DROP TABLE #PrivacyHits;
IF OBJECT_ID('tempdb..#Recon')       IS NOT NULL DROP TABLE #Recon;
IF OBJECT_ID('tempdb..#GateSummary') IS NOT NULL DROP TABLE #GateSummary;

CREATE TABLE #Gates
(
    gate_id   VARCHAR(4)  NOT NULL PRIMARY KEY,
    gate_name VARCHAR(60) NOT NULL
);

CREATE TABLE #Checks
(
    check_id       INT IDENTITY(1,1) PRIMARY KEY,
    gate_id        VARCHAR(4)    NOT NULL,
    check_name     VARCHAR(160)  NOT NULL,
    expected_value BIGINT        NULL,
    actual_value   BIGINT        NULL,
    detail         NVARCHAR(MAX) NULL,
    deviation AS ABS(actual_value - expected_value),
    passed    AS CASE WHEN actual_value IS NOT NULL
                       AND expected_value IS NOT NULL
                       AND actual_value = expected_value
                      THEN 1 ELSE 0 END
);

INSERT INTO #Gates (gate_id, gate_name) VALUES
 ('G1',  'Keys and gold reconciliation'),
 ('G2',  'Headcount identity'),
 ('G3',  'Exit linkage'),
 ('G4',  'Cost integrity'),
 ('G5',  'Cost reconciliation'),
 ('G6',  'Flag integrity'),
 ('G7',  'Calendar integrity'),
 ('G8',  'Plan and targets'),
 ('G9',  'Status coherence'),
 ('G10', 'Privacy');

CREATE TABLE #ExpRpt (table_name SYSNAME NOT NULL PRIMARY KEY);
INSERT INTO #ExpRpt (table_name) VALUES
 ('dim_date'), ('dim_role'), ('dim_site'), ('dim_tenure_band'),
 ('fact_employee_monthly'), ('fact_headcount_plan_monthly'),
 ('fact_separation'), ('fact_vacancy_weekly'), ('cfg_threshold');

/* ============================================================================
   PRE-FLIGHT - stop early with a clear message if a required table is missing
   ============================================================================ */
DECLARE @missing NVARCHAR(MAX);

SELECT @missing = STRING_AGG(CAST(x.obj AS NVARCHAR(MAX)), N', ')
FROM (VALUES
    (N'rpt.dim_date'), (N'rpt.dim_role'), (N'rpt.dim_site'), (N'rpt.dim_tenure_band'),
    (N'rpt.fact_employee_monthly'), (N'rpt.fact_headcount_plan_monthly'),
    (N'rpt.fact_separation'), (N'rpt.fact_vacancy_weekly'), (N'rpt.cfg_threshold'),
    (N'gold.dim_date'), (N'gold.dim_job_role'), (N'gold.dim_department'), (N'gold.dim_location'),
    (N'gold.dim_tenure_band'), (N'gold.dim_requisition'),
    (N'gold.fact_employee_monthly'), (N'gold.fact_headcount_plan_monthly'),
    (N'gold.fact_separation'), (N'gold.fact_vacancy_weekly'), (N'gold.fact_hiring')
) AS x(obj)
WHERE OBJECT_ID(x.obj, N'U') IS NULL;

IF @missing IS NOT NULL
BEGIN
    DECLARE @pre_msg NVARCHAR(2048) = LEFT(CONCAT(N'Validation cannot start. Missing tables: ', @missing), 2048);
    THROW 52000, @pre_msg, 1;
END;

/* ============================================================================
   G1: KEYS - relationships, NULL cells, key uniqueness, and the load from gold
   ============================================================================ */
DECLARE @sql NVARCHAR(MAX);
DECLARE @bad BIGINT;
DECLARE @label VARCHAR(160);

/* --- 1a. Relationships --------------------------------------------------- */
DECLARE @rel TABLE
(
    id   INT IDENTITY(1,1),
    fact SYSNAME, fk SYSNAME, dim SYSNAME, pk SYSNAME
);

INSERT INTO @rel (fact, fk, dim, pk) VALUES
 ('fact_vacancy_weekly',         'snapshot_date_key', 'dim_date',        'date_key'),
 ('fact_vacancy_weekly',         'job_role_key',      'dim_role',        'job_role_key'),
 ('fact_vacancy_weekly',         'site_key',          'dim_site',        'site_key'),
 ('fact_headcount_plan_monthly', 'snapshot_date_key', 'dim_date',        'date_key'),
 ('fact_headcount_plan_monthly', 'job_role_key',      'dim_role',        'job_role_key'),
 ('fact_headcount_plan_monthly', 'site_key',          'dim_site',        'site_key'),
 ('fact_employee_monthly',       'snapshot_date_key', 'dim_date',        'date_key'),
 ('fact_employee_monthly',       'job_role_key',      'dim_role',        'job_role_key'),
 ('fact_employee_monthly',       'site_key',          'dim_site',        'site_key'),
 ('fact_employee_monthly',       'tenure_band_key',   'dim_tenure_band', 'tenure_band_key'),
 ('fact_separation',             'exit_date_key',     'dim_date',        'date_key'),
 ('fact_separation',             'job_role_key',      'dim_role',        'job_role_key'),
 ('fact_separation',             'site_key',          'dim_site',        'site_key'),
 ('fact_separation',             'tenure_band_key',   'dim_tenure_band', 'tenure_band_key');

DECLARE @i INT = 1;
DECLARE @rel_count INT = (SELECT COUNT(*) FROM @rel);

INSERT INTO #Checks (gate_id, check_name, expected_value, actual_value)
VALUES ('G1', 'Relationships tested', @exp_relationships, @rel_count);

WHILE @i <= @rel_count
BEGIN
    SELECT @sql = N'SELECT @bad = COUNT_BIG(*) FROM rpt.' + QUOTENAME(fact)
                + N' AS f WHERE NOT EXISTS (SELECT 1 FROM rpt.' + QUOTENAME(dim)
                + N' AS d WHERE d.' + QUOTENAME(pk) + N' = f.' + QUOTENAME(fk) + N');',
           @label = CONCAT(fact, '.', fk, ' -> ', dim, '.', pk)
    FROM @rel
    WHERE id = @i;

    EXEC sys.sp_executesql @sql, N'@bad BIGINT OUTPUT', @bad = @bad OUTPUT;

    INSERT INTO #Checks (gate_id, check_name, expected_value, actual_value)
    VALUES ('G1', CONCAT('Orphan or NULL key rows: ', @label), 0, @bad);

    SET @i += 1;
END;

/* --- 1b. NULL cells in every column of every rpt table ------------------- */
CREATE TABLE #NullCells
(
    table_name  SYSNAME NOT NULL,
    column_name SYSNAME NOT NULL,
    null_cells  BIGINT  NOT NULL
);

DECLARE @t SYSNAME, @c SYSNAME, @nulls BIGINT;

DECLARE col_cur CURSOR LOCAL FAST_FORWARD FOR
    SELECT t.name, c.name
    FROM sys.tables  AS t
    INNER JOIN sys.columns AS c ON c.object_id = t.object_id
    WHERE t.schema_id = SCHEMA_ID(N'rpt')
    ORDER BY t.name, c.column_id;

OPEN col_cur;
FETCH NEXT FROM col_cur INTO @t, @c;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @sql = N'SELECT @nulls = COUNT_BIG(*) FROM rpt.' + QUOTENAME(@t)
             + N' WHERE ' + QUOTENAME(@c) + N' IS NULL;';
    EXEC sys.sp_executesql @sql, N'@nulls BIGINT OUTPUT', @nulls = @nulls OUTPUT;
    INSERT INTO #NullCells (table_name, column_name, null_cells) VALUES (@t, @c, @nulls);
    FETCH NEXT FROM col_cur INTO @t, @c;
END;
CLOSE col_cur;
DEALLOCATE col_cur;

INSERT INTO #Checks (gate_id, check_name, expected_value, actual_value, detail)
SELECT 'G1', 'NULL cells across all rpt tables', 0,
       (SELECT SUM(null_cells) FROM #NullCells),
       CONCAT((SELECT COUNT(*) FROM #NullCells), ' columns scanned. ',
              (SELECT STRING_AGG(CAST(CONCAT(table_name, '.', column_name, '=', null_cells) AS NVARCHAR(MAX)), ', ')
                 FROM #NullCells WHERE null_cells > 0));

/* --- 1c. Primary-key uniqueness ------------------------------------------ */
DECLARE @pk TABLE (id INT IDENTITY(1,1), tbl SYSNAME, pk SYSNAME);
INSERT INTO @pk (tbl, pk) VALUES
 ('dim_date', 'date_key'), ('dim_role', 'job_role_key'), ('dim_site', 'site_key'),
 ('dim_tenure_band', 'tenure_band_key'), ('fact_employee_monthly', 'emp_snapshot_key'),
 ('fact_headcount_plan_monthly', 'plan_snapshot_key'), ('fact_separation', 'separation_key'),
 ('fact_vacancy_weekly', 'vacancy_week_key');

DECLARE @pk_i INT = 1;
DECLARE @pk_n INT = (SELECT COUNT(*) FROM @pk);

WHILE @pk_i <= @pk_n
BEGIN
    SELECT @sql = N'SELECT @bad = COUNT_BIG(*) FROM (SELECT ' + QUOTENAME(pk)
                + N' FROM rpt.' + QUOTENAME(tbl)
                + N' GROUP BY ' + QUOTENAME(pk) + N' HAVING COUNT(*) > 1) AS x;',
           @label = CONCAT(tbl, '.', pk)
    FROM @pk WHERE id = @pk_i;

    EXEC sys.sp_executesql @sql, N'@bad BIGINT OUTPUT', @bad = @bad OUTPUT;

    INSERT INTO #Checks (gate_id, check_name, expected_value, actual_value)
    VALUES ('G1', CONCAT('Duplicate key values: ', @label), 0, @bad);

    SET @pk_i += 1;
END;

/* --- 1d. Table inventory and row counts: gold -> rpt --------------------- */
CREATE TABLE #Recon
(
    table_name    VARCHAR(60) NOT NULL,
    gold_rows      BIGINT      NULL,
    rpt_rows     BIGINT      NOT NULL,
    expected_rows BIGINT      NOT NULL
);

INSERT INTO #Recon (table_name, gold_rows, rpt_rows, expected_rows) VALUES
 ('dim_date',
    (SELECT COUNT_BIG(*) FROM gold.dim_date),
    (SELECT COUNT_BIG(*) FROM rpt.dim_date), @exp_rows_dim_date),
 ('dim_role',
    (SELECT COUNT_BIG(*) FROM gold.dim_job_role),
    (SELECT COUNT_BIG(*) FROM rpt.dim_role), @exp_rows_dim_role),
 ('dim_site',
    (SELECT COUNT_BIG(*) FROM gold.dim_location),
    (SELECT COUNT_BIG(*) FROM rpt.dim_site), @exp_rows_dim_site),
 ('dim_tenure_band',
    (SELECT COUNT_BIG(*) FROM gold.dim_tenure_band),
    (SELECT COUNT_BIG(*) FROM rpt.dim_tenure_band), @exp_rows_dim_tenure),
 ('fact_employee_monthly',
    (SELECT COUNT_BIG(*) FROM gold.fact_employee_monthly),
    (SELECT COUNT_BIG(*) FROM rpt.fact_employee_monthly), @exp_rows_emp_monthly),
 ('fact_headcount_plan_monthly',
    (SELECT COUNT_BIG(*) FROM gold.fact_headcount_plan_monthly),
    (SELECT COUNT_BIG(*) FROM rpt.fact_headcount_plan_monthly), @exp_rows_plan),
 ('fact_separation',
    (SELECT COUNT_BIG(*) FROM gold.fact_separation),
    (SELECT COUNT_BIG(*) FROM rpt.fact_separation), @exp_rows_separation),
 ('fact_vacancy_weekly',
    (SELECT COUNT_BIG(*) FROM gold.fact_vacancy_weekly),
    (SELECT COUNT_BIG(*) FROM rpt.fact_vacancy_weekly), @exp_rows_vacancy),
 ('cfg_threshold',
    NULL,
    (SELECT COUNT_BIG(*) FROM rpt.cfg_threshold), @exp_rows_cfg);

INSERT INTO #Checks (gate_id, check_name, expected_value, actual_value)
SELECT 'G1', CONCAT('Row count rpt = gold: ', table_name), gold_rows, rpt_rows
FROM #Recon
WHERE gold_rows IS NOT NULL;

INSERT INTO #Checks (gate_id, check_name, expected_value, actual_value)
SELECT 'G1', CONCAT('Row count rpt = documented: ', table_name), expected_rows, rpt_rows
FROM #Recon;

INSERT INTO #Checks (gate_id, check_name, expected_value, actual_value, detail)
VALUES
 ('G1', 'Expected tables present in rpt', @exp_rpt_tables,
   (SELECT COUNT(*) FROM #ExpRpt AS e
     WHERE OBJECT_ID(CONCAT(N'rpt.', e.table_name), N'U') IS NOT NULL), NULL),
 ('G1', 'Unexpected tables in rpt', 0,
   (SELECT COUNT(*) FROM sys.tables AS t
     WHERE t.schema_id = SCHEMA_ID(N'rpt')
       AND t.name NOT IN (SELECT table_name FROM #ExpRpt)),
   (SELECT STRING_AGG(CAST(t.name AS NVARCHAR(MAX)), ', ')
      FROM sys.tables AS t
     WHERE t.schema_id = SCHEMA_ID(N'rpt')
       AND t.name NOT IN (SELECT table_name FROM #ExpRpt))),
 ('G1', 'Tables in gold', @exp_gold_tables,
   (SELECT COUNT(*) FROM sys.tables WHERE schema_id = SCHEMA_ID(N'gold')), NULL);

/* --- 1e. Content that must be identical to gold ---------------------------
   EXCEPT is NULL-safe. With equal row counts (1d) and unique keys (1c), an
   empty difference means the content is identical. */
INSERT INTO #Checks (gate_id, check_name, expected_value, actual_value)
VALUES
 ('G1', 'dim_date rows that differ from gold', 0,
   (SELECT COUNT(*) FROM (
        SELECT date_key, full_date, [year], month_number, year_month, year_month_sort,
               is_working_day, is_month_end, is_week_end, is_closed_period, relative_month_offset
          FROM rpt.dim_date
        EXCEPT
        SELECT date_key, full_date, [year], month_number, year_month, year_month_sort,
               is_working_day, is_month_end, is_week_end, is_closed_period, relative_month_offset
          FROM gold.dim_date) AS x)),
 ('G1', 'dim_role rows that differ from gold job_role + department', 0,
   (SELECT COUNT(*) FROM (
        SELECT job_role_key, department_name, business_unit, job_title, job_level, job_level_sort,
               role_criticality, role_criticality_sort, target_regrettable_rate, target_ttf_working_days
          FROM rpt.dim_role
        EXCEPT
        SELECT r.job_role_key, d.department_name, d.business_unit, r.job_title, r.job_level, r.job_level_sort,
               r.role_criticality, r.criticality_sort, d.target_regrettable_rate, d.target_ttf_working_days
          FROM gold.dim_job_role AS r
          INNER JOIN gold.dim_department AS d ON d.department_key = r.department_key) AS x)),
 ('G1', 'dim_site rows that differ from gold dim_location', 0,
   (SELECT COUNT(*) FROM (
        SELECT site_key, site_name FROM rpt.dim_site
        EXCEPT
        SELECT location_key, location_name FROM gold.dim_location) AS x)),
 ('G1', 'dim_tenure_band rows that differ from gold', 0,
   (SELECT COUNT(*) FROM (
        SELECT tenure_band_key, tenure_band, tenure_band_sort FROM rpt.dim_tenure_band
        EXCEPT
        SELECT tenure_band_key, tenure_band, tenure_band_sort FROM gold.dim_tenure_band) AS x)),
 ('G1', 'fact_employee_monthly rows that differ from gold', 0,
   (SELECT COUNT(*) FROM (
        SELECT emp_snapshot_key, snapshot_date_key, employee_key, job_role_key, site_key, tenure_band_key
          FROM rpt.fact_employee_monthly
        EXCEPT
        SELECT emp_snapshot_key, snapshot_date_key, employee_key, job_role_key, location_key, tenure_band_key
          FROM gold.fact_employee_monthly) AS x)),
 ('G1', 'fact_headcount_plan_monthly rows that differ from gold', 0,
   (SELECT COUNT(*) FROM (
        SELECT plan_snapshot_key, snapshot_date_key, job_role_key, site_key, approved_headcount_plan
          FROM rpt.fact_headcount_plan_monthly
        EXCEPT
        SELECT plan_snapshot_key, snapshot_date_key, job_role_key, location_key, approved_headcount_plan
          FROM gold.fact_headcount_plan_monthly) AS x)),
 ('G1', 'fact_separation pass-through columns that differ from gold', 0,
   (SELECT COUNT(*) FROM (
        SELECT separation_key, exit_date_key, employee_key, job_role_key, site_key,
               exit_reason, is_regrettable_flag, is_addressable_flag
          FROM rpt.fact_separation
        EXCEPT
        SELECT separation_key, exit_date_key, employee_key, job_role_key, location_key,
               exit_reason, is_regrettable_flag, is_addressable_flag
          FROM gold.fact_separation) AS x)),
 ('G1', 'fact_vacancy_weekly pass-through columns that differ from gold', 0,
   (SELECT COUNT(*) FROM (
        SELECT vacancy_week_key, snapshot_date_key, job_role_key, site_key,
               requisition_code, requisition_type, vacancy_status, is_active_flag
          FROM rpt.fact_vacancy_weekly
        EXCEPT
        SELECT v.vacancy_snapshot_key, v.snapshot_date_key, v.job_role_key, v.location_key,
               q.requisition_code, q.requisition_type, v.vacancy_status, v.is_active_burn_flag
          FROM gold.fact_vacancy_weekly AS v
          INNER JOIN gold.dim_requisition AS q ON q.requisition_key = v.requisition_key) AS x)),
 ('G1', 'Exits whose tenure band was recomputed (documented correction)', @exp_tenure_band_fixes,
   (SELECT COUNT(*)
      FROM rpt.fact_separation AS g
      INNER JOIN gold.fact_separation AS w ON w.separation_key = g.separation_key
     WHERE g.tenure_band_key <> w.tenure_band_key));

/* ============================================================================
   G2: HEADCOUNT IDENTITY - Headcount(t) = Headcount(t-1) + joiners - exits
   Joiners come from gold.fact_hiring (hiring is not carried into rpt).
   ============================================================================ */
;WITH hc AS
(
    SELECT snapshot_date_key, COUNT(*) AS headcount
    FROM rpt.fact_employee_monthly
    GROUP BY snapshot_date_key
),
closed AS
(
    SELECT d.year_month, d.full_date, hc.headcount,
           LAG(hc.headcount) OVER (ORDER BY d.full_date) AS headcount_prev,
           LAG(d.full_date)  OVER (ORDER BY d.full_date) AS full_date_prev
    FROM rpt.dim_date AS d
    INNER JOIN hc ON hc.snapshot_date_key = d.date_key
    WHERE d.is_month_end = 1
      AND d.is_closed_period = 1
),
joiners AS
(
    SELECT d.year_month, COUNT(*) AS n
    FROM gold.fact_hiring AS h
    INNER JOIN rpt.dim_date AS d ON d.date_key = h.hire_date_key
    WHERE h.is_internal_fill = 0
    GROUP BY d.year_month
),
exits AS
(
    SELECT d.year_month, COUNT(*) AS n
    FROM rpt.fact_separation AS s
    INNER JOIN rpt.dim_date AS d ON d.date_key = s.exit_date_key
    GROUP BY d.year_month
)
SELECT c.year_month, c.full_date, c.headcount, c.headcount_prev, c.full_date_prev,
       ISNULL(j.n, 0) AS joiners,
       ISNULL(e.n, 0) AS exits
INTO #Flow
FROM closed AS c
LEFT JOIN joiners AS j ON j.year_month = c.year_month
LEFT JOIN exits   AS e ON e.year_month = c.year_month
WHERE c.headcount_prev IS NOT NULL;

INSERT INTO #Checks (gate_id, check_name, expected_value, actual_value, detail)
VALUES
 ('G2', 'Closed-month transitions verified', @exp_transitions,
        (SELECT COUNT(*) FROM #Flow), NULL),
 ('G2', 'Months where headcount identity breaks', 0,
        (SELECT COUNT(*) FROM #Flow WHERE headcount <> headcount_prev + joiners - exits),
        (SELECT STRING_AGG(CAST(year_month AS NVARCHAR(MAX)), ', ')
           FROM (SELECT TOP (12) year_month FROM #Flow
                 WHERE headcount <> headcount_prev + joiners - exits
                 ORDER BY full_date) AS q)),
 ('G2', 'Transitions that skip a month', 0,
        (SELECT COUNT(*) FROM #Flow WHERE DATEDIFF(MONTH, full_date_prev, full_date) <> 1), NULL),
 ('G2', 'Employees with more than one row in a month', 0,
   (SELECT COUNT(*) FROM (SELECT employee_key, snapshot_date_key
                            FROM rpt.fact_employee_monthly
                           GROUP BY employee_key, snapshot_date_key
                          HAVING COUNT(*) > 1) AS x), NULL),
 ('G2', 'Employee snapshot rows not on a closed month-end', 0,
   (SELECT COUNT(*) FROM rpt.fact_employee_monthly AS e
      LEFT JOIN rpt.dim_date AS d ON d.date_key = e.snapshot_date_key
     WHERE d.is_month_end IS NULL OR d.is_month_end <> 1
        OR d.is_closed_period IS NULL OR d.is_closed_period <> 1), NULL);

/* ============================================================================
   G3: EXIT LINKAGE - exits end a snapshot run
   ============================================================================ */
DECLARE @g3_total INT = (SELECT COUNT(*) FROM rpt.fact_separation);
DECLARE @g3_intra INT =
(
    SELECT COUNT(*) FROM rpt.fact_separation AS s
    WHERE NOT EXISTS (SELECT 1 FROM rpt.fact_employee_monthly AS e
                      WHERE e.employee_key = s.employee_key)
);

INSERT INTO #Checks (gate_id, check_name, expected_value, actual_value, detail)
VALUES
 ('G3', 'Total exits', @exp_rows_separation, @g3_total, NULL),
 ('G3', 'Intra-month exits (never in a snapshot)', @exp_intramonth_exits, @g3_intra, NULL),
 ('G3', 'Snapshot-ending exits', @exp_snapshot_exits, @g3_total - @g3_intra, NULL),
 ('G3', 'Exits with a snapshot in or after the exit month', 0,
   (SELECT COUNT(*)
      FROM rpt.fact_separation AS s
      INNER JOIN rpt.dim_date AS x ON x.date_key = s.exit_date_key
      WHERE EXISTS (SELECT 1
                      FROM rpt.fact_employee_monthly AS e
                      INNER JOIN rpt.dim_date AS d ON d.date_key = e.snapshot_date_key
                     WHERE e.employee_key = s.employee_key
                       AND d.full_date >= DATEADD(DAY, 1, EOMONTH(x.full_date, -1)))), NULL),
 ('G3', 'Exits whose last snapshot is not the month before exit', 0,
   (SELECT COUNT(*)
      FROM rpt.fact_separation AS s
      INNER JOIN rpt.dim_date AS x ON x.date_key = s.exit_date_key
      CROSS APPLY (SELECT MAX(d.full_date) AS last_snap
                     FROM rpt.fact_employee_monthly AS e
                     INNER JOIN rpt.dim_date AS d ON d.date_key = e.snapshot_date_key
                    WHERE e.employee_key = s.employee_key) AS l
     WHERE l.last_snap IS NOT NULL
       AND l.last_snap <> EOMONTH(x.full_date, -1)), NULL);

/* ============================================================================
   G4: COST INTEGRITY - NULL-safe
   ============================================================================ */
INSERT INTO #Checks (gate_id, check_name, expected_value, actual_value)
VALUES
 ('G4', 'On Hold rows with non-zero cost', 0,
   (SELECT COUNT(*) FROM rpt.fact_vacancy_weekly
     WHERE vacancy_status = N'On Hold'
       AND (weekly_vacancy_cash_cost_php IS NULL OR weekly_opportunity_risk_php IS NULL
            OR weekly_vacancy_cash_cost_php <> 0 OR weekly_opportunity_risk_php <> 0))),
 ('G4', 'Inactive rows with non-zero cost', 0,
   (SELECT COUNT(*) FROM rpt.fact_vacancy_weekly
     WHERE is_active_flag = 0
       AND (weekly_vacancy_cash_cost_php IS NULL OR weekly_opportunity_risk_php IS NULL
            OR weekly_vacancy_cash_cost_php <> 0 OR weekly_opportunity_risk_php <> 0))),
 ('G4', 'Weekly working days NULL or outside 1..5', 0,
   (SELECT COUNT(*) FROM rpt.fact_vacancy_weekly
     WHERE working_days_open_in_week IS NULL
        OR working_days_open_in_week < 1
        OR working_days_open_in_week > 5)),
 ('G4', 'Weekly working days exceed the working days in that calendar week', 0,
   (SELECT COUNT(*)
      FROM rpt.fact_vacancy_weekly AS f
      INNER JOIN rpt.dim_date AS d ON d.date_key = f.snapshot_date_key
      CROSS APPLY (SELECT COUNT(*) AS wd
                     FROM rpt.dim_date AS w
                    WHERE w.full_date BETWEEN DATEADD(DAY, -6, d.full_date) AND d.full_date
                      AND w.is_working_day = 1) AS c
     WHERE f.working_days_open_in_week > c.wd)),
 ('G4', 'Vacancy costs NULL or negative', 0,
   (SELECT COUNT(*) FROM rpt.fact_vacancy_weekly
     WHERE weekly_vacancy_cash_cost_php IS NULL OR weekly_vacancy_cash_cost_php < 0
        OR weekly_opportunity_risk_php  IS NULL OR weekly_opportunity_risk_php  < 0)),
 ('G4', 'Separation costs NULL or negative', 0,
   (SELECT COUNT(*) FROM rpt.fact_separation
     WHERE replacement_cash_cost_php    IS NULL OR replacement_cash_cost_php    < 0
        OR replacement_ramp_up_cost_php IS NULL OR replacement_ramp_up_cost_php < 0));

/* ============================================================================
   G5: COST RECONCILIATION - role backfill cost vs gold hiring actuals
   Every role must be compared; a role missing either side is a failure.
   ============================================================================ */
;WITH sep AS
(
    SELECT r.job_role_key,
           AVG( CAST(r.replacement_cash_cost_php    AS DECIMAL(19,4))
              - CAST(w.cash_offboarding_cost_php    AS DECIMAL(19,4))
              + CAST(r.replacement_ramp_up_cost_php AS DECIMAL(19,4)) ) AS avg_backfill_php
    FROM rpt.fact_separation AS r
    INNER JOIN gold.fact_separation AS w ON w.separation_key = r.separation_key
    GROUP BY r.job_role_key
),
hir AS
(
    SELECT job_role_key,
           AVG(CAST(total_hiring_cost_php AS DECIMAL(19,4))) AS avg_hiring_php
    FROM gold.fact_hiring
    WHERE is_internal_fill = 0
    GROUP BY job_role_key
)
SELECT ro.job_role_key,
       s.avg_backfill_php,
       h.avg_hiring_php,
       CASE WHEN h.avg_hiring_php > 0
            THEN s.avg_backfill_php / h.avg_hiring_php END AS ratio
INTO #RoleRecon
FROM rpt.dim_role AS ro
LEFT JOIN sep AS s ON s.job_role_key = ro.job_role_key
LEFT JOIN hir AS h ON h.job_role_key = ro.job_role_key;

INSERT INTO #Checks (gate_id, check_name, expected_value, actual_value, detail)
VALUES
 ('G5', 'Roles compared (ratio computable)', @exp_roles,
        (SELECT COUNT(*) FROM #RoleRecon WHERE ratio IS NOT NULL),
        (SELECT STRING_AGG(CAST(job_role_key AS NVARCHAR(MAX)), ', ')
           FROM #RoleRecon WHERE ratio IS NULL)),
 ('G5', 'Roles outside the tolerance band', 0,
        (SELECT COUNT(*) FROM #RoleRecon
          WHERE ratio < @g5_ratio_low OR ratio > @g5_ratio_high),
        (SELECT STRING_AGG(CAST(CONCAT(job_role_key, '=', CAST(ratio AS DECIMAL(9,4))) AS NVARCHAR(MAX)), ', ')
           FROM #RoleRecon WHERE ratio < @g5_ratio_low OR ratio > @g5_ratio_high));

/* ============================================================================
   G6: FLAG INTEGRITY - NULL-safe
   Regrettable = voluntary exit with a top rating. Rating key @rating_second_key
   is allowed only because of the documented rating correction (77 exits).
   ============================================================================ */
INSERT INTO #Checks (gate_id, check_name, expected_value, actual_value)
VALUES
 ('G6', 'Flag values NULL or not 0/1', 0,
   (SELECT COUNT(*) FROM rpt.fact_separation
     WHERE is_regrettable_flag IS NULL OR is_regrettable_flag NOT IN (0, 1)
        OR is_addressable_flag IS NULL OR is_addressable_flag NOT IN (0, 1))),
 ('G6', 'Flags that differ from gold', 0,
   (SELECT COUNT(*) FROM (
        SELECT separation_key, is_regrettable_flag, is_addressable_flag FROM rpt.fact_separation
        EXCEPT
        SELECT separation_key, is_regrettable_flag, is_addressable_flag FROM gold.fact_separation) AS x)),
 ('G6', 'Regrettable but not voluntary with rating in (top, second)', 0,
   (SELECT COUNT(*)
      FROM rpt.fact_separation AS r
      INNER JOIN gold.fact_separation AS w ON w.separation_key = r.separation_key
     WHERE r.is_regrettable_flag = 1
       AND (w.exit_type IS NULL OR w.exit_type <> N'Voluntary'
            OR w.performance_rating_key IS NULL
            OR w.performance_rating_key NOT IN (@rating_top_key, @rating_second_key)))),
 ('G6', 'Voluntary top-rating exits not flagged regrettable', 0,
   (SELECT COUNT(*)
      FROM rpt.fact_separation AS r
      INNER JOIN gold.fact_separation AS w ON w.separation_key = r.separation_key
     WHERE w.exit_type = N'Voluntary'
       AND w.performance_rating_key = @rating_top_key
       AND r.is_regrettable_flag <> 1)),
 ('G6', 'Regrettable exits carrying a non-top rating in gold (documented correction)', @exp_rating_fixes,
   (SELECT COUNT(*) FROM gold.fact_separation
     WHERE is_regrettable_flag = 1 AND performance_rating_key <> @rating_top_key)),
 ('G6', 'Addressable flag disagrees with the reason mapping', 0,
   (SELECT COUNT(*) FROM rpt.fact_separation
     WHERE exit_reason IS NULL
        OR is_addressable_flag IS NULL
        OR is_addressable_flag <> CASE WHEN exit_reason IN (N'Compensation', N'Career Growth',
                                                            N'Manager/Leadership', N'Workload/Burnout')
                                       THEN 1 ELSE 0 END));

/* ============================================================================
   G7: CALENDAR INTEGRITY - independent of DATEFIRST and language settings
   1900-01-01 was a Monday, so DATEDIFF % 7 = 4 is Friday, 5 Saturday, 6 Sunday.
   ============================================================================ */
INSERT INTO #Checks (gate_id, check_name, expected_value, actual_value)
VALUES
 ('G7', 'Rows where is_week_end is not exactly the Fridays', 0,
   (SELECT COUNT(*) FROM rpt.dim_date
     WHERE is_week_end IS NULL
        OR is_week_end <> CASE WHEN DATEDIFF(DAY, '19000101', full_date) % 7 = 4 THEN 1 ELSE 0 END)),
 ('G7', 'Saturdays or Sundays flagged as working days', 0,
   (SELECT COUNT(*) FROM rpt.dim_date
     WHERE DATEDIFF(DAY, '19000101', full_date) % 7 IN (5, 6)
       AND ISNULL(is_working_day, 1) = 1)),
 ('G7', 'Rows where is_month_end is not exactly the last day of the month', 0,
   (SELECT COUNT(*) FROM rpt.dim_date
     WHERE is_month_end IS NULL
        OR is_month_end <> CASE WHEN full_date = EOMONTH(full_date) THEN 1 ELSE 0 END)),
 ('G7', 'Calendar rows', @exp_rows_dim_date, (SELECT COUNT(*) FROM rpt.dim_date)),
 ('G7', 'Calendar gaps (days missing between first and last date)', 0,
   (SELECT DATEDIFF(DAY, MIN(full_date), MAX(full_date)) + 1 - COUNT(*) FROM rpt.dim_date)),
 ('G7', 'Days between expected and actual first date', 0,
   (SELECT ABS(DATEDIFF(DAY, @cal_start, MIN(full_date))) FROM rpt.dim_date)),
 ('G7', 'Days between expected and actual last date', 0,
   (SELECT ABS(DATEDIFF(DAY, @cal_end, MAX(full_date))) FROM rpt.dim_date)),
 ('G7', 'Month-end dates', @exp_month_ends,
   (SELECT COUNT(*) FROM rpt.dim_date WHERE is_month_end = 1));

/* ============================================================================
   G8: PLAN AND TARGETS - full month-end x role x site grid, targets, config
   ============================================================================ */
DECLARE @esc DECIMAL(19,4) =
(
    SELECT MAX(TRY_CAST(parameter_value AS DECIMAL(19,4)))
    FROM rpt.cfg_threshold
    WHERE parameter_name = N'escalation_calendar_days'
);

INSERT INTO #Checks (gate_id, check_name, expected_value, actual_value)
VALUES
 ('G8', 'Plan rows = month-ends x roles x sites',
        @exp_month_ends * @exp_roles * @exp_sites,
        (SELECT COUNT(*) FROM rpt.fact_headcount_plan_monthly)),
 ('G8', 'Plan rows equal the documented row count',
        @exp_rows_plan,
        (SELECT COUNT(*) FROM rpt.fact_headcount_plan_monthly)),
 ('G8', 'Distinct (month, role, site) combinations',
        @exp_month_ends * @exp_roles * @exp_sites,
        (SELECT COUNT(*) FROM (SELECT DISTINCT snapshot_date_key, job_role_key, site_key
                                 FROM rpt.fact_headcount_plan_monthly) AS x)),
 ('G8', 'Grid combinations missing from the plan', 0,
   (SELECT COUNT(*) FROM (
        SELECT d.date_key, r.job_role_key, s.site_key
          FROM rpt.dim_date AS d
          CROSS JOIN rpt.dim_role AS r
          CROSS JOIN rpt.dim_site AS s
         WHERE d.is_month_end = 1
        EXCEPT
        SELECT snapshot_date_key, job_role_key, site_key
          FROM rpt.fact_headcount_plan_monthly) AS m)),
 ('G8', 'Plan rows not on a month-end date', 0,
   (SELECT COUNT(*) FROM rpt.fact_headcount_plan_monthly AS p
      LEFT JOIN rpt.dim_date AS d ON d.date_key = p.snapshot_date_key
     WHERE d.is_month_end IS NULL OR d.is_month_end <> 1)),
 ('G8', 'approved_headcount_plan NULL or negative', 0,
   (SELECT COUNT(*) FROM rpt.fact_headcount_plan_monthly
     WHERE approved_headcount_plan IS NULL OR approved_headcount_plan < 0)),
 ('G8', 'Departments whose targets differ between their roles', 0,
   (SELECT COUNT(*) FROM (SELECT department_name
                            FROM rpt.dim_role
                           GROUP BY department_name
                          HAVING COUNT(DISTINCT target_regrettable_rate) > 1
                              OR COUNT(DISTINCT target_ttf_working_days) > 1) AS x)),
 ('G8', 'Sites not matching the documented name and sort order', 0,
   (SELECT COUNT(*) FROM rpt.dim_site AS s
     WHERE NOT EXISTS (SELECT 1
                         FROM (VALUES (N'Metro Manila', 1), (N'Cebu', 2),
                                      (N'Cavite', 3), (N'Remote', 4)) AS v(nm, srt)
                        WHERE v.nm = s.site_name AND v.srt = s.site_sort))),
 ('G8', 'cfg_threshold: duplicate parameter_name values', 0,
   (SELECT COUNT(*) FROM (SELECT parameter_name FROM rpt.cfg_threshold
                           GROUP BY parameter_name HAVING COUNT(*) > 1) AS x)),
 ('G8', 'cfg_threshold: required parameters present', 3,
   (SELECT COUNT(*) FROM (VALUES (N'seat_short_trigger'), (N'past_sla_trigger'),
                                 (N'escalation_calendar_days')) AS r(p)
     WHERE EXISTS (SELECT 1 FROM rpt.cfg_threshold AS c WHERE c.parameter_name = r.p))),
 ('G8', 'cfg_threshold: escalation_calendar_days is not a positive number', 0,
   CASE WHEN @esc IS NOT NULL AND @esc > 0 THEN 0 ELSE 1 END);

/* ============================================================================
   G9: STATUS COHERENCE - one row per requisition per week, consistent over time

   Calendar days vs working days: cumulative working days count the open date
   and cumulative calendar days can trail them by one day (observed maximum
   shortfall = 1 on 1,117 rows). The check allows that one day and fails on
   anything larger, which would be a real recomputation error.
   ============================================================================ */
INSERT INTO #Checks (gate_id, check_name, expected_value, actual_value)
VALUES
 ('G9', 'Requisition-weeks with more than one row', 0,
   (SELECT COUNT(*) FROM (SELECT requisition_code, snapshot_date_key
                            FROM rpt.fact_vacancy_weekly
                           GROUP BY requisition_code, snapshot_date_key
                          HAVING COUNT(*) > 1) AS dup)),
 ('G9', 'Rows with blank requisition_code', 0,
   (SELECT COUNT(*) FROM rpt.fact_vacancy_weekly
     WHERE requisition_code IS NULL OR LTRIM(RTRIM(requisition_code)) = N'')),
 ('G9', 'Snapshot dates that are not week-end (Friday) dates', 0,
   (SELECT COUNT(*) FROM rpt.fact_vacancy_weekly AS f
      LEFT JOIN rpt.dim_date AS d ON d.date_key = f.snapshot_date_key
     WHERE d.is_week_end IS NULL OR d.is_week_end <> 1)),
 ('G9', 'Requisitions whose role, site or type changes between weeks', 0,
   (SELECT COUNT(*) FROM (SELECT requisition_code
                            FROM rpt.fact_vacancy_weekly
                           GROUP BY requisition_code
                          HAVING COUNT(DISTINCT job_role_key) > 1
                              OR COUNT(DISTINCT site_key) > 1
                              OR COUNT(DISTINCT requisition_type) > 1) AS x)),
 ('G9', 'Rows where cumulative working days go down week over week', 0,
   (SELECT COUNT(*) FROM (
        SELECT f.cumulative_working_days_open AS cur_days,
               LAG(f.cumulative_working_days_open)
                   OVER (PARTITION BY f.requisition_code ORDER BY d.full_date) AS prev_days
          FROM rpt.fact_vacancy_weekly AS f
          INNER JOIN rpt.dim_date AS d ON d.date_key = f.snapshot_date_key) AS x
     WHERE x.cur_days < x.prev_days)),
 ('G9', 'Rows where calendar days trail cumulative working days by more than the allowed shortfall', 0,
   (SELECT COUNT(*) FROM rpt.fact_vacancy_weekly
     WHERE cumulative_calendar_days_open + @max_calendar_shortfall < cumulative_working_days_open)),
 ('G9', 'On Hold rows still flagged active', 0,
   (SELECT COUNT(*) FROM rpt.fact_vacancy_weekly
     WHERE vacancy_status = N'On Hold' AND is_active_flag = 1)),
 ('G9', 'Rows whose cumulative working days differ from gold (documented recompute)', @exp_cum_wd_changes,
   (SELECT COUNT(*)
      FROM rpt.fact_vacancy_weekly AS g
      INNER JOIN gold.fact_vacancy_weekly AS w ON w.vacancy_snapshot_key = g.vacancy_week_key
     WHERE g.cumulative_working_days_open <> w.cumulative_working_days_open)),
 ('G9', 'Escalated rows below the escalation threshold', 0,
   CASE WHEN @esc IS NULL THEN NULL ELSE
     (SELECT COUNT(*) FROM rpt.fact_vacancy_weekly
       WHERE is_escalated_flag = 1 AND cumulative_calendar_days_open < @esc) END);

/* ============================================================================
   G10: PRIVACY - no personal-data or money-detail columns in [rpt]
   Whole-word matching for short tokens, so "rating" does not match "tin" and
   "is_addressable_flag" does not match "address".
   ============================================================================ */
SELECT c.TABLE_NAME AS table_name, c.COLUMN_NAME AS column_name
INTO #PrivacyHits
FROM INFORMATION_SCHEMA.COLUMNS AS c
WHERE c.TABLE_SCHEMA = N'rpt'
  AND (
        EXISTS (SELECT 1
                  FROM (VALUES (N'email'), (N'phone'), (N'birth'), (N'salary'),
                               (N'payroll'), (N'burden')) AS s(sub)
                 WHERE LOWER(c.COLUMN_NAME) LIKE N'%' + s.sub + N'%')
     OR EXISTS (SELECT 1
                  FROM (VALUES (N'dob'), (N'ssn'), (N'tin'), (N'sss'), (N'wage'), (N'wages'),
                               (N'nric'), (N'passport'), (N'philhealth'), (N'pagibig'),
                               (N'address')) AS t(tok)
                 WHERE N'_' + LOWER(c.COLUMN_NAME) + N'_' LIKE N'%[_]' + t.tok + N'[_]%')
     OR LOWER(c.COLUMN_NAME) IN (N'name', N'employee_name', N'first_name', N'last_name',
                                 N'full_name', N'recruiter_name')
     OR (LOWER(c.COLUMN_NAME) LIKE N'%[_]name'
         AND LOWER(c.COLUMN_NAME) NOT IN (N'department_name', N'site_name', N'parameter_name'))
      );

INSERT INTO #Checks (gate_id, check_name, expected_value, actual_value, detail)
SELECT 'G10', 'Personal-data or salary-detail columns in rpt', 0,
       (SELECT COUNT(*) FROM #PrivacyHits),
       (SELECT STRING_AGG(CAST(CONCAT(table_name, '.', column_name) AS NVARCHAR(MAX)), ', ')
          FROM #PrivacyHits);

/* ============================================================================
   EVIDENCE for checks that can report more than a count
   ============================================================================ */
UPDATE #Checks
SET detail = (SELECT CONCAT('max shortfall = ',
                     MAX(cumulative_working_days_open - cumulative_calendar_days_open), ' days')
                FROM rpt.fact_vacancy_weekly
               WHERE cumulative_calendar_days_open + @max_calendar_shortfall < cumulative_working_days_open)
WHERE gate_id = 'G9'
  AND check_name = 'Rows where calendar days trail cumulative working days by more than the allowed shortfall';

/* ============================================================================
   FINAL AUDIT OUTPUT
   ============================================================================ */
SELECT g.gate_id,
       CAST(SUBSTRING(g.gate_id, 2, 10) AS INT) AS gate_num,
       g.gate_name,
       ISNULL(s.checks_run, 0)    AS checks_run,
       ISNULL(s.checks_failed, 0) AS checks_failed,
       CASE WHEN ISNULL(s.checks_run, 0) = 0 THEN 'FAIL'
            WHEN s.checks_failed = 0         THEN 'PASS'
            ELSE 'FAIL' END AS status,
       s.failing
INTO #GateSummary
FROM #Gates AS g
LEFT JOIN
(
    SELECT gate_id,
           COUNT(*)          AS checks_run,
           SUM(1 - passed)   AS checks_failed,
           STRING_AGG(CASE WHEN passed = 0
                           THEN CAST(CONCAT(check_name,
                                            ' [expected ', ISNULL(CAST(expected_value AS VARCHAR(20)), 'NULL'),
                                            ', actual ',   ISNULL(CAST(actual_value   AS VARCHAR(20)), 'NULL'), ']',
                                            CASE WHEN detail IS NOT NULL THEN CONCAT(' ', detail) END)
                                     AS NVARCHAR(MAX)) END,
                      N'; ') AS failing
    FROM #Checks
    GROUP BY gate_id
) AS s ON s.gate_id = g.gate_id;

/* Result set 1: one row per gate */
SELECT gate_id, gate_name, checks_run, checks_failed, status, failing
FROM #GateSummary
ORDER BY gate_num;

/* Result set 2: every individual check */
SELECT c.gate_id,
       c.check_name,
       c.expected_value,
       c.actual_value,
       c.deviation,
       CASE WHEN c.passed = 1 THEN 'PASS' ELSE 'FAIL' END AS status,
       c.detail
FROM #Checks AS c
ORDER BY CAST(SUBSTRING(c.gate_id, 2, 10) AS INT), c.check_id;

DECLARE @FailSummary NVARCHAR(MAX);

SELECT @FailSummary = STRING_AGG(
           CAST(CONCAT(gate_id, ' ', gate_name, ': ', ISNULL(failing, 'no checks ran')) AS NVARCHAR(MAX)),
           N' | ') WITHIN GROUP (ORDER BY gate_num)
FROM #GateSummary
WHERE status = 'FAIL';

IF @FailSummary IS NOT NULL
BEGIN
    DECLARE @ErrMsg NVARCHAR(2048) = LEFT(CONCAT(N'Validation failed in [rpt] -> ', @FailSummary), 2048);
    THROW 52001, @ErrMsg, 1;
END;
GO
