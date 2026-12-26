-- Order Economics

CREATE OR REPLACE VIEW order_economics AS

SELECT
    o.*,

    o.gmv - o.discount
        AS discounted_gmv,

    0.22 * (o.gmv - o.discount)
        + o.delivery_fee
        AS net_revenue,

    r.rider_cost_per_order
        AS rider_cost,

    7.0
        AS packaging_cost,

    r.rider_cost_per_order + 7.0
        AS variable_cost,

    (
        0.22 * (o.gmv - o.discount)
        + o.delivery_fee
        - r.rider_cost_per_order
        - 7.0
    ) AS cm_before_store_cost

FROM orders AS o

LEFT JOIN rider_cost AS r
    ON o.order_hour = r.hour

WHERE o.since_launch = TRUE;

-- Store Night Calendar

CREATE OR REPLACE VIEW store_night_calendar AS

WITH operating_dates AS (

    SELECT
        CAST(calendar_date AS DATE) AS order_date

    FROM generate_series(
        DATE '2026-09-28',
        DATE '2026-11-22',
        INTERVAL '1 day'
    ) AS dates(calendar_date)

)

SELECT
    s.store_id,
    s.city,
    d.order_date

FROM stores AS s

CROSS JOIN operating_dates AS d

WHERE s.night_enabled = TRUE;

-- Store Night Costs

CREATE OR REPLACE VIEW store_night_costs AS

WITH night_order_counts AS (

    SELECT
        store_id,
        order_date,
        COUNT(*) AS night_orders

    FROM order_economics

    WHERE is_night = TRUE

    GROUP BY store_id, order_date
)

SELECT
    c.store_id,
    c.city,
    c.order_date,

    COALESCE(n.night_orders, 0)
        AS night_orders,

    2300.0
        AS total_store_cost,

    2300.0
        / NULLIF(n.night_orders, 0)
        AS store_cost_per_order,

    CASE
        WHEN COALESCE(n.night_orders, 0) = 0
        THEN 2300.0
        ELSE 0
    END AS unallocated_store_cost

FROM store_night_calendar AS c

LEFT JOIN night_order_counts AS n

    ON c.store_id = n.store_id
    AND c.order_date = n.order_date;

-- Order Profitability

CREATE OR REPLACE VIEW order_profitability AS

SELECT
    o.*,

    CASE
        WHEN o.is_night = TRUE
        THEN s.store_cost_per_order
        ELSE 0
    END AS allocated_store_cost,

    o.cm_before_store_cost
    -
    CASE
        WHEN o.is_night = TRUE
        THEN s.store_cost_per_order
        ELSE 0
    END AS contribution_margin

FROM order_economics AS o

LEFT JOIN store_night_costs AS s

    ON o.store_id = s.store_id
    AND o.order_date = s.order_date
    AND o.is_night = TRUE;

-- Hourly Profitability Analysis

SELECT
    order_hour,
    COUNT(*) AS total_orders,
    ROUND(AVG(gmv), 2) AS avg_order_value,
    ROUND(AVG(net_revenue), 2) AS avg_net_revenue,
    ROUND(AVG(rider_cost), 2) AS avg_rider_cost,
    ROUND(AVG(packaging_cost), 2) AS avg_packaging_cost,
    ROUND(AVG(allocated_store_cost), 2) AS avg_store_cost,
    ROUND(AVG(cm_before_store_cost), 2) AS cm_before_store_cost,
    ROUND(SUM(contribution_margin), 2) AS total_cm,
    ROUND(AVG(contribution_margin), 2) AS cm_per_order

FROM order_profitability

WHERE is_night = TRUE

GROUP BY order_hour

ORDER BY order_hour;

-- City Hourly Profitability Analysis

SELECT
    city,
    order_hour,
    order_period,
    COUNT(*) AS total_orders,
    ROUND(AVG(gmv), 2) AS avg_order_value,
    ROUND(AVG(net_revenue), 2) AS avg_net_revenue,
    ROUND(AVG(rider_cost), 2) AS avg_rider_cost,
    ROUND(AVG(packaging_cost), 2) AS avg_packaging_cost,
    ROUND(AVG(allocated_store_cost), 2) AS avg_store_cost,
    ROUND(SUM(contribution_margin), 2) AS total_cm,
    ROUND(AVG(contribution_margin), 2) AS cm_per_order

FROM order_profitability

GROUP BY city, order_hour, order_period

ORDER BY city, order_hour;

-- Break Even Analysis

WITH city_contribution AS (

    SELECT
        city,
        COUNT(*) AS total_night_orders,
        AVG(cm_before_store_cost) AS avg_contribution

    FROM order_profitability

    WHERE is_night = TRUE

    GROUP BY city
),

store_capacity AS (

    SELECT
        city,
        COUNT(*) AS total_store_nights

    FROM store_night_calendar

    GROUP BY city
)

SELECT
    c.city,
    c.total_night_orders,
    s.total_store_nights,

    ROUND(
        c.total_night_orders * 1.0
        / s.total_store_nights, 2
    ) AS current_orders_per_store_night,

    ROUND(
        c.avg_contribution, 2
    ) AS contribution_before_store_cost,

    CASE
        WHEN c.avg_contribution > 0
        THEN CEIL(
            2300.0 / c.avg_contribution
        )
    END AS break_even_orders,

    CASE
        WHEN c.avg_contribution > 0
        THEN ROUND(
            (
                (2300.0 / c.avg_contribution)
                /
                (c.total_night_orders * 1.0
                / s.total_store_nights)
                - 1
            ) * 100, 2
        )
    END AS required_growth_pct

FROM city_contribution AS c

JOIN store_capacity AS s
    ON c.city = s.city

ORDER BY required_growth_pct DESC;

