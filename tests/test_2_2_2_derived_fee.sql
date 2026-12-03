-- =============================================================================
-- §2.2.2 Derived chain: ORDER_REQUEST → RequestFee/TotalFee (B) → PAYMENT → Balance (A)
-- Everything runs in one transaction and is rolled back, so it can be repeated.
--   mysql -u root -p ahamove_a2 < tests/test_2_2_2_derived_fee.sql
-- Order 102: SGN/BIKE, BALANCE, customer 3, DistanceFee 35,000 + TIP x1 (5,000)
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

DROP PROCEDURE IF EXISTS _show_order_102 $$
CREATE PROCEDURE _show_order_102(IN p_Step VARCHAR(60))
BEGIN
  SELECT p_Step AS step, o.RequestFee, o.Discount, o.TotalFee, t.Amount AS Payment, c.Balance AS CustomerBalance
    FROM `ORDER` o
    JOIN TRANSACTION t ON t.OrderID = o.OrderID AND t.TxnType = 'PAYMENT'
    JOIN CUSTOMER c ON c.AccountID = o.CustomerID
   WHERE o.OrderID = 102;
END $$
DELIMITER ;

START TRANSACTION;

CALL _show_order_102('before');

-- INSERT fires B then A: LOADING x2 (15,000 each) → RequestFee 35,000, TotalFee 70,000,
-- payment -70,000 and customer 3's balance 30,000 lower.
INSERT INTO ORDER_REQUEST (OrderID, RequestCode, Quantity) VALUES (102, 'LOADING', 2);
CALL _show_order_102('after INSERT LOADING x2');

-- UPDATE fires the same chain: TIP x1 → x4 (+15,000)
UPDATE ORDER_REQUEST SET Quantity = 4 WHERE OrderID = 102 AND RequestCode = 'TIP';
CALL _show_order_102('after UPDATE TIP x4');

-- DELETE fires it too: remove LOADING (-30,000)
DELETE FROM ORDER_REQUEST WHERE OrderID = 102 AND RequestCode = 'LOADING';
CALL _show_order_102('after DELETE LOADING');

-- Attribute A on its own: a top-up moves the wallet of customer 2 (30,000 → 130,000)
INSERT INTO TRANSACTION (TxnType, Amount, CreatedAt, AccountID) VALUES ('TOPUP', 100000, NOW(), 2);
SELECT 'customer 2 after a 100,000 top-up' AS step, Balance FROM CUSTOMER WHERE AccountID = 2;

-- Rejected statements (nothing changes)
CALL _expect_error('BOOLEAN request with quantity 2',
  'INSERT INTO ORDER_REQUEST VALUES (102, ''EXPRESS'', 2)', 'C5_Request');
CALL _expect_error('PER_UNIT request above MaxInput',
  'INSERT INTO ORDER_REQUEST VALUES (102, ''WAITING'', 9)', 'C5_Request');
DELETE FROM SERVICE_REQUEST WHERE CityID = 'SGN' AND GroupCode = 'BIKE' AND RequestCode = 'RETURN_TRIP';
CALL _expect_error('request the service does not offer',
  'INSERT INTO ORDER_REQUEST VALUES (102, ''RETURN_TRIP'', 1)', 'C5_Request');
CALL _expect_error('requests are frozen once a driver accepted',
  'INSERT INTO ORDER_REQUEST VALUES (105, ''WAITING'', 1)', 'C4_Fee');
CALL _expect_error('driver wallet below -CreditLimit',
  'INSERT INTO TRANSACTION (TxnType, Amount, CreatedAt, AccountID, OrderID) VALUES (''COMMISSION'', -900000, NOW(), 7, 107)',
  'C11_Wallet');
CALL _expect_error('customer wallet cannot cover a bigger fee (customer 2, order 108 is closed)',
  'INSERT INTO TRANSACTION (TxnType, Amount, CreatedAt, AccountID, OrderID) VALUES (''PAYMENT'', -900000, NOW(), 2, 108)',
  'C11_Wallet');

ROLLBACK;
CALL _show_order_102('after ROLLBACK (back to seed)');

DROP PROCEDURE _expect_error;
DROP PROCEDURE _show_order_102;
