# Zippto Night Owl | Are late-night orders profitable?

[Live dashboard](https://zippto-night-owl-prerit.streamlit.app/) · [CFO memo and report](reports/Zippto_Night_Owl.pdf) · [12 business answers and SQL](reports/business_answer_table.csv)

**Pause expansion and end the blanket free-delivery offer.** Across four cities, 29,343 night orders generated ₹48.71 each before store costs. Allocating ₹70.23 per order for overnight operations turned that into a **₹21.52 loss per order**, or ₹6.32 lakh over eight weeks.

Keep paid night delivery on trial in Bengaluru and Mumbai. Test fewer overnight stores in Gurugram and Hyderabad, which accounted for 83.81% of the night loss. Check which costs can actually be avoided and monitor on-time delivery and refunds before making closures permanent.

## What the experiment showed

The experiment randomly assigned 42,000 customers. The analysis includes customers who placed no orders.

| Night metric | Control | Free delivery | Difference |
|---|---:|---:|---:|
| Orders per assigned user | 0.6501 | 0.7467 | +14.85% |
| Conversion | 21.18% | 21.53% | +0.35 percentage points |
| Contribution per assigned user | −₹5.41 | −₹24.58 | −₹19.17 |

Order frequency rose significantly, but the weekly lift fell from 36.57% in week one to −0.03% in week eight. Conversion and average order value showed no statistically significant change. The contribution difference includes allocated costs, so it cannot directly predict cash savings from ending the offer.

[A/B test results](reports/ab_test_results.csv) · [Weekly lift](reports/weekly_novelty_effect.csv)

## Scope and method

- **Full dataset** — 316,981 delivered orders from 3 August to 22 November 2026 after cleaning and refund reconciliation. See the [quality audit](reports/data_quality_audit.csv).
- **Dashboard and launch analysis** — 173,726 delivered orders from 28 September to 22 November 2026. Night runs from midnight to just before 4 AM IST.
- **Contribution** — 22% of GMV after discounts plus delivery fees, less rider, packaging and allocated overnight store costs. Refunds reduce net GMV and are reported separately.

## Run the dashboard

The dashboard reads the two CSVs in `dashboard/`. From the project root, run these commands in Windows PowerShell with Python 3.11 installed.

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r dashboard/requirements.txt
.\.venv\Scripts\python.exe -m streamlit run dashboard/app.py
```

## Reproduce the analysis

1. Extract the India AI Open Round 2 Data Analyst (Build) **Zippto Night Owl v1.1** files directly into `data/raw/`. Keep the dataset README there. Raw data and the cleaned Parquet file are excluded from Git.
2. From the project root, run `.\.venv\Scripts\python.exe -m pip install -r requirements.txt` in the environment created above.
3. In VS Code, choose the `.venv` kernel and run [01_data_quality.ipynb](notebooks/01_data_quality.ipynb), then [02_business_analysis.ipynb](notebooks/02_business_analysis.ipynb) from top to bottom with `notebooks/` as the working directory.

The analysis notebook creates the DuckDB views used by the exported [business queries](sql/01_business_questions.sql) and [unit economics queries](sql/02_unit_economics.sql).

**Prerit Gupta** · India AI Open · Round 2
