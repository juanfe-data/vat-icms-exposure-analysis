# vat-icms-exposure-analysis
Estimated ICMS/VAT exposure analysis of a Brazilian marketplace — SQL (BigQuery) + Power BI

> Simplified tax-engine implementation: place-of-supply classification, rate mapping,
> liability estimation by jurisdiction and period, and quantified tax-risk disclosures.

---

## 📊 Dashboard

![Dashboard](dashboard/dashboard_screenshot.png)

---

## Executive Summary

This analysis estimates the indirect tax (ICMS/VAT) exposure of a Brazilian e-commerce
marketplace across 27 states over a 20-month period (Jan 2017 – Aug 2018), and locates
its main operational tax risks.

**Estimated ICMS liability totals 2.15M BRL** on a taxable base of 15.55M BRL, at a
blended effective rate of 13.8%. The exposure is **highly concentrated**: three states
(SP, RJ, MG) account for 67% of the liability, and 70% of the taxable base flows
**inter-state**, triggering the DIFAL split mechanics that dominate this marketplace's
tax profile.

Three operational risks were quantified: **88.9k BRL of VAT-at-risk** (4.1% of liability)
from data-quality gaps, **14.8k BRL of recoverable VAT** trapped in an absent credit-note
process, and a **November seasonality peak** (+54% month-over-month) that concentrates
liability in the year-end filing cycle.

*Figures are estimates under a simplified 18%/12% rate model; the pipeline architecture,
controls and disclosures follow production tax-engine practice.*

---

## Key Findings & Recommendations

| # | Finding | Figure | Recommendation |
|---|---------|--------|----------------|
| 1 | Liability concentrated in 3 states (SP, RJ, MG) | 67% of liability | Prioritize compliance on top 3–4 states |
| 2 | Predominantly inter-state supply flow | 70% of base | Prioritize DIFAL mechanics in rate model |
| 3 | November (Black Friday) seasonality peak | +54% MoM | Provision for year-end filing cycle |
| 4 | Seller concentration = risk concentration | Top 15 = 21% of base | Priority population for DAC7 reporting |
| 5 | Recoverable VAT in missing credit-note process | 14.8k BRL | Implement systematic credit-note process |
| 6 | VAT-at-risk from data-quality gaps | 88.9k BRL (4.1%) | Fund product-master data-quality fix |

Full detail in [`docs/executive_summary.md`](docs/executive_summary.md).

---

## Methodology

Built on the public **Olist Brazilian E-Commerce dataset** (~100k orders) in BigQuery,
visualized in Power BI.

**Pipeline:**
1. **Data-quality assessment** — referential integrity, field-level checks, temporal
   consistency; established a clean 20-month analysis window.
2. **Certified reporting layer** — SQL views encapsulating the tax logic (scope,
   tax-point, place-of-supply classification, rate mapping), validated with control
   totals reconciling to source (variance = 0).
3. **Analysis layer** — liability aggregated by jurisdiction and filing period.
4. **Executive dashboard** — Power BI, single-page, decision-oriented.

All monetary logic sits in governed views — a single source of truth consumed identically
by SQL analysis and the dashboard, mirroring the architecture of a real tax engine.

---

## Repository Structure
