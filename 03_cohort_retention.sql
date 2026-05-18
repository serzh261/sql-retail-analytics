-- =====================================================================
-- Monthly Cohort Retention Analysis
-- Author: Sergei Sukiasyan
-- Purpose: Track customer retention by acquisition cohort over time.
--          Shows what % of each monthly cohort comes back in months 1-12.
-- Techniques: Self-joins via CTEs, DATE_TRUNC, conditional aggregation,
--             PIVOT-style results without crosstab function
-- =====================================================================

WITH first_purchase AS (
    -- Each customer's acquisition month (their cohort)
    SELECT
        customer_id,
        DATE_TRUNC('month', MIN(invoice_date))::date AS cohort_month
    FROM retail.transactions
    WHERE customer_id IS NOT NULL
    GROUP BY customer_id
),

activity AS (
    -- Every (customer, active-month) pair
    SELECT DISTINCT
        t.customer_id,
        DATE_TRUNC('month', t.invoice_date)::date AS activity_month
    FROM retail.transactions t
    WHERE t.customer_id IS NOT NULL
),

cohort_activity AS (
    -- Months since acquisition for each activity event
    SELECT
        fp.cohort_month,
        a.customer_id,
        EXTRACT(YEAR  FROM AGE(a.activity_month, fp.cohort_month)) * 12
        + EXTRACT(MONTH FROM AGE(a.activity_month, fp.cohort_month)) AS months_since_acquisition
    FROM first_purchase fp
    JOIN activity a USING (customer_id)
),

cohort_sizes AS (
    SELECT cohort_month, COUNT(DISTINCT customer_id) AS cohort_size
    FROM first_purchase
    GROUP BY cohort_month
)

SELECT
    ca.cohort_month,
    cs.cohort_size,
    COUNT(DISTINCT CASE WHEN months_since_acquisition = 0  THEN customer_id END) AS month_00,
    COUNT(DISTINCT CASE WHEN months_since_acquisition = 1  THEN customer_id END) AS month_01,
    COUNT(DISTINCT CASE WHEN months_since_acquisition = 2  THEN customer_id END) AS month_02,
    COUNT(DISTINCT CASE WHEN months_since_acquisition = 3  THEN customer_id END) AS month_03,
    COUNT(DISTINCT CASE WHEN months_since_acquisition = 6  THEN customer_id END) AS month_06,
    COUNT(DISTINCT CASE WHEN months_since_acquisition = 12 THEN customer_id END) AS month_12,

    -- Retention rates as percentages
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN months_since_acquisition = 1  THEN customer_id END) / cs.cohort_size, 1) AS retention_m1_pct,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN months_since_acquisition = 3  THEN customer_id END) / cs.cohort_size, 1) AS retention_m3_pct,
    ROUND(100.0 * COUNT(DISTINCT CASE WHEN months_since_acquisition = 12 THEN customer_id END) / cs.cohort_size, 1) AS retention_m12_pct
FROM cohort_activity ca
JOIN cohort_sizes cs USING (cohort_month)
GROUP BY ca.cohort_month, cs.cohort_size
ORDER BY ca.cohort_month;
