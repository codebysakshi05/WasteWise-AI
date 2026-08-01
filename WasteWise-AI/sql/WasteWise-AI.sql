USE wastewise_ai;

-- ============================================
-- WASTEWISE AI
-- Restaurant Food Waste & Inventory Analytics
-- ============================================

-- ============================================
-- 1. RECIPE ANALYSIS
-- ============================================
SELECT
    m.menu_item_name,
    i.ingredient_name,
    r.quantity_required,
    i.unit,
    ROUND(
        r.quantity_required * i.cost_per_unit,
        2
    ) AS ingredient_cost

FROM recipes r

JOIN menu_items m
    ON r.menu_item_id = m.menu_item_id

JOIN ingredients i
    ON r.ingredient_id = i.ingredient_id

ORDER BY
    m.menu_item_name,
    ingredient_cost DESC;


-- ============================================
-- 2. SALES / DEMAND ANALYSIS
-- ============================================
SELECT
    r.restaurant_name,
    m.menu_item_name,

    SUM(oi.quantity) AS total_sold

FROM orders o

JOIN restaurants r
    ON o.restaurant_id = r.restaurant_id

JOIN order_items oi
    ON o.order_id = oi.order_id

JOIN menu_items m
    ON oi.menu_item_id = m.menu_item_id

GROUP BY
    r.restaurant_id,
    r.restaurant_name,
    m.menu_item_id,
    m.menu_item_name

ORDER BY
    total_sold DESC;

-- ============================================
-- 3. WASTE ANALYSIS
-- ============================================
SELECT
    w.reason,

    ROUND(
        SUM(w.quantity_wasted),
        2
    ) AS total_wasted,

    ROUND(
        SUM(
            w.quantity_wasted * i.cost_per_unit
        ),
        2
    ) AS estimated_waste_cost

FROM waste_records w

JOIN ingredients i
    ON w.ingredient_id = i.ingredient_id

GROUP BY
    w.reason

ORDER BY
    estimated_waste_cost DESC;


-- ============================================
-- 4. WASTE COST ANALYSIS
-- ============================================
SELECT
    r.restaurant_name,

    ROUND(
        SUM(w.quantity_wasted * i.cost_per_unit),
        2
    ) AS total_waste_cost,

    ROUND(
        SUM(w.quantity_wasted),
        2
    ) AS total_quantity_wasted

FROM waste_records w

JOIN restaurants r
    ON w.restaurant_id = r.restaurant_id

JOIN ingredients i
    ON w.ingredient_id = i.ingredient_id

GROUP BY
    r.restaurant_id,
    r.restaurant_name

ORDER BY
    total_waste_cost DESC;


-- ============================================
-- 5. RESTAURANT COMPARISON
-- ============================================

WITH restaurant_waste AS (

    SELECT
        restaurant_id,

        SUM(
            quantity_wasted * i.cost_per_unit
        ) AS waste_cost

    FROM waste_records w

    JOIN ingredients i
        ON w.ingredient_id = i.ingredient_id

    GROUP BY restaurant_id
),

restaurant_sales AS (

    SELECT
        o.restaurant_id,

        SUM(oi.quantity) AS total_items_sold

    FROM orders o

    JOIN order_items oi
        ON o.order_id = oi.order_id

    GROUP BY o.restaurant_id
)

SELECT
    r.restaurant_name,

    ROUND(
        COALESCE(rw.waste_cost, 0),
        2
    ) AS waste_cost,

    COALESCE(
        rs.total_items_sold,
        0
    ) AS total_items_sold,

    ROUND(
        COALESCE(rw.waste_cost, 0)
        /
        NULLIF(rs.total_items_sold, 0),
        2
    ) AS waste_cost_per_item

FROM restaurants r

LEFT JOIN restaurant_waste rw
    ON r.restaurant_id = rw.restaurant_id

LEFT JOIN restaurant_sales rs
    ON r.restaurant_id = rs.restaurant_id

ORDER BY
    waste_cost_per_item DESC;

-- ============================================
-- 6. EXPIRY RISK
-- ============================================
SELECT
    r.restaurant_name,
    i.ingredient_name,

    inv.quantity,
    i.unit,

    inv.expiry_date,

    DATEDIFF(
        inv.expiry_date,
        '2026-08-01'
    ) AS days_remaining,

    ROUND(
        inv.quantity * i.cost_per_unit,
        2
    ) AS inventory_value_at_risk,

    CASE
        WHEN DATEDIFF(
            inv.expiry_date,
            '2026-08-01'
        ) <= 1
        THEN 'CRITICAL'

        WHEN DATEDIFF(
            inv.expiry_date,
            '2026-08-01'
        ) <= 3
        THEN 'HIGH'

        WHEN DATEDIFF(
            inv.expiry_date,
            '2026-08-01'
        ) <= 5
        THEN 'MEDIUM'

        ELSE 'LOW'
    END AS expiry_risk

FROM inventory inv

JOIN restaurants r
    ON inv.restaurant_id = r.restaurant_id

JOIN ingredients i
    ON inv.ingredient_id = i.ingredient_id

WHERE DATEDIFF(
    inv.expiry_date,
    '2026-08-01'
) BETWEEN 0 AND 5

ORDER BY
    days_remaining ASC,
    inventory_value_at_risk DESC;


-- ============================================
-- 7. INVENTORY VS DEMAND
-- ============================================
WITH ingredient_demand AS (

    SELECT
        o.restaurant_id,
        r.ingredient_id,

        SUM(
            oi.quantity * r.quantity_required
        ) AS expected_usage

    FROM orders o

    JOIN order_items oi
        ON o.order_id = oi.order_id

    JOIN recipes r
        ON oi.menu_item_id = r.menu_item_id

    GROUP BY
        o.restaurant_id,
        r.ingredient_id
),

inventory_summary AS (

    SELECT
        restaurant_id,
        ingredient_id,

        SUM(quantity) AS available_quantity

    FROM inventory

    GROUP BY
        restaurant_id,
        ingredient_id
)

SELECT
    res.restaurant_name,
    i.ingredient_name,

    ROUND(
        COALESCE(inv.available_quantity, 0),
        2
    ) AS available_quantity,

    ROUND(
        COALESCE(d.expected_usage, 0),
        2
    ) AS expected_usage,

    ROUND(
        COALESCE(inv.available_quantity, 0)
        -
        COALESCE(d.expected_usage, 0),
        2
    ) AS estimated_remaining,

    i.unit,

    CASE

        WHEN COALESCE(d.expected_usage, 0) = 0
        THEN 'NO RECORDED DEMAND'

        WHEN inv.available_quantity < d.expected_usage
        THEN 'SHORTAGE'

        WHEN inv.available_quantity >
             d.expected_usage * 2
        THEN 'OVERSTOCK'

        ELSE 'HEALTHY'

    END AS inventory_status

FROM restaurants res

JOIN ingredients i

LEFT JOIN inventory_summary inv
    ON res.restaurant_id = inv.restaurant_id
    AND i.ingredient_id = inv.ingredient_id

LEFT JOIN ingredient_demand d
    ON res.restaurant_id = d.restaurant_id
    AND i.ingredient_id = d.ingredient_id

WHERE
    inv.available_quantity IS NOT NULL

ORDER BY
    CASE

        WHEN COALESCE(d.expected_usage, 0) = 0
        THEN 1

        WHEN inv.available_quantity < d.expected_usage
        THEN 2

        WHEN inv.available_quantity >
             d.expected_usage * 2
        THEN 3

        ELSE 4

    END;


-- ============================================
-- 8. WASTEWISE ACTION ENGINE
-- ============================================
WITH ingredient_demand AS (

    SELECT
        o.restaurant_id,
        r.ingredient_id,

        SUM(
            oi.quantity * r.quantity_required
        ) AS expected_usage

    FROM orders o

    JOIN order_items oi
        ON o.order_id = oi.order_id

    JOIN recipes r
        ON oi.menu_item_id = r.menu_item_id

    GROUP BY
        o.restaurant_id,
        r.ingredient_id
),

inventory_summary AS (

    SELECT
        restaurant_id,
        ingredient_id,

        SUM(quantity) AS available_quantity,
        MIN(expiry_date) AS expiry_date

    FROM inventory

    GROUP BY
        restaurant_id,
        ingredient_id
)

SELECT

    res.restaurant_name,
    i.ingredient_name,

    ROUND(
        inv.available_quantity,
        2
    ) AS available_quantity,

    ROUND(
        COALESCE(d.expected_usage, 0),
        2
    ) AS expected_usage,

    ROUND(
        inv.available_quantity
        - COALESCE(d.expected_usage, 0),
        2
    ) AS estimated_remaining,

    ROUND(
        inv.available_quantity * i.cost_per_unit,
        2
    ) AS inventory_value,

    inv.expiry_date,

    DATEDIFF(
        inv.expiry_date,
        '2026-08-01'
    ) AS days_remaining,

    CASE

        WHEN DATEDIFF(
            inv.expiry_date,
            '2026-08-01'
        ) <= 1
        AND inv.available_quantity >
            COALESCE(d.expected_usage, 0) * 2

        THEN 'URGENT: USE OR REDISTRIBUTE'

        WHEN DATEDIFF(
            inv.expiry_date,
            '2026-08-01'
        ) <= 3
        AND inv.available_quantity >
            COALESCE(d.expected_usage, 0) * 2

        THEN 'HIGH: PRIORITIZE USAGE'

        WHEN COALESCE(d.expected_usage, 0) = 0

        THEN 'REVIEW DEMAND BEFORE PURCHASING'

        WHEN inv.available_quantity >
            COALESCE(d.expected_usage, 0) * 2

        THEN 'REDUCE FUTURE PURCHASES'

        WHEN inv.available_quantity <
            COALESCE(d.expected_usage, 0)

        THEN 'CHECK SHORTAGE / REORDER'

        ELSE 'MONITOR'

    END AS recommended_action

FROM inventory_summary inv

JOIN restaurants res
    ON inv.restaurant_id = res.restaurant_id

JOIN ingredients i
    ON inv.ingredient_id = i.ingredient_id

LEFT JOIN ingredient_demand d
    ON inv.restaurant_id = d.restaurant_id
    AND inv.ingredient_id = d.ingredient_id

ORDER BY
    days_remaining ASC,
    inventory_value DESC;


-- ============================================
-- 9. WASTEWISE HEALTH SCORE
-- ============================================
WITH waste_summary AS (

    SELECT
        restaurant_id,

        SUM(
            quantity_wasted * i.cost_per_unit
        ) AS waste_cost

    FROM waste_records w

    JOIN ingredients i
        ON w.ingredient_id = i.ingredient_id

    GROUP BY restaurant_id
),

inventory_summary AS (

    SELECT
        restaurant_id,

        SUM(
            quantity * i.cost_per_unit
        ) AS inventory_value,

        SUM(
            CASE
                WHEN DATEDIFF(
                    expiry_date,
                    '2026-08-01'
                ) <= 3
                THEN quantity * i.cost_per_unit
                ELSE 0
            END
        ) AS expiry_risk_value

    FROM inventory inv

    JOIN ingredients i
        ON inv.ingredient_id = i.ingredient_id

    GROUP BY restaurant_id
),

metrics AS (

    SELECT

        r.restaurant_id,
        r.restaurant_name,

        COALESCE(w.waste_cost, 0)
            AS waste_cost,

        COALESCE(inv.inventory_value, 0)
            AS inventory_value,

        COALESCE(inv.expiry_risk_value, 0)
            AS expiry_risk_value,

        (
            COALESCE(w.waste_cost, 0)
            /
            NULLIF(
                COALESCE(w.waste_cost, 0)
                +
                COALESCE(inv.inventory_value, 0),
                0
            )
        ) * 100 AS waste_rate,

        (
            COALESCE(inv.expiry_risk_value, 0)
            /
            NULLIF(
                COALESCE(inv.inventory_value, 0),
                0
            )
        ) * 100 AS expiry_rate

    FROM restaurants r

    LEFT JOIN waste_summary w
        ON r.restaurant_id = w.restaurant_id

    LEFT JOIN inventory_summary inv
        ON r.restaurant_id = inv.restaurant_id
)

SELECT

    restaurant_name,

    ROUND(
        waste_cost,
        2
    ) AS waste_cost,

    ROUND(
        waste_rate,
        2
    ) AS waste_rate,

    ROUND(
        expiry_risk_value,
        2
    ) AS expiry_risk_value,

    ROUND(
        expiry_rate,
        2
    ) AS expiry_rate,

    (
        CASE
            WHEN waste_rate <= 5 THEN 40
            WHEN waste_rate <= 10 THEN 30
            WHEN waste_rate <= 15 THEN 20
            WHEN waste_rate <= 25 THEN 10
            ELSE 0
        END

        +

        CASE
            WHEN expiry_rate <= 10 THEN 30
            WHEN expiry_rate <= 25 THEN 20
            WHEN expiry_rate <= 40 THEN 10
            ELSE 0
        END

        +

        CASE
            WHEN inventory_value <= 20000 THEN 30
            WHEN inventory_value <= 30000 THEN 20
            WHEN inventory_value <= 40000 THEN 10
            ELSE 0
        END
    ) AS wastewise_score

FROM metrics

ORDER BY
    wastewise_score DESC;