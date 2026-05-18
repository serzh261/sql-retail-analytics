# Retail Sales SQL Analytics

SQL analysis of a public UK online retail dataset. The goal here was to practice the SQL patterns I use at work (CTEs, window functions, cohort logic) on a dataset I can actually share publicly.

## The Data

I'm using the [Online Retail II dataset](https://archive.ics.uci.edu/dataset/502/online+retail+ii) from UCI. It has about a million transactions from a UK online retailer from 2009 to 2011. Fields are pretty standard: invoice number, stock code, description, quantity, date, unit price, customer ID, and country.

It's a small enough dataset that you can run it on a laptop, big enough that bad SQL will actually feel slow.

## What I'm Trying to Answer

A few questions that come up in any retail or sales analytics conversation:

1. Who are the highest-value customers, and how are they different from everyone else?
2. How do customers acquired in a given month retain over the following year?
3. How is revenue trending month over month, and how much of that is just seasonality?

## Tools

- PostgreSQL 14 (the queries should work in most other databases with minor tweaks)
- DBeaver for development
- A laptop and some coffee

## Files in This Repo

| File | What it does |
|------|--------------|
| `01_schema.sql` | Creates the table the CSV gets loaded into |
| `02_customer_rfm_segmentation.sql` | RFM segmentation (Recency, Frequency, Monetary) |
| `03_cohort_retention.sql` | Monthly cohort retention analysis |
| `04_month_over_month.sql` | Revenue trends with rolling averages |

## A Look at the RFM Query

RFM is one of the more useful customer segmentation techniques. You rank customers on three things: how recently they bought (Recency), how often they buy (Frequency), and how much they spend (Monetary). Then you combine the scores into segments like "Champions" or "At Risk."

The query uses two CTEs. The first aggregates transactions into one row per customer. The second uses `NTILE(5)` to put each customer into a 1-to-5 bucket on each dimension. A `CASE` statement then turns the scores into labels you can actually use:

```sql
WITH customer_metrics AS (
    SELECT
        customer_id,
        MAX(invoice_date)::date    AS last_purchase_date,
        COUNT(DISTINCT invoice_no) AS frequency,
        SUM(quantity * unit_price) AS monetary_value
    FROM retail.transactions
    WHERE customer_id IS NOT NULL
      AND quantity > 0
    GROUP BY customer_id
),
rfm_scored AS (
    SELECT
        customer_id,
        last_purchase_date,
        frequency,
        monetary_value,
        NTILE(5) OVER (ORDER BY last_purchase_date DESC) AS r_score,
        NTILE(5) OVER (ORDER BY frequency DESC)          AS f_score,
        NTILE(5) OVER (ORDER BY monetary_value DESC)     AS m_score
    FROM customer_metrics
)
SELECT
    customer_id,
    r_score, f_score, m_score,
    CASE
        WHEN r_score = 1 AND f_score <= 2 AND m_score <= 2 THEN 'Champions'
        WHEN r_score <= 2 AND f_score <= 3                 THEN 'Loyal'
        WHEN r_score >= 4 AND f_score >= 4                 THEN 'At Risk'
        WHEN r_score = 5 AND f_score = 5                   THEN 'Lost'
        ELSE 'Regular'
    END AS segment,
    monetary_value
FROM rfm_scored
ORDER BY monetary_value DESC;
```

The thresholds in the `CASE` statement are pretty standard but you'd tune them for your own business.

## Running It Yourself

1. Download the dataset from the UCI link above
2. Run `01_schema.sql` to create the table
3. Load the CSV (any method works, I usually use `\copy` in psql)
4. Run the other three SQL files in any order

## Things I Learned or Practiced

- Window functions, especially `NTILE` for percentile bucketing and `LAG` for prior-period comparisons
- Writing cohort analysis without a crosstab function (just `CASE` inside aggregates)
- Using `DATE_TRUNC` consistently so monthly grouping doesn't get weird at month boundaries
- Keeping queries readable with CTEs instead of nesting subqueries five deep

## To Do

- Add a results folder with output samples
- Add an indexed vs non-indexed version of the RFM query for a runtime comparison
- Try porting it to Snowflake to see what changes

---

More projects at [github.com/serzh261](https://github.com/serzh261).
