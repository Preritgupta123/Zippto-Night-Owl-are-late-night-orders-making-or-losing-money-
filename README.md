### Project Progress

- [x] Project and environment setup
- [x] Data loading
- [x] Exploratory data analysis
- [x] Data quality investigation
- [x] City name standardisation
- [x] Timestamp standardisation
- [x] Duplicate removal
- [x] Test transaction removal
- [x] Refund processing
- [x] Feature engineering
- [x] Financial reconciliation
- [x] Automated data validation
- [x] Data quality audit
- [x] Processed dataset export
- [ ] SQL business analysis
- [ ] Unit economics
- [ ] A/B testing
- [ ] Interactive dashboard
- [ ] CFO recommendation memo
- [ ] Final report

### Data Quality Summary

| Metric | Result |
|--------|-------:|
| Raw transaction records | 340,249 |
| Duplicate records removed | 3,702 |
| Test orders removed after deduplication | 900 |
| Cancelled orders excluded | 8,661 |
| Refund transactions consolidated | 10,005 |
| Final delivered orders | 316,981 |
| Data retention rate | 93.16% |
| Final analytical columns | 28 |

### Data Preparation

The data preparation pipeline includes:

- Standardisation of 13 city labels into four cities.
- Conversion of 102,224 UTC timestamps to IST.
- Cross-system duplicate identification and removal.
- Refund reconciliation using a validated LEFT JOIN.
- Creation of nine analytical features.
- Automated data quality and financial integrity checks.

### Reproducing the Analysis

1. Clone the repository.
2. Create and activate a Python virtual environment.
3. Install dependencies using `pip install -r requirements.txt`.
4. Place the original Zippto Night Owl v1.1 dataset files
   inside the data/raw directory.
5. Execute notebooks/01_data_quality.ipynb from top to bottom
   with the notebooks directory as the working directory.

### Generated Outputs

| File | Description |
|------|-------------|
| data/processed/orders_cleaned.parquet | Cleaned analytical dataset generated locally |
| reports/data_quality_audit.csv | Data quality audit report |

### Author

Prerit Gupta