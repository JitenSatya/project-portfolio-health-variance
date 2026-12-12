-- ============================================================
-- pm_queries.sql: Project Portfolio Health & Variance (MySQL, database: pm_portfolio)
-- Rules:
--   * Budget and schedule results use Completed tasks only.
--   * 3 tasks with contradictory dates (actual end before planned start) are excluded in setup.sql.
--   * As-of date for open tasks is 2025-04-19 (latest actual end date in the data).
--   * "Late" means DATEDIFF(actual_end, planned_end) > 0. "Over budget" means actual_cost > planned_budget.
-- ============================================================
USE pm_portfolio;

-- Task 1: total planned, actual, and variance for completed tasks (matches the Excel KPI Summary)
SELECT SUM(planned_budget) AS total_planned,
       SUM(actual_cost)    AS total_actual,
       SUM(actual_cost) - SUM(planned_budget) AS variance,
       ROUND((SUM(actual_cost) - SUM(planned_budget)) / SUM(planned_budget) * 100, 1) AS variance_pct
FROM tasks
WHERE status = 'Completed';
-- Task 2: variance and over-budget share by priority (completed tasks)
SELECT priority, 
COUNT(task_name) as total_tasks, 
SUM(actual_cost) - SUM(planned_budget) AS variance,
       ROUND( (SUM(actual_cost) - SUM(planned_budget)) / SUM(planned_budget) * 100, 1 ) AS variance_pct,
ROUND(AVG(CASE WHEN actual_cost > planned_budget THEN 1 ELSE 0 END )* 100, 1) AS over_budget_pct
FROM tasks
WHERE status = 'Completed'
GROUP BY priority
ORDER BY variance_pct DESC;
-- Task 3: variance by project (completed tasks), largest first
SELECT p.project_id, p.project_name, 
COUNT(t.task_name) as total_tasks,
SUM(t.planned_budget) AS total_planned, 
SUM(t.actual_cost) - SUM(t.planned_budget) AS variance,
       ROUND( (SUM(t.actual_cost) - SUM(t.planned_budget)) / SUM(t.planned_budget) * 100, 1 ) AS variance_pct
FROM tasks t JOIN projects p
on t.project_id = p.project_id
WHERE status = 'Completed'
GROUP BY p.project_id, p.project_name
ORDER BY variance DESC;
-- Task 4: late share and average slip (completed tasks)
SELECT 
COUNT(task_name) AS total_tasks,
SUM(CASE WHEN DATEDIFF(actual_end, planned_end) > 0 THEN 1 ELSE 0 END) AS late_tasks,
ROUND(AVG(CASE WHEN DATEDIFF(actual_end, planned_end) > 0 THEN 1 ELSE 0 END) * 100, 1) AS late_pct,
ROUND(AVG(DATEDIFF(actual_end, planned_end)), 1) AS avg_slip_days
FROM tasks
WHERE status = 'Completed';
-- Task 5: overspend vs late (completed tasks)
SELECT
CASE WHEN actual_cost > planned_budget THEN 'over_budget' ELSE 'within_budget' END  AS budget_group,
SUM(CASE WHEN DATEDIFF(actual_end, planned_end) > 0 THEN 1 ELSE 0 END) AS late_tasks,
SUM(CASE WHEN DATEDIFF(actual_end, planned_end) <= 0 THEN 1 ELSE 0 END) AS ontime_tasks,
ROUND(AVG(CASE WHEN DATEDIFF(actual_end, planned_end) > 0 THEN 1 ELSE 0 END) * 100, 1) AS late_pct,
COUNT(CASE WHEN actual_cost > planned_budget THEN 'over_budget' ELSE 'within_budget' END) AS total
FROM tasks
WHERE status = 'Completed'
GROUP BY budget_group;
-- Task 6: Late share and average slip per person, only people with at least 15 completed tasks, sorted by late share
SELECT p.person_name,
COUNT(t.task_name) AS total_tasks,
ROUND(AVG(CASE WHEN DATEDIFF(t.actual_end, t.planned_end) > 0 THEN 1 ELSE 0 END) * 100, 1) AS late_pct,
ROUND(AVG(DATEDIFF(t.actual_end, t.planned_end)), 1) AS avg_slip_days
FROM tasks t JOIN 
people p ON t.person_id = p.person_id
WHERE status = 'Completed'
GROUP BY p.person_name
HAVING total_taskS >= 15
ORDER BY late_pct DESC;
-- Task 7: Open tasks past their planned end (as of 2025-04-19), by status
SELECT status, COUNT(task_name) AS overdue_tasks
FROM tasks
WHERE status NOT IN ('Completed', 'Cancelled')        
  AND planned_end < '2025-04-19'        
GROUP BY status;
-- Task 8: Overdue rate by priority for open tasks (as of 2025-04-19)
SELECT priority,
       COUNT(task_name) AS open_tasks,
       SUM(CASE WHEN planned_end < '2025-04-19' THEN 1 ELSE 0 END) AS overdue_tasks,
       ROUND(AVG(CASE WHEN planned_end < '2025-04-19' THEN 1 ELSE 0 END) * 100, 1) AS overdue_pct
FROM tasks
WHERE status NOT IN ('Completed', 'Cancelled')
GROUP BY priority;
-- Task 9: Not Started tasks past their planned start and planned end (as of 2025-04-19)
SELECT COUNT(task_name) AS not_started_tasks,
       SUM(CASE WHEN planned_start < '2025-04-19' THEN 1 ELSE 0 END) AS past_planned_start,
       SUM(CASE WHEN planned_end < '2025-04-19' THEN 1 ELSE 0 END) AS past_planned_end
FROM tasks
WHERE status = 'Not Started';
-- Task 10: Rank projects by budget variance % with RANK() (completed tasks)
SELECT p.project_name,
      ROUND( (SUM(t.actual_cost) - SUM(t.planned_budget)) / SUM(t.planned_budget) * 100, 1 ) AS variance_pct,
      RANK() OVER ( ORDER BY (SUM(t.actual_cost) - SUM(t.planned_budget)) / SUM(t.planned_budget) DESC) AS var_pct_rank
FROM tasks t JOIN
projects p ON t.project_id = p.project_id
WHERE status = 'Completed'
GROUP BY p.project_name
ORDER BY var_pct_rank;
