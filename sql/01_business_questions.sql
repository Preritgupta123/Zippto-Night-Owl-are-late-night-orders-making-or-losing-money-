-- Zippto Night Owl
-- 12 Business Questions
-- Author: Prerit Gupta

-- Requires orders, raw_orders, experiment_assignment and unit economics views.

-- Q1. Total delivered orders after cleaning across 16 weeks

SELECT
    COUNT(*) AS total_delivered_orders
FROM orders;

-- Q2. Net GMV by city since launch, ranked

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

-- Q3. Night order share since launch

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

-- Q4. Average order value for night and day orders

SELECT
    order_period,
    COUNT(*) AS total_orders,
    ROUND(SUM(gmv), 2) AS total_gmv,
    ROUND(AVG(gmv), 2) AS average_order_value

FROM orders

WHERE since_launch = TRUE

GROUP BY order_period

ORDER BY order_period;

-- Q5. On-time delivery percentage for night and day orders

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

-- Q6. Contribution margin per night and day order

WITH period_summary AS (

    SELECT
        order_period,

        COUNT(*) AS total_orders,

        SUM(net_revenue) AS total_revenue,

        SUM(rider_cost) AS total_rider_cost,

        SUM(packaging_cost) AS total_packaging_cost,

        SUM(allocated_store_cost) AS allocated_cost,

        SUM(contribution_margin) AS total_cm

    FROM order_profitability

    GROUP BY order_period
),

extra_cost AS (

    SELECT
        SUM(unallocated_store_cost) AS unallocated_cost

    FROM store_night_costs
)

SELECT
    p.order_period,

    p.total_orders,

    ROUND(p.total_revenue, 2)
        AS total_net_revenue,

    ROUND(p.total_rider_cost, 2)
        AS total_rider_cost,

    ROUND(p.total_packaging_cost, 2)
        AS total_packaging_cost,

    ROUND(
        p.allocated_cost +
        CASE
            WHEN p.order_period = 'Night'
            THEN e.unallocated_cost
            ELSE 0
        END,
        2
    ) AS total_store_cost,

    ROUND(
        p.total_cm -
        CASE
            WHEN p.order_period = 'Night'
            THEN e.unallocated_cost
            ELSE 0
        END,
        2
    ) AS total_contribution_margin,

    ROUND(
        (
            p.total_cm -
            CASE
                WHEN p.order_period = 'Night'
                THEN e.unallocated_cost
                ELSE 0
            END
        ) / p.total_orders,
        2
    ) AS cm_per_order

FROM period_summary AS p

CROSS JOIN extra_cost AS e

ORDER BY p.order_period;

-- Q7. City with the most negative night contribution margin

WITH city_summary AS (

    SELECT
        city,

        COUNT(*) AS night_orders,

        SUM(net_revenue) AS total_revenue,

        SUM(variable_cost) AS total_variable_cost,

        SUM(allocated_store_cost) AS allocated_cost,

        SUM(contribution_margin) AS total_cm

    FROM order_profitability

    WHERE is_night = TRUE

    GROUP BY city
),

extra_cost AS (

    SELECT
        city,

        SUM(unallocated_store_cost)
            AS unallocated_cost

    FROM store_night_costs

    GROUP BY city
)

SELECT
    c.city,

    c.night_orders,

    ROUND(
        c.total_revenue / c.night_orders,
        2
    ) AS avg_net_revenue,

    ROUND(
        c.total_variable_cost / c.night_orders,
        2
    ) AS avg_variable_cost,

    ROUND(
        (c.allocated_cost + e.unallocated_cost)
        / c.night_orders,
        2
    ) AS avg_store_cost,

    ROUND(
        c.total_cm - e.unallocated_cost,
        2
    ) AS total_contribution_margin,

    ROUND(
        (c.total_cm - e.unallocated_cost)
        / c.night_orders,
        2
    ) AS cm_per_night_order

FROM city_summary AS c

JOIN extra_cost AS e
    ON c.city = e.city

ORDER BY
    (c.total_cm - e.unallocated_cost)
    / c.night_orders ASC;

-- Q8. Night customer repeat rate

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

-- Q9. Refunded GMV as a percentage of GMV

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

-- Q10. Duplicate order rows removed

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

-- Q11. Raw records with UTC timestamps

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

-- Q12. Night orders per assigned user and free delivery lift

WITH customer_orders AS (

    SELECT
        customer_id,
        COUNT(*) AS night_orders

    FROM orders

    WHERE since_launch = TRUE
      AND is_night = TRUE

    GROUP BY customer_id
),

group_metrics AS (

    SELECT
        e.experiment_group,

        COUNT(*) AS assigned_users,

        SUM(COALESCE(c.night_orders, 0))
            AS total_night_orders,

        AVG(COALESCE(c.night_orders, 0))
            AS orders_per_user

    FROM experiment_assignment AS e

    LEFT JOIN customer_orders AS c
        ON e.customer_id = c.customer_id

    GROUP BY e.experiment_group
),

comparison AS (

    SELECT

        MAX(
            CASE
                WHEN experiment_group = 'control'
                THEN orders_per_user
            END
        ) AS control_avg,

        MAX(
            CASE
                WHEN experiment_group = 'free_delivery'
                THEN orders_per_user
            END
        ) AS treatment_avg

    FROM group_metrics
)

SELECT
    ROUND(control_avg, 6)
        AS control_orders_per_user,

    ROUND(treatment_avg, 6)
        AS free_delivery_orders_per_user,

    ROUND(
        100.0 * (treatment_avg - control_avg)
        / NULLIF(control_avg, 0),
        2
    ) AS lift_pct

FROM comparison;

