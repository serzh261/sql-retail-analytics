-- =====================================================================
-- Month-Over-Month Revenue Analysis
-- Author: Sergei Sukiasyan
-- Purpose: Track revenue trends, growth rates, and rolling averages
-- Techniques: Window functions (LAG, AVG OVER), date arithmetic
-- =====================================================================

WITH monthly_revenue AS (
    SELECT
        DATE_TRUNC('month', invoice_date)::date AS month,
        SUM(quantity * unit_price) AS revenue,
        COUNT(DISTINCT invoice_no) AS orders,
        COUNT(DISTINCT customer_id) AS active_customers
    FROM retail.transactions
    WHERE quantity > 0
      AND unit_price > 0
    GROUP BY DATE_TRUNC('month', invoice_date)
)

SELECT
    month,
    revenue,
    orders,
    active_customers,

    -- Prior-period comparison
    LAG(revenue, 1) OVER (ORDER BY month)  AS prior_month_revenue,
    LAG(revenue, 12) OVER (ORDER BY month) AS prior_year_revenue,

    -- Growth rates
    ROUND(100.0 * (revenue - LAG(revenue, 1) OVER (ORDER BY month))
        / NULLIF(LAG(revenue, 1) OVER (ORDER BY month), 0), 1) AS mom_growth_pct,

    ROUND(100.0 * (revenue - LAG(revenue, 12) OVER (ORDER BY month))
        / NULLIF(LAG(revenue, 12) OVER (ORDER BY month), 0), 1) AS yoy_growth_pct,

    -- 3-month rolling average to smooth out seasonality
    ROUND(AVG(revenue) OVER (ORDER BY month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2)
        AS revenue_3mo_rolling_avg,

    -- Average order value
    ROUND(revenue / NULLIF(orders, 0), 2) AS avg_order_value
FROM monthly_revenue
ORDER BY month;
