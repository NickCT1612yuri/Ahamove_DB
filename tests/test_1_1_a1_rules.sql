-- =============================================================================
-- §1.1 A1 rules that need triggers (besides C8, C10 and the §2.2.2 chain):
-- disjoint ACCOUNT subclasses, C12 owners / verifier, C11 ledger owner,
-- C5 catalogue, C6 order life cycle, points and photos, C7 canceller, the C11 transaction
-- keys and the C8 wallet check for COD orders.
-- Everything runs in one transaction and is rolled back, so it can be repeated.
--   mysql -u root -p ahamove_a2 < tests/test_1_1_a1_rules.sql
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
  SELECT p_Label AS test, IF(v_msg LIKE CONCAT('[', p_Code, ']%') OR v_msg LIKE CONCAT(p_Code, '%'), 'PASS', 'FAIL') AS result, v_msg AS message;
END $$
DELIMITER ;

START TRANSACTION;

-- Disjoint subclasses: AccountType decides the one subclass table
CALL _expect_error('driver #6 cannot also be a customer',
  'INSERT INTO CUSTOMER (AccountID) VALUES (6)', 'Account_Type');
CALL _expect_error('customer #1 cannot become staff',
  'INSERT INTO STAFF (AccountID, Position) VALUES (1, ''Support'')', 'Account_Type');
CALL _expect_error('AccountType never changes',
  'UPDATE ACCOUNT SET AccountType = ''STAFF'' WHERE AccountID = 1', 'Account_Type');

-- C12: verifier permission, owner kind, vehicle owner
CALL _expect_error('staff #12 has no VERIFY_DRIVER',
  'UPDATE DRIVER SET VerifiedBy = 12, VerifiedAt = NOW() WHERE AccountID = 8', 'C12_Permission');
CALL _expect_error('a driver cannot use a PARTNER owner',
  'UPDATE DRIVER SET OwnerID = 5 WHERE AccountID = 8', 'C12_Owner');
CALL _expect_error('OwnerType never changes',
  'UPDATE OWNER SET OwnerType = ''PARTNER'' WHERE OwnerID = 1', 'C12_Owner');
CALL _expect_error('a vehicle never changes owner',
  'UPDATE VEHICLE SET OwnerID = 2 WHERE PlateNumber = ''59-X1 111.11''', 'C12_Owner');

-- C11: who may hold each kind of transaction
CALL _expect_error('EARNING of order 105 goes to its driver, not customer #1',
  'INSERT INTO TRANSACTION (TxnType, Amount, CreatedAt, AccountID, OrderID) VALUES (''EARNING'', 1000, NOW(), 1, 105)',
  'C11_Ledger');
CALL _expect_error('PAYMENT of order 105 belongs to customer #1, not #3',
  'INSERT INTO TRANSACTION (TxnType, Amount, CreatedAt, AccountID, OrderID) VALUES (''PAYMENT'', -1000, NOW(), 3, 105)',
  'C11_Ledger');
CALL _expect_error('COD must equal the drop-off COD (200,000)',
  'INSERT INTO TRANSACTION (TxnType, Amount, CreatedAt, AccountID, OrderID, SeqNo) VALUES (''COD'', -1000, NOW(), 6, 105, 1)',
  'C11_Ledger');

-- C6 / C9: closed orders are history, a rating is given once
CALL _expect_error('COMPLETED order 105 cannot change',
  'UPDATE `ORDER` SET Weight = 6 WHERE OrderID = 105', 'C6_Lifecycle');
CALL _expect_error('CANCELLED order 108 cannot be reopened',
  'UPDATE `ORDER` SET Status = ''ASSIGNING'', CancelledAt = NULL, CancelledBy = NULL, CancelledByType = NULL, CancelReason = NULL WHERE OrderID = 108',
  'C6_Lifecycle');
CALL _expect_error('order 105 was already rated',
  'UPDATE `ORDER` SET RatingStars = 1 WHERE OrderID = 105', 'C9_Rating');

-- C5: a BOOLEAN request is offered with MaxInput 1
CALL _expect_error('EXPRESS (yes/no) cannot be offered up to 3',
  'UPDATE SERVICE_REQUEST SET MaxInput = 3 WHERE CityID = ''SGN'' AND GroupCode = ''BIKE'' AND RequestCode = ''EXPRESS''',
  'C5_Request');
CALL _expect_error('LOADING (offered up to 5) cannot become yes/no',
  'UPDATE SPECIAL_REQUEST SET RequestType = ''BOOLEAN'' WHERE RequestCode = ''LOADING''', 'C5_Request');

-- C6: status moves forward only; completion needs every drop-off marked; points marked once
CALL _expect_error('ASSIGNING order 102 cannot jump to COMPLETED',
  'UPDATE `ORDER` SET Status = ''COMPLETED'', DriverID = 6, AcceptedAt = NOW(), StartedAt = NOW(), CompletedAt = NOW() WHERE OrderID = 102',
  'C6_Lifecycle');
CALL _expect_error('order 104 still has a PENDING drop-off',
  'UPDATE `ORDER` SET Status = ''COMPLETED'', CompletedAt = NOW() WHERE OrderID = 104', 'C6_Lifecycle');
CALL _expect_error('point 105/1 is already SUCCESS',
  'UPDATE PATH_POINT SET PointStatus = ''FAILED'' WHERE OrderID = 105 AND SeqNo = 1', 'C6_Point');
CALL _expect_error('no proof photo on an unmarked drop-off',
  'INSERT INTO PROOF_PHOTO VALUES (102, 1, 1, ''https://img.example/x.jpg'', 1000)', 'C6_Photo');

-- C7: CancelledBy determines CancelledByType
CALL _expect_error('customer #2 cannot cancel order 101 of customer #1',
  'UPDATE `ORDER` SET Status = ''CANCELLED'', CancelledAt = NOW(), CancelledBy = 2, CancelledByType = ''CUSTOMER'' WHERE OrderID = 101',
  'C7_Cancel');
CALL _expect_error('staff #12 has no CANCEL_ORDER',
  'UPDATE `ORDER` SET Status = ''CANCELLED'', CancelledAt = NOW(), CancelledBy = 12, CancelledByType = ''STAFF'', CancelReason = ''x'' WHERE OrderID = 101',
  'C12_Permission');
CALL _expect_error('staff #11 cannot be recorded as a CUSTOMER canceller',
  'UPDATE `ORDER` SET Status = ''CANCELLED'', CancelledAt = NOW(), CancelledBy = 11, CancelledByType = ''CUSTOMER'', CancelReason = ''x'' WHERE OrderID = 101',
  'C7_Cancel');

-- C11 keys (UNIQUE in 01_schema): one PAYMENT per order, one COD per drop-off
CALL _expect_error('order 105 already has its PAYMENT',
  'INSERT INTO TRANSACTION (TxnType, Amount, CreatedAt, AccountID, OrderID) VALUES (''PAYMENT'', -1000, NOW(), 1, 105)',
  'Duplicate');
CALL _expect_error('drop-off 105/1 is already settled',
  'INSERT INTO TRANSACTION (TxnType, Amount, CreatedAt, AccountID, OrderID, SeqNo) VALUES (''COD'', -200000, NOW(), 6, 105, 1)',
  'Duplicate');

-- C8 + C11: a driver accepts a COD order only if the wallet can take the COD at completion
UPDATE PATH_POINT SET COD = 2000000 WHERE OrderID = 102 AND SeqNo = 1;
CALL _expect_error('driver #6 (wallet -67,200, limit 500,000) cannot take COD 2,000,000',
  'UPDATE `ORDER` SET DriverID = 6, Status = ''ACCEPTED'', AcceptedAt = NOW() WHERE OrderID = 102',
  'C8_Eligibility');

ROLLBACK;
DROP PROCEDURE _expect_error;
