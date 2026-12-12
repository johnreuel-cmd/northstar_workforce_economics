# Data flow

How data moves through the Northstar workforce economics project, from generation to dashboard.

Diagram: [`architecture_overview.png`](architecture_overview.png)

## 1. Pipeline at a glance

```
Python scripts            scripts/python/       generate and validate
      |
      v
Gold CSVs                 data/gold/            16 tables
      |
      v
SQL Server: gold          sql/02, sql/03        create tables, bulk load
      |
      v
SQL Server: rpt           sql/04                9 tables
      |
      +--------> RPT extracts (optional)        data/rpt/
      |
      v
Power BI semantic model and report              powerbi/
```

There is no separate source or staging schema. The CSV files written by the Python generator are the gold layer, and SQL Server loads them as they are.

## 2. Layers

| Layer | Location | Tables | Purpose |
|---|---|---|---|
| Gold CSVs | `data/gold/` | 16 CSV files | Synthetic data written by the Python generator: 5 facts, 10 dimensions, 1 assumptions table |
| `gold` | SQL Server, `sql/02` and `sql/03` | 16 tables | The same tables, bulk-loaded into the database |
| `rpt` | SQL Server, `sql/04` | 9 tables | Reporting model: 4 facts, 4 dimensions, 1 configuration table |
| RPT extracts | `data/rpt/` | CSV files | Optional extracts of the rpt layer |
| Semantic model | `powerbi/hiring_and_retention_triage.SemanticModel/` | Reads rpt | Relationships and measures |
| Report | `powerbi/hiring_and_retention_triage.Report/` | Reads the semantic model | Summary, Hiring, Retention, Definitions pages |

Table lists and relationships: [`gold_erd.jpeg`](gold_erd.jpeg) and [`rpt_erd.jpeg`](rpt_erd.jpeg). Column-level rules: [`gold_to_rpt_mapping.md`](gold_to_rpt_mapping.md).

## 3. Run order

| Step | Action | File |
|---|---|---|
| 1 | Generate the Gold CSVs (optional, pre-generated files are in `data/gold/`) | `scripts/python/` |
| 2 | Validate the generated CSVs: key integrity and ledger totals | `scripts/python/` |
| 3 | Create the database | `sql/01_create_database.sql` |
| 4 | Create the gold tables | `sql/02_create_gold_tables.sql` |
| 5 | Bulk load the Gold CSVs into the gold tables (set the local CSV path first) | `sql/03_bulk_load_gold.sql` |
| 6 | Load the rpt layer from gold | `sql/04_load_gold_to_rpt.sql` |
| 7 | Open the Power BI project, point the SQL Server connection to your instance and refresh | `powerbi/hiring_and_retention_triage.pbip` |

Run the SQL files in numbered order. If the generator is rerun, repeat steps 5 and 6 so the gold and rpt layers match the new files.

## 4. What changes between layers

| From | To | What happens |
|---|---|---|
| Python | Gold CSVs | Synthetic employee, role, requisition, hiring, separation and vacancy data is written as 16 CSV files and checked by the validation scripts. |
| Gold CSVs | `gold` | Files are bulk-loaded into the gold tables. |
| `gold` | `rpt` | 16 tables become 9: dimensions are flattened, personal and money columns removed, vacancy and exit fields recomputed. See [`gold_to_rpt_mapping.md`](gold_to_rpt_mapping.md). |
| `rpt` | Power BI | Four facts, four dimensions and one configuration table are loaded as a star schema. |
| `rpt` | RPT extracts | Optional copy of the rpt layer as CSV files. |

## 5. Validation gates

The rpt layer is checked by ten data-quality gates and eight cross-page tie tests.

| Gate | What it checks |
|---|---|
| G1 Keys | All 14 relationships resolve with no orphans and no NULL cells |
| G2 Headcount identity | Headcount(t) = Headcount(t-1) + joiners - exits for all 56 month transitions |
| G3 Exit linkage | Exits end a snapshot run (955 exits; 24 people hired and left within a month) |
| G4 Cost integrity | On-hold requisitions cost 0, weekly days are at most 5, costs are not negative |
| G5 Cost reconciliation | Role costs match staging hiring actuals within 0.934 to 1.056 |
| G6 Flag integrity | Regrettable means voluntary exit and rating 1; addressable follows the reason mapping |
| G7 Calendar integrity | Fridays are flagged, working days are Monday to Friday |
| G8 Plan and targets | 60 month-ends x 32 roles x 4 sites |
| G9 Status coherence | One row per requisition per week |
| G10 Privacy | No personal-data columns in rpt |

Results and the corrections applied are recorded in `validation_report.md` for the rpt CSV files.

## 6. Privacy

The rpt layer carries no personal data (gate G10). `employee_key` and `requisition_code` are identifiers only, with no dimension table behind them. The only name-like columns are organisational: `department_name`, `site_name` and `parameter_name`. `cfg_threshold` sets the minimum average headcount (5) and minimum exit count (3) below which report figures are suppressed.

## 7. Where outputs land

| Output | Location |
|---|---|
| Power BI project | `powerbi/` |
| Architecture diagrams and mapping | `documentation/architecture/` |
| Requirements, scope and KPI definitions | `documentation/requirements/` |
| Chart images and ERDs | `documentation/images/` |
| Static report previews (PNG and PDF) | `documentation/dashboard_preview/` |
