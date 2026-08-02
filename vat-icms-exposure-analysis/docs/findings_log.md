# Core Analysis — Findings Log
Project 1 — VAT/ICMS Exposure Analysis | 2025-07
(All figures are estimates under the simplified 18%/12% ICMS model)

## Headline
Estimated total ICMS liability over the analysis window (Jan 2017 - Aug 2018):
**2,147,476 BRL** on a taxable base of 15,548,777.64 BRL.
Blended effective rate: 13.81%, sitting close to the 12% inter-state rate.

## Findings

### F1 — Liability is geographically concentrated (-> compliance prioritization)
The top 3 states (SP, RJ, MG) account for 66.6% of estimated liability;
the top 4 (adding RS) reach 71.7%. SP alone represents 43.6% (937,124 BRL).
The bottom 15 states together account for under 10%.
-> Decision enabled: concentrate ICMS compliance and state-authority management
   on 3-4 states covering roughly two thirds of total exposure.

### F2 — Strong seasonality peaks in November (-> provisioning)
November 2017 liability jumped +53.7% month-over-month to 158,980 BRL (Black Friday).
A similar year-end surge repeats into 2018. Monthly liability roughly doubled
across the window (17,704 BRL in Jan-2017 to a 140k-160k BRL steady state in 2018).
-> Decision enabled: treasury should provision an uplift for the November filing
   cycle and account for sustained growth in the monthly run-rate.

### F3 — Liability is predominantly inter-state (-> DIFAL / rate model)
The blended effective rate holds at 13.5-14.2% every month, close to the 12%
inter-state rate, confirming that most supplies cross a state line (sellers
concentrated in SP shipping nationwide).
-> Decision enabled: prioritize DIFAL (origin/destination split) mechanics when
   refining the rate model with advisors, as it materially affects most transactions.

### F4 — Seller concentration mirrors risk concentration (-> DAC7 / seller management)
The top 20 sellers generate ~21% of total taxable base, predominantly inter-state
(most between 55% and 90% inter-state exposure).
-> Decision enabled: these sellers are the priority population for platform
   reporting (DAC7-style) and tax classification review.

### F5 — Recoverable VAT trapped in missing credit note process (-> remediation)
448 canceled-but-paid orders carry 14,811 BRL of estimated recoverable VAT,
concentrated in SP (7,075 BRL across 243 orders).
-> Decision enabled: business case for a systematic credit note process to recover
   VAT that is currently left declared and unclaimed.

### F6 — VAT-at-risk from data quality and unresolved statuses (-> data quality budget)
Total VAT-at-risk: 88,914 BRL = 4.14% of estimated liability, split across three
populations: uncategorized products (36,640 BRL), paid orders with no line items
(27,987 BRL), and grey-zone order statuses (24,287 BRL).
-> Decision enabled: business case for a product master data-quality project and a
   clean-up of unresolved order statuses, jointly de-risking ~4% of the liability.

## Dashboard implications
Visuals required:
- KPI cards: total estimated VAT, taxable base, effective rate, VAT-at-risk %
- State liability map / bar with Pareto cumulative (F1)
- Monthly trend line with November peaks (F2)
- Intra vs inter-state flow mix (F3)
- Top-seller bar with inter-state share (F4)
- Credit note exposure by state (F5)
- VAT-at-risk breakdown by population (F6)