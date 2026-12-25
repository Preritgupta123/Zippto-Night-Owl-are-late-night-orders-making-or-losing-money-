-- Q1 - Total Delivered Orders
SELECT
    COUNT(*) AS total_delivered_orders
FROM orders;

-- Q2 - City Wise Net GMV Ranking
WITH city_gmv AS (
    SELECT
        city,
        ROUND(SUM(net_gmv), 2) AS total_net_gmv
    FROM orders
    WHERE since_launch = TRUE
    GROUP BY city
)

SELECT
    RANK() OVER (
        ORDER BY total_net_gmv DESC
    ) AS city_rank,
    city,
    total_net_gmv
FROM city_gmv
ORDER BY city_rank, city;

-- Q3 - Night Order Share
SELECT
    COUNT(*) AS total_orders,

    SUM(
        CASE
            WHEN is_night = TRUE THEN 1
            ELSE 0
        END
    ) AS night_orders,

    ROUND(
        100.0 * SUM(
            CASE
                WHEN is_night = TRUE THEN 1
                ELSE 0
            END
        ) / COUNT(*),
        2
    ) AS night_order_share_pct

FROM orders
WHERE since_launch = TRUE;

-- Q4 - Average Order Value
SELECT
    order_period,
    COUNT(*) AS total_orders,
    ROUND(SUM(gmv), 2) AS total_gmv,
    ROUND(AVG(gmv), 2) AS average_order_value

FROM orders

WHERE since_launch = TRUE

GROUP BY order_period

ORDER BY order_period;

-- Q5 - On-Time Delivery Percentage
SELECT
    order_period,

    COUNT(*) AS total_orders,

    SUM(
        CASE
            WHEN is_on_time = TRUE THEN 1
            ELSE 0
        END
    ) AS on_time_orders,

    ROUND(
        100.0 * AVG(
            CASE
                WHEN is_on_time = TRUE THEN 1
                ELSE 0
            END
        ),
        2
    ) AS on_time_pct,

    ROUND(
        AVG(delivered_minutes),
        2
    ) AS avg_delivery_minutes

FROM orders

WHERE since_launch = TRUE

GROUP BY order_period

ORDER BY order_period;

-- Q8 - Night Customer Repeat Rate
WITH customer_night_orders AS (

    SELECT
        customer_id,
        COUNT(*) AS night_order_count

    FROM orders

    WHERE since_launch = TRUE
      AND is_night = TRUE

    GROUP BY customer_id
)

SELECT
    COUNT(*) AS total_night_customers,

    SUM(
        CASE
            WHEN night_order_count >= 2 THEN 1
            ELSE 0
        END
    ) AS repeat_customers,

    ROUND(
        100.0 * AVG(
            CASE
                WHEN night_order_count >= 2 THEN 1
                ELSE 0
            END
        ),
        2
    ) AS night_repeat_rate_pct

FROM customer_night_orders;

-- Q9 - Refund Rate
SELECT
    order_period,

    COUNT(*) AS total_orders,

    ROUND(SUM(gmv), 2) AS total_gmv,

    ROUND(
        SUM(refund_amount), 2
    ) AS total_refunds,

    ROUND(
        100.0 * SUM(refund_amount)
        / NULLIF(SUM(gmv), 0),
        2
    ) AS refund_rate_pct

FROM orders

WHERE since_launch = TRUE

GROUP BY order_period

ORDER BY order_period;

-- Q10 - Duplicate Rows Removed
SELECT
    COUNT(*) AS raw_records,

    COUNT(DISTINCT order_id) AS unique_order_ids,

    COUNT(*) - COUNT(DISTINCT order_id)
        AS duplicate_rows_removed,

    ROUND(
        100.0 * (
            COUNT(*) - COUNT(DISTINCT order_id)
        ) / COUNT(*),
        2
    ) AS duplicate_percentage

FROM raw_orders;

-- Q11 - UTC Timestamp Count
SELECT
    COUNT(*) AS total_raw_records,

    SUM(
        CASE
            WHEN created_at LIKE '%Z' THEN 1
            ELSE 0
        END
    ) AS utc_records,

    ROUND(
        100.0 * AVG(
            CASE
                WHEN created_at LIKE '%Z' THEN 1
                ELSE 0
            END
        ),
        2
    ) AS utc_percentage

FROM raw_orders;

