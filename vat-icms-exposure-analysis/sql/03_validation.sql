-- Control 1: base reconciliation — view total vs direct raw computation (must be zero)
SELECT
    (SELECT ROUND(SUM(line_value), 2)
     FROM `projects-cloude-portfolio.olist_reporting.v_rated_lines`)      AS base_from_view,
    (SELECT ROUND(SUM(oi.price + oi.freight_value), 2)
     FROM `projects-cloude-portfolio.olist_ecommerce.order_items` AS oi
     JOIN `projects-cloude-portfolio.olist_ecommerce.orders`      AS o
         ON oi.order_id = o.order_id
     WHERE o.order_status IN ('delivered', 'shipped')
       AND o.order_purchase_timestamp >= '2017-01-01'
       AND o.order_purchase_timestamp <  '2018-09-01')                    AS base_from_raw,
    (SELECT ROUND(SUM(line_value), 2)
     FROM `projects-cloude-portfolio.olist_reporting.v_rated_lines`)
    -
    (SELECT ROUND(SUM(oi.price + oi.freight_value), 2)
     FROM `projects-cloude-portfolio.olist_ecommerce.order_items` AS oi
     JOIN `projects-cloude-portfolio.olist_ecommerce.orders`      AS o
         ON oi.order_id = o.order_id
     WHERE o.order_status IN ('delivered', 'shipped')
       AND o.order_purchase_timestamp >= '2017-01-01'
       AND o.order_purchase_timestamp <  '2018-09-01')                    AS difference;


-- Control 2: blended effective rate must sit inside the 12-18 corridor
SELECT
    ROUND(SUM(estimated_vat) / SUM(line_value) * 100, 2) AS effective_rate_pct
FROM `projects-cloude-portfolio.olist_reporting.v_rated_lines`;

-- Control 3: analysis window boundaries as materialized in the fact view
SELECT
    MIN(filing_period) AS first_period,
    MAX(filing_period) AS last_period
FROM `projects-cloude-portfolio.olist_reporting.v_rated_lines`;