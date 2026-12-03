-- =============================================================================
-- §2.4.1 fn_CalculateDriverNetSettlement (cursor over completed orders)
--   mysql -u root -p ahamove_a2 < tests/test_2_4_1_driver_settlement.sql
-- =============================================================================
USE ahamove_a2;

-- Driver 6, Oct–Nov: orders 105 + 106 (BALANCE)
--   Fees 166,000 | Commission -33,200 | Wallet earning +166,000 | COD to remit -200,000
--   Net -67,200 = the driver's ledger, i.e. DRIVER.Balance
SELECT fn_CalculateDriverNetSettlement(6, '2026-10-01', '2026-11-30') AS driver_6;
SELECT Balance AS driver_6_balance FROM DRIVER WHERE AccountID = 6;

-- Driver 7: order 107 paid in CASH → fee kept in cash, only commission + COD hit the wallet
SELECT fn_CalculateDriverNetSettlement(7, '2026-10-01', '2026-11-30') AS driver_7;

-- One driver per row: settlement of every driver for November
SELECT d.AccountID, a.Name, fn_CalculateDriverNetSettlement(d.AccountID, '2026-11-01', '2026-11-30') AS november
  FROM DRIVER d JOIN ACCOUNT a ON a.AccountID = d.AccountID;

-- Input validation (returned as text, functions cannot SIGNAL into a SELECT list nicely)
SELECT fn_CalculateDriverNetSettlement(999, '2026-10-01', '2026-11-30') AS unknown_driver;
SELECT fn_CalculateDriverNetSettlement(6, '2026-11-30', '2026-10-01') AS inverted_dates;
SELECT fn_CalculateDriverNetSettlement(6, NULL, '2026-10-01') AS missing_date;
