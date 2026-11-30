USE ahamove_a2;
DELIMITER $$

DROP PROCEDURE IF EXISTS _test_c8_assert $$
CREATE PROCEDURE _test_c8_assert(IN p_Pass BOOLEAN, IN p_Name VARCHAR(100))
BEGIN
  DECLARE v_message VARCHAR(128);
  IF NOT (p_Pass <=> TRUE) THEN
    SET v_message = CONCAT('C8 test failed: ', p_Name);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_message;
  END IF;
END $$

DROP PROCEDURE IF EXISTS _test_c8_assign_rejected $$
CREATE PROCEDURE _test_c8_assign_rejected(
  IN p_Driver INT, IN p_Weight DECIMAL(10,2), IN p_Service VARCHAR(20),
  IN p_Expected VARCHAR(80)
)
BEGIN
  DECLARE v_message VARCHAR(128) DEFAULT '';
  BEGIN
    DECLARE CONTINUE HANDLER FOR SQLSTATE '45000'
      GET DIAGNOSTICS CONDITION 1 v_message = MESSAGE_TEXT;
    UPDATE `ORDER`
       SET DriverID = p_Driver, Status = 'ACCEPTED', AcceptedAt = NOW(),
           Weight = p_Weight, GroupCode = p_Service
     WHERE OrderID = 102;
  END;
  CALL _test_c8_assert(
    v_message LIKE '[C8_Eligibility]%' AND LOCATE(p_Expected, v_message) > 0,
    p_Expected
  );
  CALL _test_c8_assert(
    EXISTS (SELECT 1 FROM `ORDER` WHERE OrderID = 102 AND Status = 'ASSIGNING'
            AND DriverID IS NULL AND AcceptedAt IS NULL AND Weight = 5 AND GroupCode = 'BIKE'),
    'rejected assignment leaves the order unchanged'
  );
END $$

DROP PROCEDURE IF EXISTS _test_c8 $$
CREATE PROCEDURE _test_c8()
BEGIN
  DECLARE v_message VARCHAR(128);
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;
  -- The shared Track A fixture can start with driver 6 on order 104.
  -- Close that trip for this test transaction and restore it at rollback.
  UPDATE `ORDER` SET Status = 'COMPLETED', CompletedAt = NOW()
   WHERE OrderID = 104 AND DriverID = 6 AND Status = 'IN_PROCESS';
  UPDATE DRIVER SET WorkStatus = 'ONLINE' WHERE AccountID = 6;

  CALL _test_c8_assert(
    (SELECT COUNT(*) FROM OWNER) >= 5 AND (SELECT COUNT(*) FROM DRIVER) >= 5
    AND (SELECT COUNT(*) FROM VEHICLE) >= 5 AND (SELECT COUNT(*) FROM VEHICLE_DOC) >= 5
    AND (SELECT COUNT(*) FROM OPERATION) >= 5, 'at least five seed rows per Track C table'
  );

  CALL _test_c8_assign_rejected(NULL, 5, 'BIKE', 'requires a driver');
  CALL _test_c8_assign_rejected(999, 5, 'BIKE', 'driver account not found');
  CALL _test_c8_assign_rejected(8, 5, 'BIKE', 'not verified');
  CALL _test_c8_assign_rejected(9, 5, 'BIKE', 'INSURANCE expired on 2026-11-03');
  CALL _test_c8_assign_rejected(6, 5, 'EXPRESS', 'no ACTIVE operation');
  CALL _test_c8_assign_rejected(6, 30.01, 'BIKE', 'capacity');

  UPDATE ACCOUNT SET AccountStatus = 'SUSPENDED' WHERE AccountID = 6;
  CALL _test_c8_assign_rejected(6, 5, 'BIKE', 'account must be ACTIVE');
  UPDATE ACCOUNT SET AccountStatus = 'ACTIVE' WHERE AccountID = 6;

  UPDATE DRIVER SET WorkStatus = 'BUSY' WHERE AccountID = 6;
  CALL _test_c8_assign_rejected(6, 5, 'BIKE', 'must be ONLINE');
  UPDATE DRIVER SET WorkStatus = 'OFFLINE' WHERE AccountID = 6;
  CALL _test_c8_assign_rejected(6, 5, 'BIKE', 'must be ONLINE');
  UPDATE DRIVER SET WorkStatus = 'ONLINE' WHERE AccountID = 6;

  UPDATE SERVICE SET RequiredVehicleType = 'VAN' WHERE CityID = 'SGN' AND GroupCode = 'BIKE';
  CALL _test_c8_assign_rejected(6, 5, 'BIKE', 'vehicle type BIKE must be VAN');
  UPDATE SERVICE SET RequiredVehicleType = 'BIKE' WHERE CityID = 'SGN' AND GroupCode = 'BIKE';

  SET v_message = '';
  BEGIN
    DECLARE CONTINUE HANDLER FOR SQLSTATE '45000'
      GET DIAGNOSTICS CONDITION 1 v_message = MESSAGE_TEXT;
    INSERT INTO `ORDER` (
      OrderID, Status, CreatedAt, PaymentMethod, Distance, Weight,
      DistanceFee, StopFee, CustomerID, CityID, GroupCode, DriverID, AcceptedAt
    ) VALUES (9100, 'ACCEPTED', NOW(), 'CASH', 4, 5, 35000, 0, 3, 'SGN', 'BIKE', 9, NOW());
  END;
  CALL _test_c8_assert(
    v_message LIKE '[C8_Eligibility]%INSURANCE expired%' AND
    NOT EXISTS (SELECT 1 FROM `ORDER` WHERE OrderID = 9100), 'expired INSERT rejected'
  );

  -- Valid on the expiry date, including exact vehicle capacity.
  UPDATE VEHICLE_DOC SET ExpiryDate = CURRENT_DATE() WHERE PlateNumber = '59-X1 111.11';
  INSERT INTO `ORDER` (
    OrderID, Status, CreatedAt, PaymentMethod, Distance, Weight,
    DistanceFee, StopFee, CustomerID, CityID, GroupCode, DriverID, AcceptedAt
  ) VALUES (9100, 'ACCEPTED', NOW(), 'CASH', 4, 30, 35000, 0, 3, 'SGN', 'BIKE', 6, NOW());
  CALL _test_c8_assign_rejected(6, 5, 'BIKE', 'already has active order #9100');

  UPDATE DRIVER SET WorkStatus = 'BUSY' WHERE AccountID = 6;
  UPDATE `ORDER` SET Weight = 29, Status = 'IN_PROCESS', StartedAt = NOW() WHERE OrderID = 9100;
  CALL _test_c8_assert(
    EXISTS (SELECT 1 FROM `ORDER` WHERE OrderID = 9100 AND Status = 'IN_PROCESS' AND Weight = 29),
    'same-driver edits and trip start work while BUSY'
  );

  SET v_message = '';
  BEGIN
    DECLARE CONTINUE HANDLER FOR SQLSTATE '45000'
      GET DIAGNOSTICS CONDITION 1 v_message = MESSAGE_TEXT;
    UPDATE OPERATION SET PlateNumber = '51A-123.45'
     WHERE DriverID = 6 AND CityID = 'SGN' AND GroupCode = 'EXPRESS';
  END;
  CALL _test_c8_assert(v_message LIKE '[C8_Operation]%no active order%', 'cannot switch vehicle while on a trip');

  SET v_message = '';
  BEGIN
    DECLARE CONTINUE HANDLER FOR SQLSTATE '45000'
      GET DIAGNOSTICS CONDITION 1 v_message = MESSAGE_TEXT;
    DELETE FROM OPERATION WHERE DriverID = 6 AND CityID = 'SGN' AND GroupCode = 'BIKE';
  END;
  CALL _test_c8_assert(v_message LIKE '[C8_Operation]%active order%', 'cannot remove in-use operation');

  UPDATE `ORDER` SET Status = 'COMPLETED', CompletedAt = NOW() WHERE OrderID = 9100;
  UPDATE DRIVER SET WorkStatus = 'ONLINE' WHERE AccountID = 6;

  SET v_message = '';
  BEGIN
    DECLARE CONTINUE HANDLER FOR SQLSTATE '45000'
      GET DIAGNOSTICS CONDITION 1 v_message = MESSAGE_TEXT;
    UPDATE OPERATION SET PlateNumber = '51A-123.45'
     WHERE DriverID = 6 AND CityID = 'SGN' AND GroupCode = 'BIKE';
  END;
  CALL _test_c8_assert(v_message LIKE '[C8_Operation]%INACTIVE%', 'cannot change an active operation');

  SET v_message = '';
  BEGIN
    DECLARE CONTINUE HANDLER FOR SQLSTATE '45000'
      GET DIAGNOSTICS CONDITION 1 v_message = MESSAGE_TEXT;
    INSERT INTO OPERATION (DriverID, CityID, GroupCode, PlateNumber, ActivatedAt, OpStatus)
    VALUES (10, 'SGN', 'BIKE', '59-X1 111.11', NOW(), 'INACTIVE');
  END;
  CALL _test_c8_assert(v_message LIKE '[C8_Operation]%owner%', 'cannot register another driver''s vehicle');

  UPDATE OPERATION SET PlateNumber = '51A-123.45'
   WHERE DriverID = 6 AND CityID = 'SGN' AND GroupCode = 'EXPRESS';
  CALL _test_c8_assert(
    EXISTS (SELECT 1 FROM OPERATION WHERE DriverID = 6 AND CityID = 'SGN'
            AND GroupCode = 'EXPRESS' AND PlateNumber = '51A-123.45'),
    'inactive operation can switch to a partner vehicle after completion'
  );

  UPDATE `ORDER` SET DriverID = 6, Status = 'ACCEPTED', AcceptedAt = NOW() WHERE OrderID = 102;
  CALL _test_c8_assert(
    EXISTS (SELECT 1 FROM `ORDER` WHERE OrderID = 102 AND Status = 'ACCEPTED' AND DriverID = 6),
    'driver 6 accepts demo order'
  );

  ROLLBACK;
  SELECT 'PASS: C8 eligibility, operation guards and seed counts' AS result;
END $$
DELIMITER ;

-- Stabilize the acceptance date against the fixed demo insurance expiry.
SET timestamp = UNIX_TIMESTAMP('2026-11-26 12:00:00');
CALL _test_c8();
SET timestamp = DEFAULT;
DROP PROCEDURE _test_c8;
DROP PROCEDURE _test_c8_assign_rejected;
DROP PROCEDURE _test_c8_assert;
