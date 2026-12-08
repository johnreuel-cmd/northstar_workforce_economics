/*=============================================================================
  01_create_database.sql
  Northstar Digital Services — Workforce Economics
  Creates the target database and the [gold] and [rpt] schemas.
=============================================================================*/

USE master;
GO

IF DB_ID(N'NorthstarWorkforce') IS NULL
BEGIN
    CREATE DATABASE NorthstarWorkforce;
END;
GO

USE NorthstarWorkforce;
GO

IF SCHEMA_ID(N'gold') IS NULL
    EXEC(N'CREATE SCHEMA gold AUTHORIZATION dbo;');
GO

IF SCHEMA_ID(N'rpt') IS NULL
    EXEC(N'CREATE SCHEMA rpt AUTHORIZATION dbo;');
GO

SELECT
    DB_NAME() AS database_name,
    name      AS schema_name
FROM sys.schemas
WHERE name IN (N'gold', N'rpt')
ORDER BY name;
GO
