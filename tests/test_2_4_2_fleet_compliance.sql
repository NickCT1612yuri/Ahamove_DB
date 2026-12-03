USE ahamove_a2;
DELIMITER $$

DROP PROCEDURE IF EXISTS _test_fleet_assert $$
CREATE PROCEDURE _test_fleet_assert(IN p_Pass BOOLEAN, IN p_Name VARCHAR(100))
BEGIN
  DECLARE v_message VARCHAR(128);
  IF NOT (p_Pass <=> TRUE) THEN
    SET v_message = CONCAT('Fleet test failed: ', p_Name);
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_message;
  END IF;
END $$

DROP PROCEDURE IF EXISTS _test_fleet $$
CREATE PROCEDURE _test_fleet()
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;
  START TRANSACTION;

  CALL _test_fleet_assert(fn_EvaluateFleetCompliance(NULL, '2026-11-05') LIKE '[Fleet_Input]%', 'missing owner');
  CALL _test_fleet_assert(fn_EvaluateFleetCompliance(1, NULL) LIKE '[Fleet_Input]%', 'missing date');
  CALL _test_fleet_assert(fn_EvaluateFleetCompliance(0, '2026-11-05') LIKE '[Fleet_Input]%', 'nonpositive owner');
  CALL _test_fleet_assert(fn_EvaluateFleetCompliance(999, '2026-11-05') LIKE '%does not exist.%', 'unknown owner');

  -- Owner 5 has one document expiring on 2026-11-25.
  CALL _test_fleet_assert(fn_EvaluateFleetCompliance(5, '2026-10-25') LIKE '%score=100 | OK=1 %DISPATCH=OK', '31 days');
  CALL _test_fleet_assert(fn_EvaluateFleetCompliance(5, '2026-10-26') LIKE '%score=95%REMINDER=1 %DISPATCH=OK', '30 days');
  CALL _test_fleet_assert(fn_EvaluateFleetCompliance(5, '2026-11-10') LIKE '%score=95%REMINDER=1 %DISPATCH=OK', '15 days');
  CALL _test_fleet_assert(fn_EvaluateFleetCompliance(5, '2026-11-11') LIKE '%score=85%ALARM=1 %DISPATCH=OK', '14 days');
  CALL _test_fleet_assert(fn_EvaluateFleetCompliance(5, '2026-11-18') LIKE '%score=85%ALARM=1 %DISPATCH=OK', '7 days');
  CALL _test_fleet_assert(fn_EvaluateFleetCompliance(5, '2026-11-19') LIKE '%score=75%URGENT=1 | DISPATCH=BLOCKED', '6 days');
  CALL _test_fleet_assert(fn_EvaluateFleetCompliance(5, '2026-11-25') LIKE '%score=75%URGENT=1 | DISPATCH=BLOCKED', 'expires today');
  CALL _test_fleet_assert(fn_EvaluateFleetCompliance(5, '2026-11-26') LIKE '%score=75%URGENT=1 | DISPATCH=BLOCKED', 'expired');

  CALL _test_fleet_assert(
    fn_EvaluateFleetCompliance(1, '2026-11-05') = 'Owner 1 score=100 | OK=2 REMINDER=0 ALARM=0 URGENT=0 | DISPATCH=OK'
    AND fn_EvaluateFleetCompliance(4, '2026-11-05') = 'Owner 4 score=75 | OK=1 REMINDER=0 ALARM=0 URGENT=1 | DISPATCH=BLOCKED',
    'demo owners'
  );

  INSERT INTO OWNER (OwnerID, OwnerType) VALUES (900, 'PARTNER');
  CALL _test_fleet_assert(fn_EvaluateFleetCompliance(900, '2026-11-05') LIKE '%DISPATCH=UNKNOWN', 'empty fleet');
  INSERT INTO VEHICLE (PlateNumber, ChassisNo, VehicleType, LoadCapacity, OwnerID) VALUES
  ('TEST-C-1', 'TEST-C-CH1', 'BIKE', 30, 900),
  ('TEST-C-2', 'TEST-C-CH2', 'BIKE', 30, 900),
  ('TEST-C-3', 'TEST-C-CH3', 'BIKE', 30, 900);
  CALL _test_fleet_assert(fn_EvaluateFleetCompliance(900, '2026-11-05') LIKE '%DISPATCH=UNKNOWN', 'no docs');
  INSERT INTO VEHICLE_DOC (PlateNumber, DocType, DocNumber, IssueDate, ExpiryDate) VALUES
  ('TEST-C-1', 'REGISTRATION', 'TEST-1', '2025-01-01', '2026-11-01'),
  ('TEST-C-1', 'INSPECTION', 'TEST-2', '2025-01-01', '2026-11-01'),
  ('TEST-C-1', 'INSURANCE', 'TEST-3', '2025-01-01', '2026-11-01'),
  ('TEST-C-1', 'TRANSPORT_BADGE', 'TEST-4', '2025-01-01', '2026-11-01'),
  ('TEST-C-2', 'INSURANCE', 'TEST-5', '2025-01-01', '2026-11-01');
  CALL _test_fleet_assert(
    fn_EvaluateFleetCompliance(900, '2026-11-05') LIKE '%score=0%URGENT=5 | VEHICLES_WITHOUT_DOCS=1 | DISPATCH=BLOCKED',
    'multiple vehicles, missing docs and score floor'
  );
  UPDATE VEHICLE_DOC SET ExpiryDate = '2027-01-01' WHERE PlateNumber IN ('TEST-C-1', 'TEST-C-2');
  CALL _test_fleet_assert(
    fn_EvaluateFleetCompliance(900, '2026-11-05') LIKE '%OK=5%VEHICLES_WITHOUT_DOCS=1 | DISPATCH=UNKNOWN',
    'document renewal leaves partial fleet result'
  );

  ROLLBACK;
  SELECT 'PASS: fleet validation, C9 boundaries and readiness scores' AS result;
END $$
DELIMITER ;

CALL _test_fleet();
DROP PROCEDURE _test_fleet;
DROP PROCEDURE _test_fleet_assert;
