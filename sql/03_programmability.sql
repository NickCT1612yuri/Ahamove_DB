-- =============================================================================
-- 03_programmability.sql — Section 2 procedures, triggers, functions
-- Signatures frozen at Phase 1 sync checkpoint. Bodies filled by track owners.
-- Error style: SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = '[RuleCode] ...';
-- =============================================================================

USE ahamove_a2;

DELIMITER $$

-- -----------------------------------------------------------------------------
-- §2.1 CRUD on `ORDER` — Track A
-- -----------------------------------------------------------------------------

DROP PROCEDURE IF EXISTS sp_Order_Create $$
CREATE PROCEDURE sp_Order_Create(
  IN p_CustomerID INT,
  IN p_CityID CHAR(3),
  IN p_GroupCode VARCHAR(20),
  IN p_PaymentMethod VARCHAR(30),
  IN p_Distance DECIMAL(10,2),
  IN p_Weight DECIMAL(10,2),
  IN p_DropoffCount INT,
  IN p_PromoCode VARCHAR(30),
  IN p_ScheduledAt DATETIME,
  IN p_PickupAddress VARCHAR(255),
  IN p_PickupContactName VARCHAR(100),
  IN p_PickupContactMobile VARCHAR(20),
  IN p_FirstDropAddress VARCHAR(255),
  IN p_FirstDropContactName VARCHAR(100),
  IN p_FirstDropContactMobile VARCHAR(20),
  IN p_FirstDropCOD BIGINT
)
BEGIN
  -- TODO Track A: validate C1/C3/C4/C6/C11/C13; insert ORDER + PATH_POINT (+ txn)
  SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = '[NotImplemented] sp_Order_Create body not yet written (Track A).';
END $$

DROP PROCEDURE IF EXISTS sp_Order_UpdateLifecycle $$
CREATE PROCEDURE sp_Order_UpdateLifecycle(
  IN p_OrderID INT,
  IN p_ActionType VARCHAR(30),
  IN p_ActorAccountID INT,
  IN p_CancelReason VARCHAR(255),
  IN p_RatingStars INT,
  IN p_RatingComment VARCHAR(500)
)
BEGIN
  -- TODO Track A: C6/C7/C9/C12 lifecycle actions
  SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = '[NotImplemented] sp_Order_UpdateLifecycle body not yet written (Track A).';
END $$

DROP PROCEDURE IF EXISTS sp_Order_Delete $$
CREATE PROCEDURE sp_Order_Delete(
  IN p_OrderID INT,
  IN p_RequestingAccountID INT
)
BEGIN
  -- TODO Track A: allow only IDLE/ASSIGNING drafts with no audit trail
  SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = '[NotImplemented] sp_Order_Delete body not yet written (Track A).';
END $$

-- -----------------------------------------------------------------------------
-- §2.2.1 Business constraint (C8) — Track C
-- An assignment starts when an order enters an active status or changes driver.
-- Validate service/weight edits on active orders without requiring the same
-- driver to go back ONLINE in the middle of a trip.

DROP PROCEDURE IF EXISTS _assert_driver_eligibility $$
CREATE PROCEDURE _assert_driver_eligibility(
  IN p_DriverID INT,
  IN p_OldOrderID INT,
  IN p_OrderID INT,
  IN p_Weight DECIMAL(10,2),
  IN p_CityID CHAR(3),
  IN p_GroupCode VARCHAR(20),
  IN p_NewAssignment BOOLEAN
)
READS SQL DATA
BEGIN
  DECLARE v_account_status, v_account_type, v_work_status VARCHAR(20);
  DECLARE v_verified_by, v_driver_owner INT;
  DECLARE v_other_order INT;
  DECLARE v_plate VARCHAR(20);
  DECLARE v_owner_type VARCHAR(20);
  DECLARE v_vehicle_owner INT;
  DECLARE v_vehicle_type, v_required_type VARCHAR(30);
  DECLARE v_capacity DECIMAL(10,2);
  DECLARE v_doc_type VARCHAR(30);
  DECLARE v_doc_expiry DATE;
  DECLARE v_prefix, v_message VARCHAR(128);

  IF p_DriverID IS NULL THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = '[C8_Eligibility] An active order requires a driver.';
  END IF;
  SET v_prefix = CONCAT('[C8_Eligibility] Driver #', p_DriverID, ', Order #', p_OrderID, ': ');

  SELECT a.AccountStatus, a.AccountType, d.WorkStatus, d.VerifiedBy, d.OwnerID
    INTO v_account_status, v_account_type, v_work_status, v_verified_by, v_driver_owner
    FROM DRIVER d JOIN ACCOUNT a ON a.AccountID = d.AccountID
   WHERE d.AccountID = p_DriverID
   FOR UPDATE OF d;

  IF v_account_type IS NULL OR v_account_type <> 'DRIVER' THEN
    SET v_message = CONCAT(v_prefix, 'driver account not found.');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_message;
  END IF;
  IF v_account_status <> 'ACTIVE' THEN
    SET v_message = CONCAT(v_prefix, 'account must be ACTIVE.');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_message;
  END IF;
  IF v_verified_by IS NULL THEN
    SET v_message = CONCAT(v_prefix, 'driver is not verified.');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_message;
  END IF;

  SELECT MIN(OrderID) INTO v_other_order
    FROM `ORDER`
   WHERE DriverID = p_DriverID AND Status IN ('ACCEPTED', 'IN_PROCESS')
     AND (p_OldOrderID IS NULL OR OrderID <> p_OldOrderID)
   FOR SHARE;
  IF v_other_order IS NOT NULL THEN
    SET v_message = CONCAT(v_prefix, 'already has active order #', v_other_order, '.');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_message;
  END IF;
  IF p_NewAssignment AND v_work_status <> 'ONLINE' THEN
    SET v_message = CONCAT(v_prefix, 'driver must be ONLINE to accept.');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_message;
  END IF;

  SELECT v.PlateNumber, v.OwnerID, ow.OwnerType, v.VehicleType, v.LoadCapacity,
         s.RequiredVehicleType
    INTO v_plate, v_vehicle_owner, v_owner_type, v_vehicle_type, v_capacity, v_required_type
    FROM OPERATION o
    JOIN VEHICLE v ON v.PlateNumber = o.PlateNumber
    JOIN OWNER ow ON ow.OwnerID = v.OwnerID
    JOIN SERVICE s ON s.CityID = o.CityID AND s.GroupCode = o.GroupCode
   WHERE o.DriverID = p_DriverID AND o.CityID = p_CityID
     AND o.GroupCode = p_GroupCode AND o.OpStatus = 'ACTIVE'
   FOR SHARE;
  IF v_plate IS NULL THEN
    SET v_message = CONCAT(v_prefix, 'no ACTIVE operation for ', p_CityID, '/', p_GroupCode, '.');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_message;
  END IF;
  IF v_owner_type = 'DRIVER' AND NOT (v_vehicle_owner <=> v_driver_owner) THEN
    SET v_message = CONCAT(v_prefix, 'vehicle belongs to another driver.');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_message;
  END IF;
  IF v_vehicle_type <> v_required_type THEN
    SET v_message = CONCAT(v_prefix, 'vehicle type ', v_vehicle_type, ' must be ', v_required_type, '.');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_message;
  END IF;
  IF v_capacity < p_Weight THEN
    SET v_message = CONCAT(v_prefix, 'capacity ', v_capacity, ' kg is below ', p_Weight, ' kg.');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_message;
  END IF;

  SELECT DocType, ExpiryDate INTO v_doc_type, v_doc_expiry
    FROM VEHICLE_DOC
   WHERE PlateNumber = v_plate AND ExpiryDate < CURRENT_DATE()
   ORDER BY ExpiryDate, DocType
   LIMIT 1 FOR SHARE;
  IF v_doc_expiry IS NOT NULL THEN
    SET v_message = CONCAT(v_prefix, v_plate, ' ', v_doc_type, ' expired on ', v_doc_expiry, '.');
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_message;
  END IF;
END $$

DROP TRIGGER IF EXISTS trg_Order_BeforeInsert_DriverEligibility $$
CREATE TRIGGER trg_Order_BeforeInsert_DriverEligibility
BEFORE INSERT ON `ORDER`
FOR EACH ROW
BEGIN
  IF NEW.Status IN ('ACCEPTED', 'IN_PROCESS') THEN
    CALL _assert_driver_eligibility(
      NEW.DriverID, NULL, NEW.OrderID, NEW.Weight, NEW.CityID, NEW.GroupCode, TRUE
    );
  END IF;
END $$

DROP TRIGGER IF EXISTS trg_Order_BeforeUpdate_DriverEligibility $$
CREATE TRIGGER trg_Order_BeforeUpdate_DriverEligibility
BEFORE UPDATE ON `ORDER`
FOR EACH ROW
BEGIN
  DECLARE v_new_assignment BOOLEAN;

  IF NEW.Status IN ('ACCEPTED', 'IN_PROCESS') THEN
    SET v_new_assignment = OLD.Status NOT IN ('ACCEPTED', 'IN_PROCESS')
                           OR NOT (OLD.DriverID <=> NEW.DriverID);
    IF v_new_assignment OR NEW.Weight <> OLD.Weight
       OR NEW.CityID <> OLD.CityID OR NEW.GroupCode <> OLD.GroupCode THEN
      CALL _assert_driver_eligibility(
        NEW.DriverID, OLD.OrderID, NEW.OrderID, NEW.Weight,
        NEW.CityID, NEW.GroupCode, v_new_assignment
      );
    END IF;
  END IF;
END $$

DROP PROCEDURE IF EXISTS _assert_operation_vehicle_owner $$
CREATE PROCEDURE _assert_operation_vehicle_owner(IN p_DriverID INT, IN p_PlateNumber VARCHAR(20))
READS SQL DATA
BEGIN
  IF EXISTS (
    SELECT 1
      FROM VEHICLE v JOIN OWNER ow ON ow.OwnerID = v.OwnerID
      JOIN DRIVER d ON d.AccountID = p_DriverID
     WHERE v.PlateNumber = p_PlateNumber
       AND ow.OwnerType = 'DRIVER' AND NOT (v.OwnerID <=> d.OwnerID)
  ) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = '[C8_Operation] A driver-owned vehicle may only be used by its owner.';
  END IF;
END $$

DROP TRIGGER IF EXISTS trg_Operation_BeforeInsert_VehicleOwner $$
CREATE TRIGGER trg_Operation_BeforeInsert_VehicleOwner
BEFORE INSERT ON OPERATION
FOR EACH ROW
BEGIN
  CALL _assert_operation_vehicle_owner(NEW.DriverID, NEW.PlateNumber);
END $$

DROP TRIGGER IF EXISTS trg_Operation_BeforeUpdate_VehicleChange $$
CREATE TRIGGER trg_Operation_BeforeUpdate_VehicleChange
BEFORE UPDATE ON OPERATION
FOR EACH ROW
BEGIN
  IF NEW.PlateNumber <> OLD.PlateNumber OR NEW.DriverID <> OLD.DriverID
     OR NEW.CityID <> OLD.CityID OR NEW.GroupCode <> OLD.GroupCode THEN
    IF OLD.OpStatus <> 'INACTIVE' OR EXISTS (
      SELECT 1 FROM `ORDER`
      WHERE DriverID = OLD.DriverID AND Status IN ('ACCEPTED', 'IN_PROCESS')
      FOR SHARE
    ) THEN
      SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = '[C8_Operation] Vehicle changes require an INACTIVE operation and no active order.';
    END IF;
    CALL _assert_operation_vehicle_owner(NEW.DriverID, NEW.PlateNumber);
  END IF;
END $$

DROP TRIGGER IF EXISTS trg_Operation_BeforeDelete_ActiveOrder $$
CREATE TRIGGER trg_Operation_BeforeDelete_ActiveOrder
BEFORE DELETE ON OPERATION
FOR EACH ROW
BEGIN
  IF EXISTS (
    SELECT 1 FROM `ORDER`
     WHERE DriverID = OLD.DriverID AND CityID = OLD.CityID AND GroupCode = OLD.GroupCode
       AND Status IN ('ACCEPTED', 'IN_PROCESS')
     FOR SHARE
  ) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = '[C8_Operation] Cannot remove the operation of an active order.';
  END IF;
END $$

-- -----------------------------------------------------------------------------
-- §2.2.2 Derived attribute chain (B then A) — Track B
-- Attribute B: ORDER.RequestFee / TotalFee (C4)
-- Attribute A: CUSTOMER.Balance / DRIVER.Balance from TRANSACTION (C11)
-- -----------------------------------------------------------------------------

-- DROP TRIGGER IF EXISTS trg_OrderReq_SyncFee $$
-- CREATE TRIGGER trg_OrderReq_SyncFee
-- AFTER INSERT ON ORDER_REQUEST
-- FOR EACH ROW
-- BEGIN
--   -- TODO Track B: recompute RequestFee + TotalFee; adjust BALANCE payment txn
-- END $$
-- (also AFTER UPDATE / AFTER DELETE variants as needed)

-- DROP TRIGGER IF EXISTS trg_Txn_AfterChange_SyncBalance $$
-- CREATE TRIGGER trg_Txn_AfterChange_SyncBalance
-- AFTER INSERT ON TRANSACTION
-- FOR EACH ROW
-- BEGIN
--   -- TODO Track B: Balance = SUM(Amount); enforce Balance >= -CreditLimit
-- END $$

-- -----------------------------------------------------------------------------
-- §2.3 Query procedures — Track D / Track E
-- PASTE TRACK_D HERE (replace SearchDetailed stub + add C10 triggers/validate):
--   docs/track-packs/TRACK_D/02_programmability.sql
-- -----------------------------------------------------------------------------

DROP PROCEDURE IF EXISTS sp_Order_SearchDetailed $$
CREATE PROCEDURE sp_Order_SearchDetailed(
  IN p_CityID CHAR(3),
  IN p_Status VARCHAR(20),
  IN p_PaymentMethod VARCHAR(30),
  IN p_CustomerPhoneKeyword VARCHAR(20),
  IN p_FromDate DATE,
  IN p_ToDate DATE,
  IN p_SortBy VARCHAR(20)
)
BEGIN
  -- TODO Track D: multi-table WHERE + ORDER BY for §3.2 UI
  SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = '[NotImplemented] sp_Order_SearchDetailed body not yet written (Track D).';
END $$

DROP PROCEDURE IF EXISTS sp_Service_RevenueAndDriverKPI $$
CREATE PROCEDURE sp_Service_RevenueAndDriverKPI(
  IN p_CityID CHAR(3),
  IN p_StartDate DATE,
  IN p_EndDate DATE,
  IN p_MinCompletedOrders INT,
  IN p_MinGrossRevenue BIGINT
)
BEGIN
  -- TODO Track E: aggregates, GROUP BY, HAVING, WHERE, ORDER BY, joins ≥2
  SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = '[NotImplemented] sp_Service_RevenueAndDriverKPI body not yet written (Track E).';
END $$

-- -----------------------------------------------------------------------------
-- §2.4 Functions (cursor + IF/LOOP + validation) — Track E / Track C
-- -----------------------------------------------------------------------------

DROP FUNCTION IF EXISTS fn_CalculateDriverNetSettlement $$
CREATE FUNCTION fn_CalculateDriverNetSettlement(
  p_DriverID INT,
  p_StartDate DATETIME,
  p_EndDate DATETIME
) RETURNS VARCHAR(255)
DETERMINISTIC
READS SQL DATA
BEGIN
  -- TODO Track E: cursor over COMPLETED orders; commission / earning / COD
  RETURN CONCAT('[NotImplemented] fn_CalculateDriverNetSettlement (Track E) driver=', IFNULL(p_DriverID, 'NULL'));
END $$

DROP FUNCTION IF EXISTS fn_EvaluateFleetCompliance $$
CREATE FUNCTION fn_EvaluateFleetCompliance(
  p_OwnerID INT,
  p_ReferenceDate DATE
) RETURNS VARCHAR(255)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
  DECLARE v_done BOOLEAN DEFAULT FALSE;
  DECLARE v_expiry DATE;
  DECLARE v_days INT;
  DECLARE v_missing INT DEFAULT 0;
  DECLARE v_ok, v_reminder, v_alarm, v_urgent INT DEFAULT 0;
  DECLARE v_score INT;

  DECLARE fleet_docs CURSOR FOR
    SELECT d.ExpiryDate
      FROM VEHICLE v LEFT JOIN VEHICLE_DOC d ON d.PlateNumber = v.PlateNumber
     WHERE v.OwnerID = p_OwnerID;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;

  IF p_OwnerID IS NULL OR p_OwnerID <= 0 OR YEAR(p_ReferenceDate) < 1000
     OR TO_DAYS(p_ReferenceDate) IS NULL THEN
    RETURN '[Fleet_Input] A positive OwnerID and a valid ReferenceDate are required.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM OWNER WHERE OwnerID = p_OwnerID) THEN
    RETURN CONCAT('[Fleet_Input] Owner #', p_OwnerID, ' does not exist.');
  END IF;

  OPEN fleet_docs;
  read_docs: LOOP
    FETCH fleet_docs INTO v_expiry;
    IF v_done THEN
      LEAVE read_docs;
    END IF;
    SET v_days = DATEDIFF(v_expiry, p_ReferenceDate);
    IF v_expiry IS NULL THEN
      SET v_missing = v_missing + 1;
    ELSEIF v_days < 7 THEN
      SET v_urgent = v_urgent + 1;
    ELSEIF v_days <= 14 THEN
      SET v_alarm = v_alarm + 1;
    ELSEIF v_days <= 30 THEN
      SET v_reminder = v_reminder + 1;
    ELSE
      SET v_ok = v_ok + 1;
    END IF;
  END LOOP;
  CLOSE fleet_docs;

  IF v_ok + v_reminder + v_alarm + v_urgent = 0 THEN
    RETURN CONCAT('Owner ', p_OwnerID, ' has no vehicle documents to evaluate | DISPATCH=UNKNOWN');
  END IF;

  SET v_score = GREATEST(0, 100 - 5 * v_reminder - 15 * v_alarm - 25 * v_urgent);
  RETURN CONCAT(
    'Owner ', p_OwnerID, ' score=', v_score,
    ' | OK=', v_ok, ' REMINDER=', v_reminder, ' ALARM=', v_alarm, ' URGENT=', v_urgent,
    IF(v_missing > 0, CONCAT(' | VEHICLES_WITHOUT_DOCS=', v_missing), ''),
    ' | DISPATCH=', CASE WHEN v_urgent > 0 THEN 'BLOCKED'
                         WHEN v_missing > 0 THEN 'UNKNOWN' ELSE 'OK' END
  );
END $$

DELIMITER ;

SELECT '03_programmability.sql loaded' AS notice;
