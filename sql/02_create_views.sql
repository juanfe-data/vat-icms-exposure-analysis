-- View 1: order-grain financial master — one row per order, amounts pre-aggregated (grain fix)

CREATE OR REPLACE VIEW `projects-cloude-portfolio.olist_reporting.v_order_financials` AS
WITH order_values AS (
    SELECT
        oi.order_id,
        SUM(oi.price)         AS goods_value,
        SUM(oi.freight_value) AS freight_value,
        COUNT(*)              AS num_lines
    FROM `projects-cloude-portfolio.olist_ecommerce.order_items` AS oi
    GROUP BY oi.order_id
),
paid AS (
    SELECT
        op.order_id,
        SUM(op.payment_value) AS paid_value,
        COUNT(*)              AS num_payment_records
    FROM `projects-cloude-portfolio.olist_ecommerce.order_payments` AS op
    GROUP BY op.order_id
)
SELECT
    o.order_id,
    o.order_status,
    o.order_purchase_timestamp,
    DATE_TRUNC(o.order_purchase_timestamp, MONTH)                        AS filing_period,
    COALESCE(ov.goods_value, 0)                                          AS goods_value,
    COALESCE(ov.freight_value, 0)                                        AS freight_value,
    COALESCE(ov.goods_value, 0) + COALESCE(ov.freight_value, 0)          AS invoiced_value,
    COALESCE(p.paid_value, 0)                                            AS paid_value,
    COALESCE(ov.num_lines, 0)                                            AS num_lines,
    COALESCE(p.num_payment_records, 0)                                   AS num_payment_records
FROM `projects-cloude-portfolio.olist_ecommerce.orders` AS o
LEFT JOIN order_values AS ov
    ON o.order_id = ov.order_id
LEFT JOIN paid AS p
    ON o.order_id = p.order_id;

-- View 2: core fact — in-scope order lines classified, rated and valued, analysis window applied
CREATE OR REPLACE VIEW `projects-cloude-portfolio.olist_reporting.v_rated_lines` AS
WITH classified AS (
    SELECT
        oi.order_id,
        oi.product_id,
        oi.seller_id,
        o.order_status,
        o.order_purchase_timestamp,
        DATE_TRUNC(o.order_purchase_timestamp, MONTH)  AS filing_period,
        p.product_category_name                        AS product_category,
        t.string_field_1                AS product_category_english,
        s.seller_state                                 AS origin_state,
        c.customer_state                               AS destination_state,
        oi.price,
        oi.freight_value,
        oi.price + oi.freight_value                    AS line_value,
        CASE
            WHEN s.seller_state = c.customer_state THEN 'Intra-state'
            ELSE 'Inter-state'
        END                                            AS supply_flow
    FROM `projects-cloude-portfolio.olist_ecommerce.order_items` AS oi
    JOIN `projects-cloude-portfolio.olist_ecommerce.orders`      AS o
        ON oi.order_id = o.order_id
    JOIN `projects-cloude-portfolio.olist_ecommerce.customers`   AS c
        ON o.customer_id = c.customer_id
    JOIN `projects-cloude-portfolio.olist_ecommerce.sellers`     AS s
        ON oi.seller_id = s.seller_id
    LEFT JOIN `projects-cloude-portfolio.olist_ecommerce.products` AS p
        ON oi.product_id = p.product_id
    LEFT JOIN `projects-cloude-portfolio.olist_ecommerce.product_category_translation` AS t
        ON p.product_category_name = t.string_field_0
    WHERE o.order_status IN ('delivered', 'shipped')
      AND o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp <  '2018-09-01'
)
SELECT
    cl.*,
    CASE WHEN cl.supply_flow = 'Intra-state' THEN 0.18 ELSE 0.12 END               AS vat_rate,
    cl.line_value * CASE WHEN cl.supply_flow = 'Intra-state' THEN 0.18 ELSE 0.12 END AS estimated_vat
FROM classified AS cl;

-- View 3: credit note exposure — canceled orders with collected payments and VAT to reverse
CREATE OR REPLACE VIEW `projects-cloude-portfolio.olist_reporting.v_credit_note_exposure` AS
WITH canceled_rated AS (
    SELECT
        oi.order_id,
        c.customer_state AS destination_state,
        SUM(
            (oi.price + oi.freight_value)
            * CASE WHEN s.seller_state = c.customer_state THEN 0.18 ELSE 0.12 END
        )                AS estimated_vat_to_reverse
    FROM `projects-cloude-portfolio.olist_ecommerce.order_items` AS oi
    JOIN `projects-cloude-portfolio.olist_ecommerce.orders`      AS o
        ON oi.order_id = o.order_id
    JOIN `projects-cloude-portfolio.olist_ecommerce.customers`   AS c
        ON o.customer_id = c.customer_id
    JOIN `projects-cloude-portfolio.olist_ecommerce.sellers`     AS s
        ON oi.seller_id = s.seller_id
    WHERE o.order_status = 'canceled'
      AND o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp <  '2018-09-01'
    GROUP BY oi.order_id, c.customer_state
)
SELECT
    cr.order_id,
    ofin.order_purchase_timestamp,
    ofin.filing_period,
    cr.destination_state,
    ofin.invoiced_value,
    ofin.paid_value,
    ROUND(cr.estimated_vat_to_reverse, 2) AS estimated_vat_to_reverse
FROM canceled_rated AS cr
JOIN `projects-cloude-portfolio.olist_reporting.v_order_financials` AS ofin
    ON cr.order_id = ofin.order_id
WHERE ofin.paid_value > 0;

-- View 4: VAT-at-risk disclosure — populations the estimation cannot reliably classify

CREATE OR REPLACE VIEW `projects-cloude-portfolio.olist_reporting.v_vat_at_risk` AS
SELECT
    'Uncategorized products - rate unmappable'             AS risk_population,
    COUNT(DISTINCT oi.order_id)                            AS num_orders,
    ROUND(SUM(oi.price + oi.freight_value), 2)             AS base_at_risk,
    ROUND(SUM(oi.price + oi.freight_value) * 0.18, 2)      AS vat_at_risk_18pct
FROM `projects-cloude-portfolio.olist_ecommerce.order_items` AS oi
JOIN `projects-cloude-portfolio.olist_ecommerce.orders`      AS o
    ON oi.order_id = o.order_id
LEFT JOIN `projects-cloude-portfolio.olist_ecommerce.products` AS p
    ON oi.product_id = p.product_id
WHERE o.order_status IN ('delivered', 'shipped')
  AND o.order_purchase_timestamp >= '2017-01-01'
  AND o.order_purchase_timestamp <  '2018-09-01'
  AND p.product_category_name IS NULL

UNION ALL

SELECT
    'Paid orders without line items - base indeterminable' AS risk_population,
    COUNT(*)                                               AS num_orders,
    ROUND(SUM(ofin.paid_value), 2)                         AS base_at_risk,
    ROUND(SUM(ofin.paid_value) * 0.18, 2)                  AS vat_at_risk_18pct
FROM `projects-cloude-portfolio.olist_reporting.v_order_financials` AS ofin
WHERE ofin.num_lines = 0
  AND ofin.paid_value > 0
  AND ofin.order_purchase_timestamp >= '2017-01-01'
  AND ofin.order_purchase_timestamp <  '2018-09-01'

UNION ALL

SELECT
    'Grey-zone status - tax point unresolved'              AS risk_population,
    COUNT(*)                                               AS num_orders,
    ROUND(SUM(ofin.invoiced_value), 2)                     AS base_at_risk,
    ROUND(SUM(ofin.invoiced_value) * 0.18, 2)              AS vat_at_risk_18pct
FROM `projects-cloude-portfolio.olist_reporting.v_order_financials` AS ofin
WHERE ofin.order_status NOT IN ('delivered', 'shipped', 'canceled', 'unavailable')
  AND ofin.order_purchase_timestamp >= '2017-01-01'
  AND ofin.order_purchase_timestamp <  '2018-09-01';



-- BI aggregate: liability by destination state (feeds the map and state visuals)
CREATE OR REPLACE VIEW `projects-cloude-portfolio.olist_reporting.v_bi_liability_by_state` AS
SELECT
    destination_state,
    COUNT(*)                   AS num_order_lines,
    COUNT(DISTINCT order_id)   AS num_orders,
    ROUND(SUM(line_value), 2)  AS taxable_base,
    ROUND(SUM(estimated_vat), 2) AS estimated_vat,
    ROUND(SUM(CASE WHEN supply_flow = 'Inter-state' THEN line_value ELSE 0 END), 2) AS interstate_base,
    ROUND(SUM(CASE WHEN supply_flow = 'Intra-state' THEN line_value ELSE 0 END), 2) AS intrastate_base
FROM `projects-cloude-portfolio.olist_reporting.v_rated_lines`
GROUP BY destination_state;

-- BI aggregate: liability by filing period (feeds the monthly trend visuals)
CREATE OR REPLACE VIEW `projects-cloude-portfolio.olist_reporting.v_bi_liability_by_month` AS
SELECT
    filing_period,
    COUNT(DISTINCT order_id)     AS num_orders,
    ROUND(SUM(line_value), 2)    AS taxable_base,
    ROUND(SUM(estimated_vat), 2) AS estimated_vat,
    ROUND(SUM(CASE WHEN supply_flow = 'Inter-state' THEN estimated_vat ELSE 0 END), 2) AS interstate_vat,
    ROUND(SUM(CASE WHEN supply_flow = 'Intra-state' THEN estimated_vat ELSE 0 END), 2) AS intrastate_vat
FROM `projects-cloude-portfolio.olist_reporting.v_rated_lines`
GROUP BY filing_period;


-- BI aggregate: top sellers by taxable base with inter-state exposure (feeds the seller visual)
CREATE OR REPLACE VIEW `projects-cloude-portfolio.olist_reporting.v_bi_top_sellers` AS
SELECT
    seller_id,
    origin_state,
    COUNT(*)                                                                        AS num_order_lines,
    ROUND(SUM(line_value), 2)                                                       AS taxable_base,
    ROUND(SUM(CASE WHEN supply_flow = 'Inter-state' THEN line_value ELSE 0 END), 2) AS interstate_base,
    ROUND(SUM(estimated_vat), 2)                                                    AS estimated_vat,
    ROUND(SUM(CASE WHEN supply_flow = 'Inter-state' THEN line_value ELSE 0 END)
          / SUM(line_value) * 100, 2)                                              AS pct_interstate
FROM `projects-cloude-portfolio.olist_reporting.v_rated_lines`
GROUP BY seller_id, origin_state;
