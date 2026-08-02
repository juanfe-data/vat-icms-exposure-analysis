
-- ------------------------------------------------------------
-- BLOCK 1 — LIABILITY BY JURISDICTION (compliance prioritization)
-- What: estimated ICMS liability per destination state, ranked,
--       with each state's share and a Pareto cumulative share.
-- Why: shows where tax exposure concentrates, so compliance
--      effort and state-authority management can be prioritized
--      on the handful of states that drive most of the liability.
-- ------------------------------------------------------------
-- Block 1: estimated ICMS liability by destination state, with Pareto cumulative share
WITH
  by_state AS (
    SELECT
      destination_state,
      COUNT(*) AS num_order_lines,
      SUM(line_value) AS taxable_base,
      SUM(estimated_vat) AS estimated_vat
    FROM `projects-cloude-portfolio.olist_reporting.v_rated_lines`
    GROUP BY destination_state
  )
SELECT
  destination_state,
  num_order_lines,
  ROUND(taxable_base, 2) AS taxable_base,
  ROUND(estimated_vat, 2) AS estimated_vat,
  ROUND(estimated_vat / SUM(estimated_vat) OVER () * 100, 2)
    AS pct_of_total_vat,
  ROUND(
    SUM(estimated_vat)
      OVER (ORDER BY estimated_vat DESC)
      / SUM(estimated_vat) OVER ()
      * 100,
    2) AS cumulative_pct
FROM by_state
ORDER BY estimated_vat DESC;


-- BLOCK 2 — SEASONALITY & MONTHLY LIABILITY (provisioning)
-- What: monthly liability trend with blended effective rate as
--       an embedded control, plus month-over-month growth.
-- Why: feeds treasury provisioning — shows how much liability
--      each filing period carries and exposes seasonal peaks
--      (e.g. Black Friday) that must be provisioned for in advance.
-- ------------------------------------------------------------
-- Block 2: monthly liability trend with effective rate control and month-over-month growth
WITH
  by_month AS (
    SELECT
      filing_period,
      COUNT(DISTINCT order_id) AS num_orders,
      SUM(line_value) AS taxable_base,
      SUM(estimated_vat) AS estimated_vat
    FROM `projects-cloude-portfolio.olist_reporting.v_rated_lines`
    GROUP BY filing_period
  )
SELECT
  filing_period,
  num_orders,
  ROUND(taxable_base, 2) AS taxable_base,
  ROUND(estimated_vat, 2) AS estimated_vat,
  ROUND(estimated_vat / taxable_base * 100, 2) AS effective_rate_pct,
  ROUND(
    (estimated_vat - LAG(estimated_vat) OVER (ORDER BY filing_period))
      / LAG(estimated_vat) OVER (ORDER BY filing_period)
      * 100,
    2) AS mom_growth_pct
FROM by_month
ORDER BY filing_period;


-- ------------------------------------------------------------
-- BLOCK 3 — SELLER RISK CONCENTRATION (seller / DAC7 management)
-- What: top 20 sellers by taxable base, with their inter-state
--       exposure (value and %) and their share of total base.
-- Why: in a marketplace, seller concentration is a risk vector —
--      the largest sellers drive most of the base, carry the most
--      inter-state complexity, and are the priority population for
--      reporting (DAC7) and tax classification review.
-- ------------------------------------------------------------
-- Block 3: top 20 sellers by taxable base, with inter-state exposure and concentration share
SELECT
  seller_id,
  origin_state,
  COUNT(*) AS num_order_lines,
  ROUND(SUM(line_value), 2) AS taxable_base,
  ROUND(
    SUM(CASE WHEN supply_flow = 'Inter-state' THEN line_value ELSE 0 END), 2)
    AS interstate_base,
  ROUND(SUM(estimated_vat), 2) AS estimated_vat,
  ROUND(
    SUM(CASE WHEN supply_flow = 'Inter-state' THEN line_value ELSE 0 END)
      / SUM(line_value)
      * 100,
    2) AS pct_interstate,
  ROUND(SUM(line_value) / SUM(SUM(line_value)) OVER () * 100, 2)
    AS pct_of_total_base
FROM `projects-cloude-portfolio.olist_reporting.v_rated_lines`
GROUP BY seller_id, origin_state
ORDER BY taxable_base DESC
LIMIT 20;


-- ------------------------------------------------------------
-- BLOCK 4 — CREDIT NOTE EXPOSURE (remediation)
-- What: canceled-but-paid orders and the estimated VAT that must
--       be reversed via credit notes, summarized globally and by
--       destination state.
-- Why: quantifies recoverable VAT trapped by a missing credit note
--      process — money the company is entitled not to pay but only
--      recovers if credit notes are issued. Builds the business
--      case for a systematic credit note workflow.
-- ------------------------------------------------------------
-- Block 4a: credit note exposure — global summary

SELECT
    COUNT(*)                              AS num_credit_notes,
    ROUND(SUM(invoiced_value), 2)         AS total_invoiced,
    ROUND(SUM(estimated_vat_to_reverse), 2) AS total_vat_to_reverse
FROM `projects-cloude-portfolio.olist_reporting.v_credit_note_exposure`;

-- Block 4b: credit note exposure by destination state
SELECT
    destination_state,
    COUNT(*)                                AS num_credit_notes,
    ROUND(SUM(estimated_vat_to_reverse), 2) AS total_vat_to_reverse
FROM `projects-cloude-portfolio.olist_reporting.v_credit_note_exposure`
GROUP BY destination_state
ORDER BY total_vat_to_reverse DESC;

-- ------------------------------------------------------------
-- BLOCK 5 — VAT-AT-RISK & DATA QUALITY BUSINESS CASE (budget)
-- What: the populations the estimation cannot reliably classify
--       (uncategorized products, itemless paid orders, grey-zone
--       statuses), valued at the conservative standard rate, and
--       expressed as a % of total estimated liability.
-- Why: the completeness disclosure of the analysis — measures how
--      much liability is uncertain and traces most of it to one
--      data quality gap, building the business case for a product
--      master data-quality project.
-- ------------------------------------------------------------
