/*=============================================================================
  03_bulk_load_gold.sql
  Northstar Digital Services — Workforce Economics
  Full reload of all 16 [gold] tables from generated CSV files.

  Usage:
    1. Update @DataDir to the local folder containing the 16 gold CSV files
       (must include trailing backslash, readable by the SQL Server service account).
    2. Requires SQL Server 2017+ for FORMAT = 'CSV'.
=============================================================================*/

USE NorthstarWorkforce;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @DataDir NVARCHAR(400) = N'[path_to_folder]';
DECLARE @TableName SYSNAME;
DECLARE @Sql NVARCHAR(MAX);

BEGIN TRY
    BEGIN TRANSACTION;

    -- 1. Clear existing data in reverse foreign-key order (facts -> child dims -> parent dims)
    DELETE FROM gold.fact_separation;
    DELETE FROM gold.fact_vacancy_weekly;
    DELETE FROM gold.fact_hiring;
    DELETE FROM gold.fact_employee_monthly;
    DELETE FROM gold.fact_headcount_plan_monthly;

    DELETE FROM gold.dim_scenario_assumptions;
    DELETE FROM gold.dim_requisition;
    DELETE FROM gold.dim_employee_profile;
    DELETE FROM gold.dim_tenure_band;
    DELETE FROM gold.dim_performance_rating;
    DELETE FROM gold.dim_manager_team;
    DELETE FROM gold.dim_employment_type;
    DELETE FROM gold.dim_location;
    DELETE FROM gold.dim_job_role;
    DELETE FROM gold.dim_department;
    DELETE FROM gold.dim_date;

    -- 2. Bulk-load all 16 tables in foreign-key dependency order
    DECLARE @LoadOrder TABLE
    (
        load_seq   INT     NOT NULL PRIMARY KEY,
        table_name SYSNAME NOT NULL
    );

    INSERT INTO @LoadOrder (load_seq, table_name)
    VALUES
        -- Parent dimensions
        ( 1, N'dim_date'),
        ( 2, N'dim_department'),
        ( 3, N'dim_job_role'),
        ( 4, N'dim_location'),
        ( 5, N'dim_employment_type'),
        ( 6, N'dim_manager_team'),
        ( 7, N'dim_performance_rating'),
        ( 8, N'dim_tenure_band'),
        ( 9, N'dim_employee_profile'),
        (10, N'dim_requisition'),
        (11, N'dim_scenario_assumptions'),
        -- Facts
        (12, N'fact_headcount_plan_monthly'),
        (13, N'fact_employee_monthly'),
        (14, N'fact_hiring'),
        (15, N'fact_vacancy_weekly'),
        (16, N'fact_separation');

    DECLARE @Seq INT = 1;
    DECLARE @MaxSeq INT = (SELECT MAX(load_seq) FROM @LoadOrder);

    WHILE @Seq <= @MaxSeq
    BEGIN
        SELECT @TableName = table_name
        FROM @LoadOrder
        WHERE load_seq = @Seq;

        SET @Sql = N'
            BULK INSERT gold.' + QUOTENAME(@TableName) + N'
            FROM N''' + REPLACE(@DataDir + @TableName + N'.csv', N'''', N'''''') + N'''
            WITH
            (
                FORMAT            = ''CSV'',
                FIRSTROW          = 2,
                FIELDTERMINATOR   = '','',
                ROWTERMINATOR     = ''0x0a'',
                CODEPAGE          = ''65001'',
                KEEPNULLS,
                CHECK_CONSTRAINTS,
                TABLOCK
            );';

        EXEC sys.sp_executesql @Sql;
        SET @Seq += 1;
    END;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO

-- 3. Post-load row counts
SELECT 'gold.dim_date' AS table_name, COUNT_BIG(*) AS row_count FROM gold.dim_date
UNION ALL SELECT 'gold.dim_department', COUNT_BIG(*) FROM gold.dim_department
UNION ALL SELECT 'gold.dim_employee_profile', COUNT_BIG(*) FROM gold.dim_employee_profile
UNION ALL SELECT 'gold.dim_employment_type', COUNT_BIG(*) FROM gold.dim_employment_type
UNION ALL SELECT 'gold.dim_job_role', COUNT_BIG(*) FROM gold.dim_job_role
UNION ALL SELECT 'gold.dim_location', COUNT_BIG(*) FROM gold.dim_location
UNION ALL SELECT 'gold.dim_manager_team', COUNT_BIG(*) FROM gold.dim_manager_team
UNION ALL SELECT 'gold.dim_performance_rating', COUNT_BIG(*) FROM gold.dim_performance_rating
UNION ALL SELECT 'gold.dim_requisition', COUNT_BIG(*) FROM gold.dim_requisition
UNION ALL SELECT 'gold.dim_scenario_assumptions', COUNT_BIG(*) FROM gold.dim_scenario_assumptions
UNION ALL SELECT 'gold.dim_tenure_band', COUNT_BIG(*) FROM gold.dim_tenure_band
UNION ALL SELECT 'gold.fact_employee_monthly', COUNT_BIG(*) FROM gold.fact_employee_monthly
UNION ALL SELECT 'gold.fact_headcount_plan_monthly', COUNT_BIG(*) FROM gold.fact_headcount_plan_monthly
UNION ALL SELECT 'gold.fact_hiring', COUNT_BIG(*) FROM gold.fact_hiring
UNION ALL SELECT 'gold.fact_separation', COUNT_BIG(*) FROM gold.fact_separation
UNION ALL SELECT 'gold.fact_vacancy_weekly', COUNT_BIG(*) FROM gold.fact_vacancy_weekly
ORDER BY table_name;
GO
