-- =====================================================================
-- Customer RFM Segmentation
-- Author: Sergei Sukiasyan
-- Purpose: Score customers on Recency, Frequency, Monetary dimensions
--          and assign actionable segment labels for marketing/retention
-- Techniques: CTEs, window functions (NTILE), conditional logic
-- =====================================================================

WITH customer_metrics AS (
    -- Step 1: Aggregate raw transactions to one row per customer
    SELECT
        customer_id,
        MAX(invoice_date)::date           AS last_purchase_date,
        COUNT(DISTINCT invoice_no)        AS frequency,
        SUM(quantity * unit_price)        AS monetary_value
    FROM retail.transactions
    WHERE customer_id IS NOT NULL
      AND quantity > 0           -- Exclude returns/cancellations
      AND unit_price > 0
    GROUP BY customer_id
),

rfm_scored AS (
    -- Step 2: Score each customer 1-5 on each dimension using NTILE
    -- Score of 1 = best (most recent / most frequent / highest spend)
    SELECT
        customer_id,
        last_purchase_date,
        frequency,
        monetary_value,
        NTILE(5) OVER (ORDER BY last_purchase_date DESC)   AS r_score,
        NTILE(5) OVER (ORDER BY frequency DESC)            AS f_score,
        NTILE(5) OVER (ORDER BY monetary_value DESC)       AS m_score
    FROM customer_metrics
)

-- Step 3: Apply business logic to assign segment labels
SELECT
    customer_id,
    last_purchase_date,
    frequency,
    monetary_value,
    r_score,
    f_score,
    m_score,
    CASE
        WHEN r_score = 1 AND f_score <= 2 AND m_score <= 2 THEN 'Champions'
        WHEN r_score <= 2 AND f_score <= 3                 THEN 'Loyal Customers'
        WHEN r_score = 3                                    THEN 'Potential Loyalists'
        WHEN r_score >= 4 AND f_score >= 4                 THEN 'At Risk'
        WHEN r_score = 5 AND f_score = 5                   THEN 'Lost'
        ELSE 'Regular'
    END AS segment
FROM rfm_scored
ORDER BY monetary_value DESC;
