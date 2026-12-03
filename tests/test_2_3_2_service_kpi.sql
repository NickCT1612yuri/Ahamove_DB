-- =============================================================================
-- §2.3 query procedures (read-only)
--   mysql -u root -p ahamove_a2 < tests/test_2_3_2_service_kpi.sql
-- =============================================================================
USE ahamove_a2;

-- §2.3.1 sp_Order_SearchDetailed (WHERE + ORDER BY over 5 tables)
-- BALANCE orders in HCMC whose customer phone contains "0901", most expensive first
CALL sp_Order_SearchDetailed('SGN', NULL, 'BALANCE', '0901', NULL, NULL, 'FEE_DESC');
-- Completed orders of October, oldest first
CALL sp_Order_SearchDetailed(NULL, 'COMPLETED', NULL, NULL, '2026-10-01', '2026-10-31', 'CREATED_ASC');
-- "%" is a literal, not a wildcard → 0 rows
CALL sp_Order_SearchDetailed(NULL, NULL, NULL, '%', NULL, NULL, NULL);
-- Expected error: [Search_Input] From date 2026-12-01 is after To date 2026-01-01.
-- CALL sp_Order_SearchDetailed(NULL, NULL, NULL, NULL, '2026-12-01', '2026-01-01', NULL);

-- §2.3.2 sp_Service_RevenueAndDriverKPI (JOIN + WHERE + GROUP BY + HAVING + ORDER BY)
-- All services with at least one completed order in Oct–Nov:
--   SGN/VAN  1 order, 172,800 revenue, 25,920 commission
--   SGN/BIKE 3 orders, 216,000 revenue, 43,200 commission
CALL sp_Service_RevenueAndDriverKPI('SGN', '2026-10-01', '2026-11-30', 1, 0);
-- HAVING filters: at least 2 orders and 100,000 VND → only SGN/BIKE
CALL sp_Service_RevenueAndDriverKPI(NULL, '2026-10-01', '2026-11-30', 2, 100000);
-- Expected errors:
--   [KPI_Input] Start date 2026-12-01 is after end date 2026-11-01.
--   [KPI_Input] City XYZ does not exist.
-- CALL sp_Service_RevenueAndDriverKPI('SGN', '2026-12-01', '2026-11-01', 1, 0);
-- CALL sp_Service_RevenueAndDriverKPI('XYZ', '2026-10-01', '2026-11-30', 1, 0);
