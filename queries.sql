schema_and_data = """
CREATE TABLE Locations (
    location_id INTEGER PRIMARY KEY,
    location_name TEXT,
    location_type TEXT -- 'Storefront' or 'Mobile Truck'
);

CREATE TABLE Suppliers (
    supplier_id INTEGER PRIMARY KEY,
    supplier_name TEXT,
    category TEXT,
    expected_lead_days INTEGER
);

CREATE TABLE Inventory_Shipments (
    shipment_id INTEGER PRIMARY KEY,
    supplier_id INTEGER,
    location_id INTEGER,
    sku TEXT,
    order_date DATE,
    received_date DATE,
    units_ordered INTEGER,
    units_damaged INTEGER,
    unit_cost REAL,
    FOREIGN KEY (supplier_id) REFERENCES Suppliers(supplier_id),
    FOREIGN KEY (location_id) REFERENCES Locations(location_id)
);

CREATE TABLE Daily_Sales (
    sale_id INTEGER PRIMARY KEY,
    location_id INTEGER,
    sku TEXT,
    sale_date DATE,
    units_sold INTEGER,
    stockout_flag INTEGER, -- 1 if ran out of stock, 0 otherwise
    FOREIGN KEY (location_id) REFERENCES Locations(location_id)
);

INSERT INTO Locations VALUES
(1, 'Allentown Flagship', 'Storefront'),
(2, 'Bethlehem Shop', 'Storefront'),
(3, 'Truck Alpha', 'Mobile Truck'),
(4, 'Truck Beta', 'Mobile Truck');

INSERT INTO Suppliers VALUES
(101, 'Lehigh Valley Dairy', 'Dairy Base', 2),
(102, 'Keystone Cones & Cups', 'Packaging', 5),
(103, 'Metro Flavorings', 'Mix-ins', 4);

INSERT INTO Inventory_Shipments VALUES
(1, 101, 1, 'VANILLA_BASE', '2026-07-01', '2026-07-03', 120, 2, 14.50),
(2, 101, 2, 'VANILLA_BASE', '2026-07-01', '2026-07-04', 90, 0, 14.50),
(3, 101, 3, 'CHOC_BASE',    '2026-07-02', '2026-07-06', 80, 5, 15.00),
(4, 102, 1, 'WAFFLE_CONES', '2026-07-01', '2026-07-08', 500, 18, 0.25),
(5, 102, 4, 'WAFFLE_CONES', '2026-07-02', '2026-07-07', 300, 4, 0.25),
(6, 103, 2, 'OREO_CRUMB',   '2026-07-03', '2026-07-09', 60, 1, 8.75),
(7, 103, 3, 'SPRINKLES',    '2026-07-03', '2026-07-07', 50, 0, 5.20);

INSERT INTO Daily_Sales VALUES
(1, 1, 'VANILLA_BASE', '2026-07-05', 35, 0),
(2, 1, 'VANILLA_BASE', '2026-07-06', 42, 0),
(3, 2, 'VANILLA_BASE', '2026-07-05', 28, 0),
(4, 3, 'CHOC_BASE',    '2026-07-07', 30, 1),
(5, 1, 'WAFFLE_CONES', '2026-07-09', 150, 1),
(6, 4, 'WAFFLE_CONES', '2026-07-08', 85, 0),
(7, 2, 'OREO_CRUMB',   '2026-07-10', 18, 0);
"""

cursor.executescript(schema_and_data)
conn.commit()
print("Database created successfully!")


q1 = """
SELECT 
    s.supplier_name,
    COUNT(sh.shipment_id) AS total_shipments,
    ROUND(AVG(julianday(sh.received_date) - julianday(sh.order_date)), 1) AS avg_actual_lead_days,
    s.expected_lead_days,
    ROUND(100.0 * SUM(CASE 
        WHEN (julianday(sh.received_date) - julianday(sh.order_date)) <= s.expected_lead_days 
        THEN 1 ELSE 0 END) / COUNT(sh.shipment_id), 1) AS on_time_rate_pct,
    ROUND(100.0 * SUM(sh.units_damaged) / SUM(sh.units_ordered), 2) AS damage_rate_pct
FROM Inventory_Shipments sh
JOIN Suppliers s ON sh.supplier_id = s.supplier_id
GROUP BY s.supplier_name, s.expected_lead_days
ORDER BY on_time_rate_pct ASC;
"""
df_q1 = pd.read_sql_query(q1, conn)


q2 = """
WITH LocationStockouts AS (
    SELECT 
        l.location_name,
        l.location_type,
        COUNT(d.sale_id) AS days_tracked,
        SUM(d.stockout_flag) AS stockout_days,
        ROUND(100.0 * SUM(d.stockout_flag) / COUNT(d.sale_id), 1) AS stockout_rate_pct
    FROM Daily_Sales d
    JOIN Locations l ON d.location_id = l.location_id
    GROUP BY l.location_name, l.location_type
)
SELECT 
    *,
    RANK() OVER (ORDER BY stockout_rate_pct DESC) AS priority_rank
FROM LocationStockouts;
"""
df_q2 = pd.read_sql_query(q2, conn)


q3 = """
WITH AvgDemand AS (
    SELECT 
        location_id, 
        sku, 
        AVG(units_sold) AS avg_daily_demand
    FROM Daily_Sales
    GROUP BY location_id, sku
),
ActualLeadTime AS (
    SELECT 
        location_id, 
        sku, 
        AVG(julianday(received_date) - julianday(order_date)) AS avg_lead_days
    FROM Inventory_Shipments
    GROUP BY location_id, sku
)
SELECT 
    l.location_name,
    ad.sku,
    ROUND(ad.avg_daily_demand, 1) AS avg_daily_demand,
    ROUND(lt.avg_lead_days, 1) AS avg_lead_days,
    -- Assume 20% safety stock buffer
    ROUND((ad.avg_daily_demand * lt.avg_lead_days) * 1.2, 0) AS recommended_reorder_point
FROM AvgDemand ad
JOIN ActualLeadTime lt ON ad.location_id = lt.location_id AND ad.sku = lt.sku
JOIN Locations l ON ad.location_id = l.location_id
ORDER BY recommended_reorder_point DESC;
"""
df_q3 = pd.read_sql_query(q3, conn)