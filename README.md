# Multi-Location Supply Chain & Inventory SQL Analysis

## Project Overview
This project models supply chain operations across 2 retail storefronts and 2 mobile trucks to address inventory stockouts, damaged shipments, and late vendor deliveries. Using relational database design and analytical SQL queries, the analysis evaluates supplier reliability, ranks location-level stockout risk, and calculates dynamic reorder points to improve fulfillment consistency.

## Database Schema
The SQLite database consists of four normalized tables:
* **`Locations`** – Stores location IDs, names, and types (`Storefront` or `Mobile Truck`).
* **`Suppliers`** – Tracks supplier details, product categories, and expected lead times in days.
* **`Inventory_Shipments`** – Logs purchase orders, order and receipt dates, units ordered, damaged units, and unit costs linked by `supplier_id` and `location_id`.
* **`Daily_Sales`** – Records daily SKU unit sales and binary stockout flags (`1` = stockout, `0` = in stock) per location.

## Key Insights & Recommendations
* **Supplier Lead Times & Damage Rates:** **Keystone Cones & Cups** averaged a 6.0-day actual lead time versus a 5-day target with a 2.75% damage rate—recommend renegotiating SLA terms, adding protective packaging standards, or qualifying a backup vendor. **Lehigh Valley Dairy** also exceeded its 2-day target (3.0-day average) and recorded a 2.41% damage rate, warranting closer monitoring of cold-chain transit handling.
* **Stockout Risk Concentration:** **Truck Alpha** (`CHOC_BASE`) and **Allentown Flagship** (`WAFFLE_CONES`) experienced the highest stockout rates among tracked days. Prioritize buffer stock allocation and more frequent mid-week replenishment checks at both locations.
* **Dynamic Reorder Points (ROP):** Using actual lead times and a 20% safety stock buffer (`Avg Daily Demand × Actual Lead Days × 1.2`), the highest required reorder thresholds are **WAFFLE_CONES** at Allentown Flagship (~1,260 units) and Truck Beta (~510 units), followed by **CHOC_BASE** at Truck Alpha (~144 units). Update manual ordering triggers to align with these data-driven thresholds.

## Tools Used
* **SQL (SQLite)** – Schema design, `JOIN`s, `CTE`s, `CASE` statements, date calculations, and window functions (`RANK() OVER`).
* **Python (Pandas, `sqlite3`)** – Executing queries in Google Colab and displaying structured output tables.
* **Excel** – Exporting query results to visualize supplier KPIs and stockout trends.
