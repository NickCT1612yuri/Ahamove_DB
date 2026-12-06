-- =============================================================================
-- §2.1 CRUD on `ORDER` — sp_Order_Create / UpdateDetails / UpdateLifecycle / Delete
-- Run on a freshly reset database (the procedures COMMIT their changes):
--   mysql -u root -p ahamove_a2 < tests/test_2_1_order_crud.sql
-- Each "expect" line prints PASS/FAIL with the message MySQL returned.
-- =============================================================================
USE ahamove_a2;

DELIMITER $$
DROP PROCEDURE IF EXISTS _expect_error $$
CREATE PROCEDURE _expect_error(IN p_Label VARCHAR(80), IN p_Sql TEXT, IN p_Code VARCHAR(40))
BEGIN
  DECLARE v_msg TEXT DEFAULT NULL;
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
  SET @sql = p_Sql;
  PREPARE stmt FROM @sql;
  EXECUTE stmt;
  DEALLOCATE PREPARE stmt;
  SELECT p_Label AS test, IF(v_msg LIKE CONCAT('[', p_Code, ']%'), 'PASS', 'FAIL') AS result, v_msg AS message;
END $$
DELIMITER ;

-- ---------------------------------------------------------------------------
-- INSERT: happy path — BALANCE, promo AHA50, two drop-offs
--   DistanceFee 15,000 + 5,000 x 6.5 = 47,500; StopFee 8,000 x 1; -5,000 → 50,500
-- ---------------------------------------------------------------------------
SELECT Balance AS cust1_balance_before FROM CUSTOMER WHERE AccountID = 1;
CALL sp_Order_Create(1, 'SGN', 'BIKE', 'BALANCE', 6.5, 5, 'AHA50', NULL,
  '268 Ly Thuong Kiet, District 10', 'Nguyen Minh Anh', '0901000001',
  '[{"address":"1 Vo Van Ngan, Thu Duc","name":"Tran Van Binh","mobile":"0909111222","cod":150000},
    {"address":"9 Truong Sa, Binh Thanh","name":"Lam Quoc Viet","mobile":"0909111007","cod":0}]');
SET @new_id = (SELECT MAX(OrderID) FROM `ORDER`);
SELECT OrderID, Status, DistanceFee, StopFee, Discount, TotalFee FROM `ORDER` WHERE OrderID = @new_id;
SELECT SeqNo, TrackingNumber, ContactName, COD FROM PATH_POINT WHERE OrderID = @new_id;
SELECT Balance AS cust1_balance_after FROM CUSTOMER WHERE AccountID = 1;   -- 50,500 lower

-- INSERT: validation failures
CALL _expect_error('expired promotion',
  'CALL sp_Order_Create(1,''SGN'',''BIKE'',''CASH'',3,2,''EXP2025'',NULL,''A'',''An'',''0901000001'',''[{"address":"B","name":"Binh","mobile":"0909111222"}]'')',
  'C13_Promo');
CALL _expect_error('wallet too low (customer 2)',
  'CALL sp_Order_Create(2,''SGN'',''BIKE'',''BALANCE'',10,2,NULL,NULL,''A'',''Ha'',''0901000002'',''[{"address":"B","name":"Binh","mobile":"0909111222"}]'')',
  'C3_Wallet');
CALL _expect_error('more drop-offs than MaxStops',
  'CALL sp_Order_Create(1,''SGN'',''EXPRESS'',''CASH'',3,2,NULL,NULL,''A'',''An'',''0901000001'',''[{"address":"B","name":"B","mobile":"0909111222"},{"address":"C","name":"C","mobile":"0909111223"},{"address":"D","name":"D","mobile":"0909111224"}]'')',
  'C1_Route');
CALL _expect_error('CASH_BY_RECIPIENT with two drop-offs',
  'CALL sp_Order_Create(1,''SGN'',''BIKE'',''CASH_BY_RECIPIENT'',3,2,NULL,NULL,''A'',''An'',''0901000001'',''[{"address":"B","name":"B","mobile":"0909111222"},{"address":"C","name":"C","mobile":"0909111223"}]'')',
  'C3_Payment');
CALL _expect_error('bad drop-off mobile',
  'CALL sp_Order_Create(1,''SGN'',''BIKE'',''CASH'',3,2,NULL,NULL,''A'',''An'',''0901000001'',''[{"address":"B","name":"B","mobile":"12345"}]'')',
  'C1_Route');
CALL _expect_error('COD above MaxCOD',
  'CALL sp_Order_Create(1,''SGN'',''BIKE'',''CASH'',3,2,NULL,NULL,''A'',''An'',''0901000001'',''[{"address":"B","name":"B","mobile":"0909111222","cod":2500000}]'')',
  'C2_COD');
CALL _expect_error('schedule less than 15 minutes ahead',
  'CALL sp_Order_Create(1,''SGN'',''BIKE'',''CASH'',3,2,NULL,NOW() + INTERVAL 5 MINUTE,''A'',''An'',''0901000001'',''[{"address":"B","name":"B","mobile":"0909111222"}]'')',
  'C6_Schedule');
CALL _expect_error('unknown service',
  'CALL sp_Order_Create(1,''SGN'',''BOAT'',''CASH'',3,2,NULL,NULL,''A'',''An'',''0901000001'',''[{"address":"B","name":"B","mobile":"0909111222"}]'')',
  'Order_Input');

-- ---------------------------------------------------------------------------
-- INSERT with distance NULL: estimated from the addresses (fn_EstimateRouteKm).
-- Seed addresses reuse their stored coordinates; new text gets a fixed pseudo
-- position, so the same route always costs the same.
-- ---------------------------------------------------------------------------
SET @route = '[{"address":"1 Vo Van Ngan, Thu Duc","name":"Binh","mobile":"0909111222"}]';
SET @km = fn_EstimateRouteKm('SGN', '268 Ly Thuong Kiet, District 10', @route);
CALL sp_Order_Create(1, 'SGN', 'BIKE', 'CASH', NULL, 2, NULL, NULL,
  '268 Ly Thuong Kiet, District 10', 'An', '0901000001', @route);
SET @auto_id = (SELECT MAX(OrderID) FROM `ORDER`);
SELECT 'distance estimated from the route' AS test,
       IF(o.Distance = @km AND @km > 0 AND p.Lat = 10.7726000, 'PASS', 'FAIL') AS result,
       CONCAT(o.Distance, ' km, pick-up at ', p.Lat, ',', p.Lng) AS message
  FROM `ORDER` o JOIN PATH_POINT p ON p.OrderID = o.OrderID AND p.SeqNo = 0
 WHERE o.OrderID = @auto_id;
SELECT 'same address, same position' AS test,
       IF(ST_Equals(_geocode('SGN', '12 Le Loi, Quan 1'), _geocode('SGN', ' 12 LE LOI, quan 1')), 'PASS', 'FAIL') AS result,
       ST_AsText(_geocode('SGN', '12 Le Loi, Quan 1')) AS message;
CALL _expect_error('negative distance',
  'CALL sp_Order_Create(1,''SGN'',''BIKE'',''CASH'',-1,2,NULL,NULL,''A'',''An'',''0901000001'',''[{"address":"B","name":"B","mobile":"0909111222"}]'')',
  'C4_Fee');

-- ---------------------------------------------------------------------------
-- UPDATE details: weight 3 kg + promotion PCT10 instead of AHA50; the route and distance fee stay
-- as created (C4), the discount is applied and the wallet payment follows
-- ---------------------------------------------------------------------------
SET @fee_before = (SELECT DistanceFee FROM `ORDER` WHERE OrderID = @new_id);
SET @sql = CONCAT('CALL sp_Order_UpdateDetails(', @new_id, ', 1, 3, ''PCT10'', NULL, NULL)');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SELECT 'details updated, distance fee kept' AS test,
       IF(o.DistanceFee = @fee_before AND o.Weight = 3 AND o.PromoCode = 'PCT10' AND t.Amount = -o.TotalFee,
          'PASS', 'FAIL') AS result,
       CONCAT('distance fee ', o.DistanceFee, ', discount ', o.Discount, ', total ', o.TotalFee,
              ', payment ', t.Amount) AS message
  FROM `ORDER` o JOIN TRANSACTION t ON t.OrderID = o.OrderID AND t.TxnType = 'PAYMENT'
 WHERE o.OrderID = @new_id;

CALL _expect_error('edit by another customer',
  CONCAT('CALL sp_Order_UpdateDetails(', @new_id, ', 2, 5, NULL, NULL, NULL)'), 'C10_Owner');
CALL _expect_error('edit a COMPLETED order',
  'CALL sp_Order_UpdateDetails(105, 1, 5, NULL, NULL, NULL)', 'C6_Lifecycle');
CALL _expect_error('an ASSIGNING order cannot go back to IDLE with a pick-up time',
  'CALL sp_Order_UpdateDetails(102, 3, 5, NULL, ''2030-01-01 10:00:00'', NULL)', 'C6_Schedule');

-- Special requests through the same procedure: LOADING x2 (15,000 each) → RequestFee 30,000;
-- the §2.2.2 triggers reprice the order and the payment follows.
SET @sql = CONCAT('CALL sp_Order_UpdateDetails(', @new_id,
                  ', 1, 5, ''AHA50'', NULL, ''[{"code":"LOADING","qty":2}]'')');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SELECT 'requests set through UpdateDetails' AS test,
       IF(o.RequestFee = 30000 AND t.Amount = -o.TotalFee, 'PASS', 'FAIL') AS result,
       CONCAT('RequestFee ', o.RequestFee, ', total ', o.TotalFee, ', payment ', t.Amount) AS message
  FROM `ORDER` o JOIN TRANSACTION t ON t.OrderID = o.OrderID AND t.TxnType = 'PAYMENT'
 WHERE o.OrderID = @new_id;
CALL _expect_error('yes/no request with quantity 2',
  CONCAT('CALL sp_Order_UpdateDetails(', @new_id, ', 1, 5, ''AHA50'', NULL, ''[{"code":"EXPRESS","qty":2}]'')'),
  'C5_Request');
CALL _expect_error('unknown special request',
  CONCAT('CALL sp_Order_UpdateDetails(', @new_id, ', 1, 5, ''AHA50'', NULL, ''[{"code":"BOAT","qty":1}]'')'),
  'C5_Request');
SET @sql = CONCAT('CALL sp_Order_UpdateDetails(', @new_id,
                  ', 1, 5, ''AHA50'', NULL, ''[{"code":"LOADING","qty":0}]'')');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SELECT 'request removed with qty 0' AS test,
       IF(RequestFee = 0, 'PASS', 'FAIL') AS result, CONCAT('RequestFee ', RequestFee) AS message
  FROM `ORDER` WHERE OrderID = @new_id;

-- ---------------------------------------------------------------------------
-- UPDATE life cycle
-- ---------------------------------------------------------------------------
CALL _expect_error('assign a scheduled order too early (101)',
  'CALL sp_Order_UpdateLifecycle(101, ''ASSIGN_DRIVER'', 6, NULL, NULL, NULL)', 'C6_Schedule');
CALL _expect_error('C8: driver 9 has expired insurance',
  'CALL sp_Order_UpdateLifecycle(102, ''ASSIGN_DRIVER'', 9, NULL, NULL, NULL)', 'C8_Eligibility');

CALL sp_Order_UpdateLifecycle(102, 'ASSIGN_DRIVER', 6, NULL, NULL, NULL);
CALL sp_Order_UpdateLifecycle(102, 'START_TRIP', 6, NULL, NULL, NULL);
CALL sp_Order_UpdateLifecycle(102, 'COMPLETE_ORDER', 6, NULL, NULL, NULL);
SELECT OrderID, Status, DriverID, AcceptedAt IS NOT NULL AS accepted, CompletedAt IS NOT NULL AS completed
  FROM `ORDER` WHERE OrderID = 102;
-- Driver ledger of 102 (BALANCE 40,000, rate 20%, COD 150,000): +40,000 / -8,000 / -150,000
SELECT TxnType, Amount FROM TRANSACTION WHERE OrderID = 102 AND AccountID = 6 ORDER BY TxnID;
SELECT WorkStatus, Balance FROM DRIVER WHERE AccountID = 6;

CALL sp_Order_UpdateLifecycle(102, 'RATE_ORDER', 3, NULL, 5, 'Quick and polite');
SELECT AvgRating AS driver6_avg_rating FROM DRIVER WHERE AccountID = 6;   -- (5+4+5)/3
CALL _expect_error('rate twice',
  'CALL sp_Order_UpdateLifecycle(102, ''RATE_ORDER'', 3, NULL, 4, NULL)', 'C9_Rating');

CALL _expect_error('customer cancels an IN_PROCESS order (104)',
  'CALL sp_Order_UpdateLifecycle(104, ''CANCEL_ORDER'', 16, NULL, NULL, NULL)', 'C7_Cancel');
CALL _expect_error('staff 12 lacks CANCEL_ORDER',
  'CALL sp_Order_UpdateLifecycle(104, ''CANCEL_ORDER'', 12, ''Road closed'', NULL, NULL)', 'C12_Permission');
CALL sp_Order_UpdateLifecycle(104, 'CANCEL_ORDER', 11, 'Road closed by flooding', NULL, NULL);
SELECT o.Status, o.CancelledByType, o.CancelReason, d.WorkStatus AS driver10
  FROM `ORDER` o JOIN DRIVER d ON d.AccountID = 10 WHERE o.OrderID = 104;

-- 5th withdrawal: system cancel + full refund of 35,000 to customer 1 (C7)
CALL sp_Order_UpdateLifecycle(103, 'WITHDRAW_DRIVER', 7, NULL, NULL, NULL);
SELECT Status, WithdrawCount, CancelledByType FROM `ORDER` WHERE OrderID = 103;
SELECT TxnType, Amount FROM TRANSACTION WHERE OrderID = 103 ORDER BY TxnID;

-- ---------------------------------------------------------------------------
-- DELETE
-- ---------------------------------------------------------------------------
CALL _expect_error('delete a COMPLETED order',
  'CALL sp_Order_Delete(105, 1)', 'Delete_Blocked');
CALL _expect_error('delete someone else''s order',
  CONCAT('CALL sp_Order_Delete(', @new_id, ', 2)'), 'Delete_Permission');
SELECT Balance AS cust1_before_delete FROM CUSTOMER WHERE AccountID = 1;
SET @sql = CONCAT('CALL sp_Order_Delete(', @new_id, ', 1)');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
SELECT Balance AS cust1_after_delete FROM CUSTOMER WHERE AccountID = 1;   -- payment returned
SELECT COUNT(*) AS rows_left FROM PATH_POINT WHERE OrderID = @new_id;      -- 0 (cascade)

DROP PROCEDURE _expect_error;
