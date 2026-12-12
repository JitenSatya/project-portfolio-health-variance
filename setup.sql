-- ============================================================
-- setup.sql: builds the pm_portfolio database (MySQL 8.0)
-- Project Portfolio Health & Variance
-- Source data: TrumpExcel "02_Project_Management.xlsx" (1,000 tasks, not included in this repo)
--
-- HOW TO USE
--   1. Run this file on an EMPTY database. To test it safely, change pm_portfolio to pm_test on the next two lines.
--   2. Step 3 is manual (import wizard); run the file in two parts around it.
--   3. Run the checks in step 7 and compare with the expected results in the comments.
-- ============================================================

-- 1. Database
CREATE DATABASE IF NOT EXISTS pm_portfolio;
USE pm_portfolio;

-- 2a. Staging table: every column is text, so blank dates survive the import
CREATE TABLE tasks_stage (
  project_name   VARCHAR(100),
  task_name      VARCHAR(100),
  assigned_to    VARCHAR(100),
  priority       VARCHAR(20),
  planned_start  VARCHAR(20),
  planned_end    VARCHAR(20),
  actual_end     VARCHAR(20),
  pct_complete   VARCHAR(20),
  planned_budget VARCHAR(20),
  actual_cost    VARCHAR(20),
  status         VARCHAR(20)
);

-- 2b. Raw table with real data types
CREATE TABLE tasks_raw (
  project_name   VARCHAR(100),
  task_name      VARCHAR(100),
  assigned_to    VARCHAR(100),
  priority       VARCHAR(20),
  planned_start  DATE,
  planned_end    DATE,
  actual_end     DATE NULL,
  pct_complete   DECIMAL(5,2),
  planned_budget DECIMAL(12,2),
  actual_cost    DECIMAL(12,2),
  status         VARCHAR(20)
);

-- 3. MANUAL STEP: import tasks_raw.csv into tasks_stage
--    (Workbench: right-click tasks_stage > Table Data Import Wizard > Use existing table)
--    The CSV comes from the original Excel file: dates formatted yyyy-mm-dd, numbers formatted General.
--    Check: SELECT COUNT(*) FROM tasks_stage;   -- 1000

-- 4. Copy staging into raw. NULLIF turns blank dates into NULL; STR_TO_DATE converts text to dates.
INSERT INTO tasks_raw
SELECT project_name, task_name, assigned_to, priority,
       STR_TO_DATE(planned_start, '%Y-%m-%d'),
       STR_TO_DATE(planned_end,   '%Y-%m-%d'),
       STR_TO_DATE(NULLIF(TRIM(actual_end), ''), '%Y-%m-%d'),
       pct_complete, planned_budget, actual_cost, status
FROM tasks_stage;
-- Checks:
--   SELECT COUNT(*) FROM tasks_raw;                 -- 1000
--   SELECT COUNT(planned_start) FROM tasks_raw;     -- 1000
--   SELECT COUNT(actual_end) FROM tasks_raw;        -- 574 (426 open tasks have no actual end date)
--   SELECT status, COUNT(*) FROM tasks_raw GROUP BY status;
--     -- Completed 462, Delayed 152, Not Started 146, Cancelled 112, In Progress 99, On Hold 29

-- 5. Lookup tables: each project and each person is stored once, with an ID
CREATE TABLE projects (
  project_id   INT AUTO_INCREMENT PRIMARY KEY,
  project_name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE people (
  person_id   INT AUTO_INCREMENT PRIMARY KEY,
  person_name VARCHAR(100) NOT NULL UNIQUE
);

INSERT INTO projects (project_name) SELECT DISTINCT project_name FROM tasks_raw;
INSERT INTO people (person_name) SELECT DISTINCT assigned_to FROM tasks_raw;
-- Checks:
--   SELECT COUNT(*) FROM projects;   -- 30
--   SELECT COUNT(*) FROM people;     -- 25

-- 6. Main table, using IDs instead of names
CREATE TABLE tasks (
  task_id        INT AUTO_INCREMENT PRIMARY KEY,
  project_id     INT NOT NULL,
  task_name      VARCHAR(100) NOT NULL,
  person_id      INT NOT NULL,
  priority       VARCHAR(50) NOT NULL,
  planned_start  DATE,
  planned_end    DATE,
  actual_end     DATE NULL,
  pct_complete   DECIMAL(5,2),
  planned_budget DECIMAL(12,2),
  actual_cost    DECIMAL(12,2),
  status         VARCHAR(20)
);

-- Excludes 3 completed tasks whose actual_end is before planned_start
-- (contradictory dates; documented in the Data Notes sheet of the Excel workbook)
INSERT INTO tasks (project_id, task_name, person_id, priority, planned_start,
                   planned_end, actual_end, pct_complete, planned_budget,
                   actual_cost, status)
SELECT p.project_id, r.task_name, pe.person_id, r.priority, r.planned_start,
       r.planned_end, r.actual_end, r.pct_complete, r.planned_budget,
       r.actual_cost, r.status
FROM tasks_raw r
JOIN projects p ON r.project_name = p.project_name
JOIN people pe  ON r.assigned_to  = pe.person_name
WHERE NOT (r.status = 'Completed' AND r.actual_end < r.planned_start);

-- 7. Final checks
SELECT COUNT(*) FROM tasks;                          -- 997
SELECT COUNT(actual_end) FROM tasks;                 -- 571
SELECT status, COUNT(*) FROM tasks GROUP BY status;
--   Completed 459, Delayed 152, Not Started 146, Cancelled 112, In Progress 99, On Hold 29
SELECT COUNT(*) FROM tasks WHERE project_id IS NULL OR person_id IS NULL;   -- 0
