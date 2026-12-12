# Project Portfolio Health & Variance (Excel + MySQL + Power BI)

An end-to-end analysis of a project-management dataset: which projects are over budget, where delays are concentrated, whether overspending goes together with delay, and which open tasks are overdue. The same results are built three ways (Excel, SQL, Power BI) and cross-checked.

![Overview page](images/pbi_overview.png)

![Variance and RCA page](images/pbi_variance_rca.png)

> **Note:** The data is a sample dataset that appears to be artificial, not real company data. Treat the findings as a practice case study.

---

## Business problem

The Head of the PMO needs to decide how much budget to allocate, but it's unclear whether overspending, delay, or both is the real problem. This project compares planned budget with actual cost across 1,000 tasks in 30 projects, using completed tasks like for like, and checks whether overspending goes together with delays.

## Questions

1. Which projects are over budget, and by how much?
2. Where are delays concentrated (priority, person), and how many days do tasks slip?
3. Does overspending go together with delay?
4. Which open tasks are past their planned end?

## Dataset

- **Source:** [TrumpExcel sample datasets](https://trumpexcel.com/excel-sample-data/), file `02_Project_Management.xlsx`. The original file is not included as a separate file, but `Project_Mgmt_Analysis.xlsx` and `pm_portfolio.pbix` contain a copy of the data (997 tasks after the exclusion described below). Check the source's terms before reusing it.
- **Size:** 1,000 tasks, 30 projects, 25 people, 11 columns (project, task, assignee, priority, planned start, planned end, actual end, % complete, planned budget, actual cost, status).
- **Status counts:** Completed 462, Delayed 152, Not Started 146, Cancelled 112, In Progress 99, On Hold 29.
- **Currency** is not specified in the data, so no currency symbols are used.

### Data quality decisions

- **3 completed tasks have an actual end date before their planned start date.** The correct values can't be known, so they were excluded (listed in the `Data Notes` sheet of the workbook). This leaves 997 tasks, 459 of them completed. The effect on the results is under 0.6 percentage points.
- **Blank actual end dates** (426) belong only to open tasks (Delayed, Not Started, In Progress, On Hold). All 112 Cancelled tasks do have an actual end date, so Cancelled tasks are excluded from schedule calculations.
- **Why completed tasks only:** comparing planned budget with actual cost across all tasks gives a misleading result (planned 37.2M vs actual 27.0M, about 27.5% under budget), because unfinished, not-started, and cancelled tasks have not spent their full budget yet. Budget and schedule results therefore use completed tasks only.

## KPI definitions

| KPI | Definition |
|---|---|
| Budget variance | Actual cost minus planned budget (completed tasks). Positive means over budget |
| Budget variance % | Total variance divided by total planned budget (calculated on totals, not an average of per-task percentages) |
| Schedule slip (days) | Actual end date minus planned end date. Positive means late |
| Late | Slip greater than 0 days (a task finished 1 day late counts as late) |
| Open task | Status is not Completed and not Cancelled |
| Overdue | Open task whose planned end date is before the as-of date, **2025-04-19** (the latest actual end date in the data). A task due exactly on the as-of date is not overdue |

## Workflow

| Step | Tool | What I did |
|---|---|---|
| 1 | Excel | Cleaned the data in a Table, added helper columns, built PivotTables, KPI summary, and written insights (`Project_Mgmt_Analysis.xlsx`) |
| 2 | MySQL | Built a small database (`setup.sql`) and answered the questions with 10 queries (`pm_queries.sql`) |
| 3 | Validation | Compared Excel and SQL results in the `SQL vs Excel` sheet |
| 4 | Power BI | Loaded `projects`, `people`, and `tasks`, built relationships, wrote 18 DAX measures and 4 calculated columns, and built 2 report pages (`pm_portfolio.pbix`) |

**SQL design:** the raw data was loaded into a text-only staging table (so blank dates survive the import), converted to real data types, and split into `projects` (30 rows), `people` (25 rows), and `tasks` (997 rows), which use IDs instead of names. The queries use `JOIN`, `GROUP BY`, `HAVING`, `CASE`, `DATEDIFF`, NULL handling, and a window function (`RANK()`).

**Power BI model:** a star schema with `projects` and `people` filtering `tasks` (one-to-many, single direction).

---

## Role of each tool

One business problem, seen through three tools, each answering a different question:

- **Excel: what is happening in the portfolio?** The PMO has no clean like-for-like view of budget and schedule performance, because totals mix finished tasks with unfinished, not-started, and cancelled ones. The workbook gives a KPI summary, PivotTables, and written insights (finding, action, caution) for each question.
- **SQL: can these answers be reproduced and trusted?** The numbers should come from documented queries on a database, so they can be re-run when the data changes and confirmed independently of the spreadsheet. `setup.sql` builds the database and `pm_queries.sql` answers the questions, with every result matching Excel.
- **Power BI: how does the PMO head keep watching this?** A one-off analysis goes stale. The dashboard lets the PMO head monitor variance, delay, and overdue work, filter by priority and project, and drill down to the overdue tasks that need action.

---

## Key findings

### 1. Budget (completed tasks)

| | Planned | Actual | Variance |
|---|---|---|---|
| All 459 completed tasks | 16,715,000 | 18,534,500 | **+1,819,500 (+10.9%)** |

- 324 of 459 completed tasks (70.6%) went over budget, and **all 30 projects overspent**, so the overrun is widespread and not limited to a few projects.
- By priority, **Low** overspends most:

| Priority | Completed tasks | Variance | Variance % |
|---|---|---|---|
| Low | 115 | +606,400 | 13.9% |
| Critical | 54 | +263,100 | 11.1% |
| High | 135 | +401,600 | 9.6% |
| Medium | 155 | +548,400 | 9.5% |

- Largest overruns by percentage: Training Platform (19.6%), Product Launch Q2 (18.2%), Office Relocation (17.4%), CRM Migration (16.4%), Inventory System (15.7%). Largest in amount: Analytics Dashboard (+127,200).

### 2. Delays (completed tasks)

- **347 of 459 (75.6%)** finished late, by **11.3 days on average** (median 6).
- Delay is widespread: every priority is late 72% to 80% of the time (Critical 75.9%, High 75.6%, Medium 72.3%, Low 80.0%).
- Among the 21 people with at least 15 completed tasks, the late share runs from 57.1% to 100%. **All 19 of Rachel Thompson's completed tasks were late** (average slip 13.2 days). If lateness were random, there is about a 1 in 5 chance that at least one of the 25 people would be 100% late (about 0.5% for one named person), so this is a lead to check, not a conclusion.

### 3. Does overspending go with delay?

| Budget group | Completed tasks | Late | Late share |
|---|---|---|---|
| Over budget | 324 | 242 | 74.7% |
| Within budget | 135 | 105 | 77.8% |

Over-budget tasks were not more often late than within-budget tasks, so there is **no sign that overspending goes with delay**. More budget alone is unlikely to fix the delays.

### 4. Open tasks past their planned end (as of 2025-04-19)

- **261 of 426 open tasks (61.3%)** are past their planned end: Delayed 152, In Progress 53, On Hold 29, Not Started 27.
- Overdue share by priority: **Critical 72.2% (26 of 36)**, High 67.5% (77 of 114), Medium 62.0% (103 of 166), Low 50.0% (55 of 110). Critical has the fewest overdue tasks but the worst share.
- Overdue tasks average 151 days past their planned end, and 126 of them (48%) are more than 90 days overdue.

## Recommendations

These are hypotheses based on sample data and should be checked before acting on them.

1. **Review how budgets are estimated across the whole portfolio,** since every project overspent. Start with Training Platform, Product Launch Q2, and Office Relocation, and check how Low-priority work is budgeted.
2. **Review how deadlines are set.** Delay is portfolio-wide and unrelated to overspending, so extra budget alone is unlikely to help.
3. **Escalate the 26 overdue Critical tasks first,** then work through the Medium backlog, starting with the oldest tasks.
4. **Start recording reasons for delay.** The data has none, so the causes are unknown.
5. **Talk to Rachel Thompson's team about her task assignments,** before drawing any conclusion about her.

## SQL results

| Task | What it shows | Screenshot |
|---|---|---|
| 1 | Completed-task totals and variance | ![Task 1](images/sql_task1_totals.png) |
| 3 | Budget variance by project | ![Task 3](images/sql_task3_projects.png) |
| 5 | Overspent vs late | ![Task 5](images/sql_task5_overspend_vs_late.png) |
| 7 | Open tasks past planned end, by status | ![Task 7](images/sql_task7_overdue_by_status.png) |
| 10 | Projects ranked by variance % | ![Task 10](images/sql_task10_rank.png) |

## Cross-check: all three tools agree

| Metric | Excel | SQL | Power BI |
|---|---|---|---|
| Completed tasks | 459 | 459 | 459 |
| Budget variance (completed) | 1,819,500 (10.9%) | 1,819,500 (10.9%) | 1.82M (10.9%) |
| Over-budget tasks | 324 | 324 | 324 |
| Late tasks / late share | 347 / 75.6% | 347 / 75.6% | 347 / 75.6% |
| Over budget and late | 242 | 242 | 242 |
| Open tasks past planned end | 261 | 261 | 261 |

## Limitations

- **Sample data (appears artificial):** findings apply to this dataset only. The currency is not specified.
- **No reasons for delay** and no workload data, so causes can't be identified.
- **Small groups:** 6 to 22 completed tasks per project and 11 to 24 per person, so percentages can swing. No statistical tests were run, so small differences should not be treated as meaningful.
- **The as-of date (2025-04-19) is an assumption,** and the overdue counts depend on it.
- **"Late" is a simple rule** (any positive slip counts, even 1 day).
- **Cancelled tasks** carry about 995,700 of actual cost (they are 0% to 30% complete); this is reported but not analysed further.

## How to run it

1. **SQL:** install MySQL 8 and MySQL Workbench. Run `setup.sql` on an empty database, in two parts around the manual import step described in the file (import `tasks_raw.csv`, created from the original Excel file, into `tasks_stage`). Then run `pm_queries.sql`.
2. **Excel:** open `Project_Mgmt_Analysis.xlsx` (sheets: Project Management, Settings, Data Notes, KPI Summary, Insights, SQL vs Excel, and pivot sheets).
3. **Power BI:** open `pm_portfolio.pbix` in Power BI Desktop (Windows). The report contains the imported data.

## Skills used

Excel (Tables, PivotTables, helper columns, KPI summary), MySQL (`JOIN`, `GROUP BY`, `HAVING`, `CASE`, `DATEDIFF`, NULL handling, `RANK()`, data modelling), Power BI (Power Query, relationships, DAX measures and calculated columns, slicers), and result validation across tools.

## Repository structure

```
├── README.md
├── setup.sql
├── pm_queries.sql
├── pm_portfolio.pbix
├── Project_Mgmt_Analysis.xlsx
└── images/
    ├── pbi_overview.png
    ├── pbi_variance_rca.png
    ├── sql_task1_totals.png
    ├── sql_task3_projects.png
    ├── sql_task5_overspend_vs_late.png
    ├── sql_task7_overdue_by_status.png
    └── sql_task10_rank.png
```

## Credits

- **Dataset:** [TrumpExcel sample datasets](https://trumpexcel.com/excel-sample-data/) (`02_Project_Management.xlsx`).

## Author

**Jitendriya Satyadarshi** ([GitHub: JitenSatya](https://github.com/JitenSatya))
