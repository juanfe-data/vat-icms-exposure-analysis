# Data Quality Assessment — Findings & Decisions Log
Project 1 — VAT/ICMS Exposure Analysis | 2025-07


## Summary
The Olist dataset is of high quality for tax analysis: referential integrity is
clean across all five tested relationships, and monetary fields are well-formed.
Six findings were logged, the most material being 1,603 order lines (207,705 BRL)
with no product category, which are carried into the analysis at the standard rate
and disclosed as VAT-at-risk. The main scope decision was to restrict the analysis
window to Jan 2017 - Aug 2018, excluding five partial edge months (349 orders,
0.35% of total) that would otherwise distort monthly trends.

## Findings

| # | Finding | Magnitude | Impact | Decision |
|---|---------|-----------|--------|----------|
| 1 | Grain: payments and items are finer than order level | Payments: 103,886 rows vs 99,440 orders. Items: 112,650 rows vs 98,666 orders | Double-counting risk in joins | Pre-aggregate per order before joining |
| 2 | Referential integrity between tables | 0 orphans across all 5 tested relationships | None if clean | Certify clean |
| 3 | Items with no product category | 1,603 lines / 207,705.09 BRL | Rate cannot be refined | Include at standard rate; disclose as VAT-at-risk |
| 4 | Payments with value zero (vouchers) |  9 payment records at value 0 | Not a defect | Informational only |
| 5 | Delivered orders with no delivery date | 8 orders | Weak tax point evidence | Use purchase date as tax point |
| 6 | Partial months at start and end of dataset | 349 orders outside window (0.35% of total) | Distorts monthly trends | Restrict window to Jan 2017 - Aug 2018 |

## Analysis window decision
Period: 2017-01-01 to 2018-08-31 (20 complete months).
Excluded volume: 349 orders outside window (0.35% of total)

## Reporting layer certification (Phase 3)
Reporting layer certified: base reconciles to raw (difference = 0), 
effective rate 13.81% within the 12-18 corridor, 
window boundaries verified (2017-01 to 2018-08).