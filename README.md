# 🏥 US Hospital Quality & Readmission Analysis — SQL · Excel · Power BI · Tableau

Analysis of **5,317 US hospitals** and **67,872 readmission / unplanned-visit records (2018–2021)** from **CMS Hospital Compare**, the US government's official hospital quality data. The project answers questions a **hospital network, insurer or health-policy team** would ask: *Where are the best hospitals? Do star ratings reflect real outcomes? Which hospitals need intervention on readmissions?*

**Tools:** MySQL 8 (CTEs, window functions `RANK` / `DENSE_RANK` / `ROW_NUMBER` / `NTILE`, conditional aggregation, `GROUP_CONCAT`) · Excel (Power Query, pivot tables, slicers) · Power BI (DAX, data modelling) · Tableau (calculated fields, parameters)

---

## 🎯 Business problems solved

| # | Question | SQL technique |
|---|---|---|
| 1 | How many hospitals are there by state, type, ownership and emergency coverage? | Grouping, `% of total` window |
| 2 | How are star ratings distributed? | Window percentages |
| 3 | How do hospitals perform vs the national benchmark on mortality, safety and readmission? | Conditional sums, `UNION ALL` |
| 4 | Which readmission measures have the most "worse than national" hospitals? | Conditional aggregation |
| 5 | **Do star ratings reflect actual readmission outcomes?** | Join + conditional averages |
| 6 | **Which states have the highest share of 4–5 star hospitals?** | CTE + `RANK()` |
| 7 | **Which hospitals should go on a readmission watch-list?** | `HAVING` + `GROUP_CONCAT` |
| 8 | Do non-profit, government or for-profit hospitals score better? | `CASE` grouping |
| 9 | What is the best hospital in each state for readmissions? | `ROW_NUMBER() OVER (PARTITION BY state)` |
| 10 | Are hospitals in the worst readmission quartile also rated lower? | `NTILE(4)` |
| 11 | **Composite quality score with national and state rankings** | Multi-step CTE + two `DENSE_RANK()` windows |

---

## 📌 Headline numbers

| Hospitals | Offer emergency services | Rated 4–5 stars | Not rated | Patients tracked for return visits |
|---|---|---|---|---|
| **5,317** | **84%** | **25%** | **42%** | **1.84 million** |

---

## 💡 Key insights

**Star ratings do reflect outcomes**
- **1-star hospitals were 7× more likely than 5-star hospitals to be "worse than national" on hospital-wide readmissions** (19.4% vs 2.8%).
- Hospitals in the **best readmission quartile average 3.62 stars**, falling steadily to **2.81 stars** in the worst quartile.

**Where quality is concentrated**
- **Utah leads** with 83% of rated hospitals at 4–5 stars, followed by Minnesota (72%) and Colorado (69%). **Nevada (8%) and New Mexico (8%) rank last.**
- **Non-profit hospitals average 3.36 stars** vs 2.97 for government and 2.93 for for-profit hospitals, and are nearly twice as likely to be 5-star (16% vs 9–10%).
- Hospital-wide readmission rates are highest in **Massachusetts (15.8%)** and lowest in **Utah (14.3%)**.

**Where to intervene**
- **Readmissions are the weakest quality area:** 8.5% of readmission measures are worse than the national rate, vs 3.2% for mortality and safety.
- **86 hospitals are worse than national on 2+ readmission measures** — a ready-made watch-list. Three (in Florida and New York) are worse on 4 measures.
- **Heart-failure patients have the highest return rate (34.5%)**, vs 27.8% for heart-attack and pneumonia patients.

**Data quality findings**
- **42% of hospitals have no star rating**, and **137 facilities appear in the readmission data but not in the hospital list** — both flagged in the data-quality checks.

---

## ✅ Recommendations

1. **Prioritise the 86 watch-list hospitals** for readmission-reduction programmes, starting with heart-failure discharge follow-up.
2. **Study best-practice states** (Utah, Minnesota, Colorado) and top-ranked hospitals (NYU Langone, Mayo Clinic Rochester) as benchmarks.
3. **Insurers can use the composite score**, not just star ratings, when building preferred-hospital networks — it also covers the 42% of hospitals without a rating.

---

## 📊 Dashboards

The same data was visualised in three BI tools, each with interactive filters for state, city, hospital type and ownership.

### Power BI
![Power BI dashboard](dashboards/powerbi_dashboard.png)

### Tableau
![Tableau dashboard](dashboards/tableau_dashboard.png)

### Excel
![Excel dashboard](dashboards/excel_dashboard.png)

📥 [Excel workbook](excel/Healthcare_Analytics_Dashboard.xlsx) — cleaned data, calendar table, KPI pivot tables and two interactive dashboards (Hospital Star Rating · Unplanned Hospital Visits)
📑 [Project presentation](presentation/Hospital_Data_Analysis_Presentation.pptx) — problem statement, data transformation steps, dashboards and recommendations

---

## 🔍 Sample queries

<details>
<summary><b>Do star ratings reflect readmission outcomes?</b></summary>

```sql
SELECT h.hospital_overall_rating                                  AS star_rating,
       COUNT(*)                                                   AS hospitals,
       ROUND(AVG(u.score), 2)                                     AS avg_readmission_pct,
       ROUND(100 * AVG(u.compared_to_national LIKE 'Worse%'), 1)  AS pct_worse_than_national,
       ROUND(100 * AVG(u.compared_to_national LIKE 'Better%'), 1) AS pct_better_than_national
FROM hospital_general_information h
JOIN unplanned_hospital_visits u
  ON h.facility_id = u.facility_id AND u.measure_id = 'READM_30_HOSP_WIDE'
WHERE h.hospital_overall_rating IS NOT NULL AND u.score IS NOT NULL
GROUP BY h.hospital_overall_rating
ORDER BY star_rating;
```

| star_rating | hospitals | avg_readmission_pct | pct_worse_than_national | pct_better_than_national |
|---|---|---|---|---|
| 1 | 191 | 15.64 | 19.4 | 2.1 |
| 2 | 690 | 15.29 | 11.0 | 2.2 |
| 3 | 886 | 14.98 | 4.9 | 4.4 |
| 4 | 891 | 14.81 | 3.0 | 7.0 |
| 5 | 430 | 14.63 | 2.8 | 10.5 |
</details>

<details>
<summary><b>Composite quality score — national & state ranking</b></summary>

```sql
WITH scores AS (
    SELECT facility_name, state,
           count_of_mort_measures_better + count_of_safety_measures_better
             + count_of_readm_measures_better                       AS better,
           count_of_mort_measures_worse + count_of_safety_measures_worse
             + count_of_readm_measures_worse                        AS worse,
           count_of_facility_mort_measures + count_of_facility_safety_measures
             + count_of_facility_readm_measures                     AS reported
    FROM hospital_general_information
)
SELECT facility_name, state,
       ROUND((better - worse) / reported, 3)                                          AS quality_score,
       DENSE_RANK() OVER (ORDER BY (better - worse) / reported DESC)                  AS national_rank,
       DENSE_RANK() OVER (PARTITION BY state ORDER BY (better - worse) / reported DESC) AS state_rank
FROM scores
WHERE reported >= 20
ORDER BY national_rank
LIMIT 5;
```

Top result: **NYU Langone Hospitals (NY)** — 12 measures better than national, 1 worse, out of 26.
</details>

All queries are in the [`sql/`](sql) folder.

---

## 📁 Project structure

```
├── data/
│   ├── hospital_general_information.csv   # 5,317 hospitals (cleaned)
│   └── unplanned_hospital_visits.csv      # 67,872 measure records (cleaned)
├── dashboards/                           # Power BI, Tableau & Excel screenshots
├── excel/
│   └── Healthcare_Analytics_Dashboard.xlsx
├── presentation/
│   └── Hospital_Data_Analysis_Presentation.pptx
├── sql/
│   ├── 01_schema_and_load.sql      # tables, CSV load, data-quality checks
│   ├── 02_hospital_overview.sql    # KPI 1.1–1.7
│   ├── 03_unplanned_visits.sql     # KPI 2.1–2.3
│   └── 04_advanced_analysis.sql    # 9 advanced business problems
└── README.md
```

**Data cleaning before load:** `-` and `Not Available` converted to NULL · 6-digit CMS facility IDs restored (Excel had dropped leading zeros) · mis-parsed measurement start dates corrected.

## ▶️ How to run

```bash
mysql -u root -p --local-infile=1 < sql/01_schema_and_load.sql
mysql -u root -p < sql/04_advanced_analysis.sql
```

---

👤 **Ameya Vaidya** — Data Analyst · [LinkedIn](https://www.linkedin.com/in/vaidya-ameya) · [GitHub](https://github.com/Ameya-DA17)
