# Patient Readmission Risk & Cost Analytics

An end-to-end healthcare analytics project examining 30-day hospital readmission risk in diabetic patients, built on Snowflake, SQL, Snowflake ML, and Power BI.

## Overview

This project analyzes 101,766 hospital encounters from the UCI "Diabetes 130-US Hospitals (1999–2008)" dataset to understand and predict 30-day patient readmission risk. It covers the full analytics pipeline: cloud data ingestion, SQL-based data cleaning, cohort analysis, machine learning classification, and an interactive Power BI dashboard.

**Live outcome:** identified prior inpatient visit count as the strongest readmission predictor (8% → 44% risk across 0–8 prior visits), diagnosed and addressed a class imbalance problem in the ML model (only 11% of patients are true positives), and built a dashboard surfacing these findings for a hospital operations audience.

## Dataset

- **Source:** [UCI Machine Learning Repository — Diabetes 130-US Hospitals for Years 1999–2008](https://archive.ics.uci.edu/dataset/296/diabetes+130-us+hospitals+for+years+1999-2008)
- **Size:** 101,766 encounters, 50 original columns
- **Target variable:** `readmitted` — `NO`, `<30` (readmitted within 30 days), `>30` (readmitted after 30 days)

## Tech Stack

| Layer | Tool |
|---|---|
| Data warehouse | Snowflake |
| Data cleaning / transformation | SQL (Views, CTEs, CASE logic) |
| Machine learning | Snowflake ML Classification (`SNOWFLAKE.ML.CLASSIFICATION`) |
| Dashboard | Power BI (DirectQuery + DAX) |

## Project Structure

```
├── sql/
│   ├── 01_cleaning_view.sql        -- VW_DIABETIC_CLEAN
│   ├── 02_cohort_analysis.sql      -- age, prior visits, length of stay
│   ├── 03_ml_features.sql          -- ML_FEATURES_V2 table
│   ├── 04_pseudo_time_trend.sql    -- ADMISSIONS_BY_PERIOD
├── dashboard/
│   └── readmission_dashboard.pbix
├── screenshots/
│   └── dashboard_overview.png
└── README.md
```

## Data Cleaning

The raw dataset uses `?` as a missing-value marker instead of NULL. Rather than applying one blanket fix, each column was evaluated individually based on **missingness percentage and clinical relevance**:

| Column | Missing % | Decision | Reasoning |
|---|---|---|---|
| `weight` | 97% | **Dropped** | Almost no real data present; imputing would fabricate values for nearly the entire column |
| `medical_specialty` | 49% | **Kept, relabeled `Not Specified`** | Missingness itself may correlate with readmission; too large a share of data to discard |
| `payer_code` | 40% | **Kept, relabeled `Not Specified`** | Same reasoning — proxy for care access, worth testing rather than deleting |
| `race` | 2.2% | **Kept, set to NULL** | Small, unremarkable gap |
| `diag_1/2/3` | <1.5% | **Kept, set to NULL** | Negligible missingness |

This produced `VW_DIABETIC_CLEAN`, the base view used across all downstream analysis.

## Cohort Analysis

Three cohort dimensions were analyzed against the 30-day readmission rate:

- **Age band** — relatively flat (~10–12%) across most adult groups, with a notable spike in the 20–30 age band (14.2%, n=1,657) that warrants further investigation given the smaller sample size.
- **Prior inpatient visits** — the strongest signal found: readmission risk climbs from **8.4% (0 prior visits)** to **44.4% (8 prior visits)**, a >5x increase. Values above ~10 prior visits were excluded from conclusions due to small sample sizes (n<100).
- **Length of stay** — a steady climb from 8.2% (1 day) to ~14% (8–10 days), then plateaus.

## Machine Learning: Readmission Prediction

A binary classification model (`readmitted = <30` vs. all else) was built using Snowflake ML Classification.

**Key finding — class imbalance:** with only ~11% of patients being true positives, the default model achieved 88.8% overall accuracy while catching just 1 of 502 true readmission cases in the test set — a textbook case of a model exploiting class imbalance rather than learning a real pattern.

**Diagnosis process:**
1. Confirmed the issue via confusion matrix (501 of 502 true readmissions missed)
2. Tested whether richer features (age, insulin changes, medication changes) would resolve it — they did not (2 of 502 caught), confirming the issue was the imbalance itself, not lack of signal
3. Adjusted the classification threshold from the default (~0.5) down to 0.1, improving recall to **66% (333/502)** at the cost of a higher false-positive rate — a deliberate trade-off, since missing an at-risk patient is more costly in a clinical setting than an unnecessary follow-up.

## Time-Based Analysis: A Note on Data Limitations

This dataset contains **no calendar date or timestamp field**. Rather than fabricate dates, admission volume was analyzed using `encounter_id` order as a pseudo-time sequence (`WIDTH_BUCKET` across 20 equal ranges). This is explicitly **not** a real time-series and is labeled as such throughout the dashboard. The resulting volume pattern (rising, peaking, then tapering across the ID range) reflects dataset composition, not confirmed calendar trends.

## Dashboard

Built in Power BI using a live DirectQuery connection to Snowflake. Includes:
- Headline KPI cards (readmit rate, total patients)
- Readmission rate by age group and by prior inpatient visits (filtered to reliable sample sizes)
- Pseudo-time admission volume trend, with an explicit data-limitation note
- Gender slicer for interactive filtering

![Dashboard Overview](screenshots/dashboard_overview.png)

## Key Takeaways

- Prior hospitalization history is a substantially stronger readmission predictor than age or length of stay.
- High-missingness categorical columns are not automatically candidates for deletion — labeling missingness as its own category can preserve analytical value.
- A model's accuracy score can be misleading under class imbalance; recall and confusion matrices are necessary to evaluate real-world usefulness.
- Being transparent about data limitations (e.g., no true date field) is preferable to fabricating structure that isn't supported by the data.

## Author

Dilip — [github.com/Dilip111004](https://github.com/Dilip111004)
