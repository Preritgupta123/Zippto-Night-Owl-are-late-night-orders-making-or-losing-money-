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

