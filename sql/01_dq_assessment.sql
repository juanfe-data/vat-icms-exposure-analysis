-- ============================================================
-- VAT/ICMS Exposure Analysis of a Brazilian Marketplace
-- DATA QUALITY ASSESSMENT
-- Dataset: olist_ecommerce
-- Description: Formal data quality assessment supporting the
--              VAT/ICMS exposure analysis. Profiling, referential
--              integrity, field-level quality, temporal
--              consistency, and the analysis window decision.
-- ============================================================

-- Dataset profiling: row count vs distinct business key per core table (grain verification)
SELECT
  'orders' AS table_name,
  COUNT(*) AS row_count,
  COUNT(DISTINCT order_id) AS distinct_key_count
FROM `projects-cloude-portfolio.olist_ecommerce.orders`
UNION ALL
SELECT 'order_items', COUNT(*), COUNT(DISTINCT order_id)
FROM `projects-cloude-portfolio.olist_ecommerce.order_items`
UNION ALL
SELECT 'order_payments', COUNT(*), COUNT(DISTINCT order_id)
FROM `projects-cloude-portfolio.olist_ecommerce.order_payments`
UNION ALL
SELECT 'customers', COUNT(*), COUNT(DISTINCT customer_id)
FROM `projects-cloude-portfolio.olist_ecommerce.customers`
UNION ALL
SELECT 'sellers', COUNT(*), COUNT(DISTINCT seller_id)
FROM `projects-cloude-portfolio.olist_ecommerce.sellers`
UNION ALL
SELECT 'products', COUNT(*), COUNT(DISTINCT product_id)
FROM `projects-cloude-portfolio.olist_ecommerce.products`
ORDER BY table_name;

-- Referential integrity matrix: orphan count and value per parent-child relationship

SELECT
  'order_items -> products' AS relationship,
  COUNT(*) AS orphan_rows,
  ROUND(COALESCE(SUM(oi.price + oi.freight_value), 0), 2) AS orphan_value
FROM `projects-cloude-portfolio.olist_ecommerce.order_items` AS oi
LEFT JOIN `projects-cloude-portfolio.olist_ecommerce.products` AS p
  ON oi.product_id = p.product_id
WHERE p.product_id IS NULL
UNION ALL
SELECT
  'order_items -> sellers' AS relationship,
  COUNT(*) AS orphan_rows,
  round(coalesce(sum(oi.price + oi.freight_value), 0), 2) AS orphan_value
FROM `projects-cloude-portfolio.olist_ecommerce.order_items` AS oi
LEFT JOIN `projects-cloude-portfolio.olist_ecommerce.sellers` AS s
  ON oi.seller_id = s.seller_id
WHERE s.seller_id IS NULL
UNION ALL
SELECT
  'order_items -> orders' AS relationship,
  COUNT(*) AS orphan_rows,
  round(coalesce(SUM(oi.price + oi.freight_value), 0), 2) AS orphan_value
FROM `projects-cloude-portfolio.olist_ecommerce.order_items` AS oi
LEFT JOIN `projects-cloude-portfolio.olist_ecommerce.orders` AS o
  ON oi.order_id = o.order_id
WHERE o.order_id IS NULL
UNION ALL
SELECT
  'orders -> customers',
  COUNT(*),
  0
FROM `projects-cloude-portfolio.olist_ecommerce.orders` AS o
LEFT JOIN `projects-cloude-portfolio.olist_ecommerce.customers` AS c
  ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL
UNION ALL
SELECT
  'order_payments -> orders',
  COUNT(*),
  ROUND(COALESCE(SUM(op.payment_value), 0), 2)
FROM `projects-cloude-portfolio.olist_ecommerce.order_payments` AS op
LEFT JOIN `projects-cloude-portfolio.olist_ecommerce.orders` AS o
  ON op.order_id = o.order_id
WHERE o.order_id IS NULL
ORDER BY orphan_rows DESC;

-- Field-level quality report: nulls, zeros, negatives and duplicates on tax-critical fields

WITH
  dup_payments AS (
    SELECT
      op.order_id,
      op.payment_type,
      op.payment_installments,
      op.payment_value,
      COUNT(*) AS cnt
    FROM `projects-cloude-portfolio.olist_ecommerce.order_payments` AS op
    GROUP BY
      op.order_id, op.payment_type, op.payment_installments, op.payment_value
    HAVING COUNT(*) > 1
  )

SELECT
  'Items with NULL product category' AS check_name,
  COUNT(*) AS affected_rows,
  ROUND(SUM(oi.price + oi.freight_value), 2) AS affected_value
FROM `projects-cloude-portfolio.olist_ecommerce.order_items` AS oi
LEFT JOIN `projects-cloude-portfolio.olist_ecommerce.products` AS p
  ON oi.product_id = p.product_id
WHERE p.product_category_name IS NULL

UNION ALL

SELECT
  'Items with zero or negative price',
  COUNT(*),
  ROUND(COALESCE(SUM(oi.price), 0), 2)
FROM `projects-cloude-portfolio.olist_ecommerce.order_items` AS oi
WHERE oi.price <= 0

UNION ALL

SELECT
  'Items with zero freight (informational)',
  COUNT(*),
  0
FROM `projects-cloude-portfolio.olist_ecommerce.order_items` AS oi
WHERE oi.freight_value = 0

UNION ALL

SELECT
  'Payments with zero or negative value',
  COUNT(*),
  ROUND(COALESCE(SUM(op.payment_value), 0), 2)
FROM `projects-cloude-portfolio.olist_ecommerce.order_payments` AS op
WHERE op.payment_value <= 0

UNION ALL

SELECT
  'Duplicate payment rows',
  COALESCE(SUM(dp.cnt - 1), 0),
  ROUND(COALESCE(SUM((dp.cnt - 1) * dp.payment_value), 0), 2)
FROM dup_payments AS dp
ORDER BY affected_value DESC;

-- Timestamp anomaly report: impossible sequences and status/timestamp contradictions
SELECT
    'Delivered before purchase' AS check_name,
    COUNT(*)                    AS affected_orders
FROM `projects-cloude-portfolio.olist_ecommerce.orders` AS o
WHERE o.order_delivered_customer_date < o.order_purchase_timestamp

UNION ALL

SELECT
    'Approved before purchase',
    COUNT(*)
FROM `projects-cloude-portfolio.olist_ecommerce.orders` AS o
WHERE o.order_approved_at < o.order_purchase_timestamp

UNION ALL

SELECT
    'Delivered but delivery timestamp NULL',
    COUNT(*)
FROM `projects-cloude-portfolio.olist_ecommerce.orders` AS o
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NULL;

  -- Monthly volume profile: identifying partial edge months for the analysis window decision
SELECT
    DATE_TRUNC(o.order_purchase_timestamp, MONTH) AS order_month,
    COUNT(DISTINCT o.order_id)                    AS num_orders
FROM `projects-cloude-portfolio.olist_ecommerce.orders` AS o
GROUP BY order_month
ORDER BY order_month;

SELECT COUNT(*) AS total_orders
FROM `projects-cloude-portfolio.olist_ecommerce.orders`;
