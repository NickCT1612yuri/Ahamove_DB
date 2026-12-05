-- =============================================================================
-- 03_programmability.sql — Section 2: procedures, triggers, functions
--
--   §2.1    sp_Order_Create / sp_Order_UpdateDetails / sp_Order_UpdateLifecycle
--           / sp_Order_Delete                         (CRUD on `ORDER`)
--   §2.2.1  trg_Order_*_DriverEligibility              (business rule C8)
--   §2.2.2  ORDER_REQUEST → RequestFee/TotalFee (B) → TRANSACTION → Balance (A)
--   §2.3    sp_Order_SearchDetailed, sp_Service_RevenueAndDriverKPI
--   §2.4    fn_CalculateDriverNetSettlement, fn_EvaluateFleetCompliance
--   §1.1    A1 rules across tables: C10 partner hierarchy, disjoint ACCOUNT
--           subclasses, C12 owners/verifier, C11 ledger owner, C5 catalogue,
--           C6/C7 order life cycle, path points and proof photos
--   Extra   _geocode + fn_EstimateRouteKm (route distance), sp_Wallet_TopUp,
--           sp_Driver_SetWorkStatus (My account screen)
--
-- Error style: SIGNAL SQLSTATE '45000' with '[RuleCode] specific explanation'.
-- Helpers prefixed with "_" are support objects, not graded items.
-- =============================================================================

USE ahamove_a2;

DELIMITER $$

-- -----------------------------------------------------------------------------
-- Shared helpers
-- -----------------------------------------------------------------------------

-- Raise a business error with a dynamic message (MESSAGE_TEXT holds 128 chars).
DROP PROCEDURE IF EXISTS _raise $$
CREATE PROCEDURE _raise(IN p_Message VARCHAR(512))
BEGIN
  DECLARE v_text VARCHAR(128) DEFAULT LEFT(p_Message, 128);
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_text;
END $$

-- C13: the discount of a promotion on a fee, capped by MaxDiscount and the fee.
DROP FUNCTION IF EXISTS _promo_discount $$
CREATE FUNCTION _promo_discount(p_PromoCode VARCHAR(30), p_Fee BIGINT) RETURNS BIGINT
NOT DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_type VARCHAR(20);
  DECLARE v_value DECIMAL(12,2);
  DECLARE v_max BIGINT;

  IF p_PromoCode IS NULL THEN
    RETURN 0;
  END IF;
  SELECT DiscountType, DiscountValue, MaxDiscount INTO v_type, v_value, v_max
    FROM PROMOTION WHERE PromoCode = p_PromoCode;
  RETURN LEAST(IF(v_type = 'FIXED', ROUND(v_value), ROUND(p_Fee * v_value / 100)), v_max, p_Fee);
END $$

-- C13: the code exists and the order's CreatedAt lies in its validity window.
DROP PROCEDURE IF EXISTS _assert_promo $$
CREATE PROCEDURE _assert_promo(IN p_PromoCode VARCHAR(30), IN p_At DATETIME)
BEGIN
  DECLARE v_from, v_to DATETIME;

  IF p_PromoCode IS NOT NULL THEN
    SELECT ValidFrom, ValidTo INTO v_from, v_to FROM PROMOTION WHERE PromoCode = p_PromoCode;
    IF v_from IS NULL THEN
      CALL _raise(CONCAT('[C13_Promo] Promotion code ', p_PromoCode, ' does not exist.'));
    END IF;
    IF p_At NOT BETWEEN v_from AND v_to THEN
      CALL _raise(CONCAT('[C13_Promo] Promotion ', p_PromoCode, ' is only valid from ',
                         DATE(v_from), ' to ', DATE(v_to), '.'));
    END IF;
  END IF;
END $$

-- C3: Balance + CreditLimit (+ what this order already paid) must cover the fee.
DROP PROCEDURE IF EXISTS _assert_wallet $$
CREATE PROCEDURE _assert_wallet(IN p_CustomerID INT, IN p_Fee BIGINT, IN p_AlreadyPaid BIGINT)
BEGIN
  DECLARE v_available BIGINT;

  SELECT Balance + CreditLimit + p_AlreadyPaid INTO v_available
    FROM CUSTOMER WHERE AccountID = p_CustomerID;
  IF v_available < p_Fee THEN
    CALL _raise(CONCAT('[C3_Wallet] Customer #', p_CustomerID, ' can spend ', FORMAT(v_available, 0),
                       ' VND but the order costs ', FORMAT(p_Fee, 0), ' VND. Top up or pay by CASH.'));
  END IF;
END $$

-- Contact of a path point: address and name required, Vietnamese mobile format.
DROP PROCEDURE IF EXISTS _assert_contact $$
CREATE PROCEDURE _assert_contact(IN p_Label VARCHAR(30), IN p_Address VARCHAR(255),
                                 IN p_Name VARCHAR(100), IN p_Mobile VARCHAR(20))
BEGIN
  IF TRIM(IFNULL(p_Address, '')) = '' THEN
    CALL _raise(CONCAT('[C1_Route] ', p_Label, ': address is required.'));
  END IF;
  IF TRIM(IFNULL(p_Name, '')) = '' THEN
    CALL _raise(CONCAT('[C1_Route] ', p_Label, ': contact name is required.'));
  END IF;
  IF NOT IFNULL(p_Mobile, '') REGEXP '^0[0-9]{9}$' THEN
    CALL _raise(CONCAT('[C1_Route] ', p_Label, ': mobile "', IFNULL(p_Mobile, ''),
                       '" must be 10 digits starting with 0.'));
  END IF;
END $$

-- -----------------------------------------------------------------------------
-- Simulated geocoder (the real app would call a map API). An address already
-- delivered to in the same city reuses its stored coordinates; any other text
-- gets a fixed pseudo position near the city centre derived from CRC32 of the
-- address (about ±9 km), so the same address always lands on the same point.
-- Returns POINT(longitude, latitude), or NULL for an unknown city / empty text.
-- Owner: A Võ Minh Trí
-- -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS _geocode $$
CREATE FUNCTION _geocode(p_CityID CHAR(3), p_Address VARCHAR(255)) RETURNS POINT
NOT DETERMINISTIC
READS SQL DATA
BEGIN
  DECLARE v_address VARCHAR(255) DEFAULT LOWER(TRIM(p_Address));
  DECLARE v_lat, v_lng DECIMAL(10,7);

  IF v_address IS NULL OR v_address = '' THEN
    RETURN NULL;
  END IF;

  SELECT p.Lat, p.Lng INTO v_lat, v_lng
    FROM PATH_POINT p JOIN `ORDER` o ON o.OrderID = p.OrderID
   WHERE o.CityID = p_CityID AND p.Address = TRIM(p_Address) AND p.Lat <> 0
   ORDER BY p.OrderID DESC LIMIT 1;
  IF v_lat IS NOT NULL THEN
    RETURN POINT(v_lng, v_lat);
  END IF;

  SELECT c.Lat, c.Lng INTO v_lat, v_lng
    FROM (SELECT 'SGN' AS CityID, 10.7769 AS Lat, 106.7009 AS Lng
          UNION ALL SELECT 'HAN', 21.0285, 105.8542
          UNION ALL SELECT 'DAD', 16.0544, 108.2022
          UNION ALL SELECT 'HPH', 20.8449, 106.6881
          UNION ALL SELECT 'CTO', 10.0452, 105.7469) AS c
   WHERE c.CityID = p_CityID;
  IF v_lat IS NULL THEN
    RETURN NULL;
  END IF;

  RETURN POINT(v_lng + (CAST(CRC32(CONCAT('lng|', v_address)) % 20001 AS SIGNED) - 10000) / 10000 * 0.08,
               v_lat + (CAST(CRC32(CONCAT('lat|', v_address)) % 20001 AS SIGNED) - 10000) / 10000 * 0.08);
END $$

-- -----------------------------------------------------------------------------
-- Route length for a quote (C4): pick-up → drop-off 1 → drop-off 2 ..., each leg
-- the straight-line distance between the geocoded points times a road factor of
-- 1.3, rounded to 0.1 km, at least 0.5 km. p_Dropoffs is the JSON array of
-- sp_Order_Create. NULL when an address cannot be placed.
-- -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS fn_EstimateRouteKm $$
CREATE FUNCTION fn_EstimateRouteKm(p_CityID CHAR(3), p_PickupAddress VARCHAR(255), p_Dropoffs JSON)
RETURNS DECIMAL(10,2)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
  DECLARE v_i INT DEFAULT 0;
  DECLARE v_prev, v_next POINT;
  DECLARE v_meters DOUBLE DEFAULT 0;

  IF p_Dropoffs IS NULL OR JSON_TYPE(p_Dropoffs) <> 'ARRAY' OR JSON_LENGTH(p_Dropoffs) = 0 THEN
    RETURN NULL;
  END IF;
  SET v_prev = _geocode(p_CityID, p_PickupAddress);
  IF v_prev IS NULL THEN
    RETURN NULL;
  END IF;

  WHILE v_i < JSON_LENGTH(p_Dropoffs) DO
    SET v_next = _geocode(p_CityID, JSON_UNQUOTE(JSON_EXTRACT(p_Dropoffs, CONCAT('$[', v_i, '].address'))));
    IF v_next IS NULL THEN
      RETURN NULL;
    END IF;
    SET v_meters = v_meters + ST_Distance_Sphere(v_prev, v_next);
    SET v_prev = v_next;
    SET v_i = v_i + 1;
  END WHILE;

  RETURN GREATEST(0.5, ROUND(v_meters / 1000 * 1.3, 1));
END $$

-- =============================================================================
-- §2.1 CRUD on `ORDER`
-- Owner: A Võ Minh Trí
-- =============================================================================

-- -----------------------------------------------------------------------------
-- INSERT. Validates C1 (route), C2 (COD), C3 (payment, wallet), C4 (fee),
-- C6 (schedule) and C13 (promotion), then writes ORDER + PATH_POINT rows and,
-- for BALANCE, the payment transaction (its trigger updates the wallet).
-- p_Dropoffs is a JSON array: [{"address","name","mobile","cod"}, ...]
-- p_Distance NULL = estimate it from the addresses (fn_EstimateRouteKm).
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_Order_Create $$
CREATE PROCEDURE sp_Order_Create(
  IN p_CustomerID          INT,
  IN p_CityID              CHAR(3),
  IN p_GroupCode           VARCHAR(20),
  IN p_PaymentMethod       VARCHAR(30),
  IN p_Distance            DECIMAL(10,2),
  IN p_Weight              DECIMAL(10,2),
  IN p_PromoCode           VARCHAR(30),
  IN p_ScheduledAt         DATETIME,
  IN p_PickupAddress       VARCHAR(255),
  IN p_PickupContactName   VARCHAR(100),
  IN p_PickupContactMobile VARCHAR(20),
  IN p_Dropoffs            JSON
)
BEGIN
  DECLARE v_now DATETIME DEFAULT NOW();
  DECLARE v_promo VARCHAR(30) DEFAULT NULLIF(TRIM(p_PromoCode), '');
  DECLARE v_max_stops, v_drops, v_bad_seq, v_order_id INT;
  DECLARE v_bad_reason VARCHAR(60);
  DECLARE v_max_cod, v_cod_total, v_base, v_per_km, v_stop_unit BIGINT;
  DECLARE v_distance_fee, v_stop_fee, v_discount, v_total BIGINT;
  DECLARE v_distance DECIMAL(10,2);
  DECLARE v_pickup POINT;
  DECLARE v_status VARCHAR(20);

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    DROP TEMPORARY TABLE IF EXISTS tmp_dropoff;
    RESIGNAL;
  END;

  -- Header -------------------------------------------------------------------
  IF NOT EXISTS (SELECT 1 FROM CUSTOMER c JOIN ACCOUNT a ON a.AccountID = c.AccountID
                  WHERE c.AccountID = p_CustomerID AND a.AccountStatus = 'ACTIVE') THEN
    CALL _raise(CONCAT('[Order_Input] Customer #', IFNULL(p_CustomerID, 'NULL'),
                       ' does not exist or is not ACTIVE.'));
  END IF;

  SELECT MaxStops, MaxCOD, BaseFee, PerKmFee, StopFee
    INTO v_max_stops, v_max_cod, v_base, v_per_km, v_stop_unit
    FROM SERVICE WHERE CityID = p_CityID AND GroupCode = p_GroupCode;
  IF v_max_stops IS NULL THEN
    CALL _raise(CONCAT('[Order_Input] Service ', IFNULL(p_CityID, '?'), '/', IFNULL(p_GroupCode, '?'),
                       ' does not exist.'));
  END IF;

  IF IFNULL(p_PaymentMethod, '') NOT IN ('CASH', 'CASH_BY_RECIPIENT', 'BALANCE') THEN
    CALL _raise('[C3_Payment] Payment method must be CASH, CASH_BY_RECIPIENT or BALANCE.');
  END IF;
  IF p_Distance <= 0 THEN
    CALL _raise('[C4_Fee] Distance must be greater than 0 km.');
  END IF;
  IF p_Weight IS NULL OR p_Weight <= 0 THEN
    CALL _raise('[Order_Input] Weight must be greater than 0 kg.');
  END IF;
  IF p_ScheduledAt IS NOT NULL AND p_ScheduledAt < v_now + INTERVAL 15 MINUTE THEN
    CALL _raise('[C6_Schedule] A scheduled pick-up must be at least 15 minutes from now.');
  END IF;
  CALL _assert_promo(v_promo, v_now);
  CALL _assert_contact('Pick-up', p_PickupAddress, p_PickupContactName, p_PickupContactMobile);

  -- Drop-offs (C1, C2, C3) -----------------------------------------------------
  IF p_Dropoffs IS NULL OR JSON_TYPE(p_Dropoffs) <> 'ARRAY' THEN
    CALL _raise('[C1_Route] Drop-offs must be given as a JSON array.');
  END IF;
  SET v_drops = JSON_LENGTH(p_Dropoffs);
  IF v_drops < 1 OR v_drops > v_max_stops THEN
    CALL _raise(CONCAT('[C1_Route] Service ', p_CityID, '/', p_GroupCode, ' allows 1 to ', v_max_stops,
                       ' drop-offs; got ', v_drops, '.'));
  END IF;
  IF p_PaymentMethod = 'CASH_BY_RECIPIENT' AND v_drops <> 1 THEN
    CALL _raise('[C3_Payment] CASH_BY_RECIPIENT is only allowed for exactly one drop-off.');
  END IF;

  DROP TEMPORARY TABLE IF EXISTS tmp_dropoff;
  CREATE TEMPORARY TABLE tmp_dropoff AS
    SELECT * FROM JSON_TABLE(p_Dropoffs, '$[*]' COLUMNS (
      SeqNo         FOR ORDINALITY,
      Address       VARCHAR(255) PATH '$.address',
      ContactName   VARCHAR(100) PATH '$.name',
      ContactMobile VARCHAR(20)  PATH '$.mobile',
      COD           BIGINT       PATH '$.cod' DEFAULT '0' ON EMPTY
    )) AS j;
  ALTER TABLE tmp_dropoff ADD Lat DECIMAL(10,7) NULL, ADD Lng DECIMAL(10,7) NULL;

  SELECT SeqNo,
         CASE WHEN TRIM(IFNULL(Address, '')) = '' THEN 'address is required'
              WHEN TRIM(IFNULL(ContactName, '')) = '' THEN 'contact name is required'
              WHEN NOT IFNULL(ContactMobile, '') REGEXP '^0[0-9]{9}$'
                THEN 'mobile must be 10 digits starting with 0'
              ELSE 'COD must be a whole number >= 0' END
    INTO v_bad_seq, v_bad_reason
    FROM tmp_dropoff
   WHERE TRIM(IFNULL(Address, '')) = '' OR TRIM(IFNULL(ContactName, '')) = ''
      OR NOT IFNULL(ContactMobile, '') REGEXP '^0[0-9]{9}$' OR IFNULL(COD, -1) < 0
   ORDER BY SeqNo LIMIT 1;
  IF v_bad_seq IS NOT NULL THEN
    CALL _raise(CONCAT('[C1_Route] Drop-off #', v_bad_seq, ': ', v_bad_reason, '.'));
  END IF;

  SELECT SUM(COD) INTO v_cod_total FROM tmp_dropoff;
  IF v_cod_total > v_max_cod THEN
    CALL _raise(CONCAT('[C2_COD] Total COD ', FORMAT(v_cod_total, 0), ' VND exceeds the service limit of ',
                       FORMAT(v_max_cod, 0), ' VND.'));
  END IF;

  -- Route: geocode every point; distance given or estimated (C4) --------------
  SET v_pickup = _geocode(p_CityID, p_PickupAddress);
  UPDATE tmp_dropoff
     SET Lat = ST_Y(_geocode(p_CityID, Address)), Lng = ST_X(_geocode(p_CityID, Address));
  SET v_distance = IFNULL(p_Distance, fn_EstimateRouteKm(p_CityID, p_PickupAddress, p_Dropoffs));
  IF v_distance IS NULL THEN
    CALL _raise('[C4_Fee] The route distance could not be estimated; enter it in km.');
  END IF;

  -- Fee snapshot (C4, C13) and wallet check (C3) -------------------------------
  SET v_distance_fee = ROUND(v_base + v_per_km * v_distance);
  SET v_stop_fee     = v_stop_unit * (v_drops - 1);
  SET v_discount     = _promo_discount(v_promo, v_distance_fee + v_stop_fee);
  SET v_total        = v_distance_fee + v_stop_fee - v_discount;
  IF p_PaymentMethod = 'BALANCE' THEN
    CALL _assert_wallet(p_CustomerID, v_total, 0);
  END IF;
  SET v_status = IF(p_ScheduledAt IS NULL, 'ASSIGNING', 'IDLE');

  -- Write ----------------------------------------------------------------------
  START TRANSACTION;

  INSERT INTO `ORDER` (Status, CreatedAt, PaymentMethod, Distance, Weight,
                       DistanceFee, StopFee, RequestFee, Discount, TotalFee,
                       CustomerID, CityID, GroupCode, PromoCode, ScheduledAt)
  VALUES (v_status, v_now, p_PaymentMethod, v_distance, p_Weight,
          v_distance_fee, v_stop_fee, 0, v_discount, v_total,
          p_CustomerID, p_CityID, p_GroupCode, v_promo, p_ScheduledAt);
  SET v_order_id = LAST_INSERT_ID();

  INSERT INTO PATH_POINT (OrderID, SeqNo, TrackingNumber, Address, Lat, Lng, ContactName, ContactMobile, COD)
  VALUES (v_order_id, 0, NULL, TRIM(p_PickupAddress), ST_Y(v_pickup), ST_X(v_pickup),
          TRIM(p_PickupContactName), p_PickupContactMobile, 0);
  INSERT INTO PATH_POINT (OrderID, SeqNo, TrackingNumber, Address, Lat, Lng, ContactName, ContactMobile, COD)
  SELECT v_order_id, SeqNo, CONCAT('AH', v_order_id, '-', SeqNo), TRIM(Address), Lat, Lng,
         TRIM(ContactName), ContactMobile, COD
    FROM tmp_dropoff;

  IF p_PaymentMethod = 'BALANCE' AND v_total > 0 THEN
    INSERT INTO TRANSACTION (TxnType, Amount, CreatedAt, AccountID, OrderID)
    VALUES ('PAYMENT', -v_total, v_now, p_CustomerID, v_order_id);
  END IF;

  COMMIT;
  DROP TEMPORARY TABLE tmp_dropoff;

  SELECT v_order_id AS OrderID, v_status AS Status, v_distance AS Distance, v_total AS TotalFee;
END $$

-- -----------------------------------------------------------------------------
-- UPDATE (details). The placing customer may change distance, weight, promotion,
-- schedule and special requests while no driver has accepted the order
-- (IDLE / ASSIGNING); only an IDLE order may change or drop its pick-up time
-- (C6: the status never moves back). p_Distance NULL keeps the route's distance; p_Requests is
-- NULL (keep) or a JSON array [{"code","qty"}, ...] where qty 0 removes a request.
-- Request rows fire the §2.2.2 triggers (C5 check + reprice); _order_reprice then
-- settles Discount/TotalFee and the BALANCE payment (C3, C4, C5, C6, C10, C13).
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_Order_UpdateDetails $$
CREATE PROCEDURE sp_Order_UpdateDetails(
  IN p_OrderID         INT,
  IN p_ActorAccountID  INT,
  IN p_Distance        DECIMAL(10,2),
  IN p_Weight          DECIMAL(10,2),
  IN p_PromoCode       VARCHAR(30),
  IN p_ScheduledAt     DATETIME,
  IN p_Requests        JSON
)
BEGIN
  DECLARE v_status VARCHAR(20);
  DECLARE v_bad_code VARCHAR(30);
  DECLARE v_bad_reason VARCHAR(60);
  DECLARE v_customer INT;
  DECLARE v_created, v_scheduled DATETIME;
  DECLARE v_promo VARCHAR(30) DEFAULT NULLIF(TRIM(p_PromoCode), '');
  DECLARE v_distance DECIMAL(10,2);
  DECLARE v_distance_fee BIGINT;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  SELECT o.Status, o.CustomerID, o.CreatedAt, o.ScheduledAt, IFNULL(p_Distance, o.Distance),
         ROUND(s.BaseFee + s.PerKmFee * IFNULL(p_Distance, o.Distance))
    INTO v_status, v_customer, v_created, v_scheduled, v_distance, v_distance_fee
    FROM `ORDER` o JOIN SERVICE s ON s.CityID = o.CityID AND s.GroupCode = o.GroupCode
   WHERE o.OrderID = p_OrderID
   FOR UPDATE;

  IF v_status IS NULL THEN
    CALL _raise(CONCAT('[Order_NotFound] Order #', IFNULL(p_OrderID, 'NULL'), ' does not exist.'));
  END IF;
  IF NOT (p_ActorAccountID <=> v_customer) THEN
    CALL _raise(CONCAT('[C10_Owner] Only customer #', v_customer, ' who placed order #', p_OrderID,
                       ' may edit it.'));
  END IF;
  IF v_status NOT IN ('IDLE', 'ASSIGNING') THEN
    CALL _raise(CONCAT('[C6_Lifecycle] Order #', p_OrderID, ' is ', v_status,
                       '; details can only change before a driver accepts it.'));
  END IF;
  IF v_distance <= 0 THEN
    CALL _raise('[C4_Fee] Distance must be greater than 0 km.');
  END IF;
  IF p_Weight IS NULL OR p_Weight <= 0 THEN
    CALL _raise('[Order_Input] Weight must be greater than 0 kg.');
  END IF;
  IF v_status = 'ASSIGNING' AND p_ScheduledAt IS NOT NULL THEN
    CALL _raise(CONCAT('[C6_Schedule] Order #', p_OrderID, ' is already ASSIGNING; only an IDLE order has a ',
                       'pick-up time to change.'));
  END IF;
  -- only a new pick-up time must be 15 minutes ahead; keeping the old one is fine
  IF p_ScheduledAt IS NOT NULL AND NOT (p_ScheduledAt <=> v_scheduled)
     AND p_ScheduledAt < NOW() + INTERVAL 15 MINUTE THEN
    CALL _raise('[C6_Schedule] A scheduled pick-up must be at least 15 minutes from now.');
  END IF;
  CALL _assert_promo(v_promo, v_created);

  -- Keep TotalFee consistent inside this statement; _order_reprice finishes it.
  UPDATE `ORDER`
     SET Distance = v_distance, Weight = p_Weight, ScheduledAt = p_ScheduledAt,
         Status = IF(p_ScheduledAt IS NULL, 'ASSIGNING', 'IDLE'),
         PromoCode = v_promo, DistanceFee = v_distance_fee, Discount = 0,
         TotalFee = v_distance_fee + StopFee + RequestFee
   WHERE OrderID = p_OrderID;

  -- Special requests (C5): removals first, so the wallet is checked on the final fee
  IF p_Requests IS NOT NULL THEN
    IF JSON_TYPE(p_Requests) <> 'ARRAY' THEN
      CALL _raise('[C5_Request] Special requests must be a JSON array of {"code","qty"}.');
    END IF;
    SELECT j.Code, IF(sp.RequestCode IS NULL, 'does not exist', 'quantity must be a whole number >= 0')
      INTO v_bad_code, v_bad_reason
      FROM JSON_TABLE(p_Requests, '$[*]' COLUMNS (Code VARCHAR(30) PATH '$.code', Qty INT PATH '$.qty')) AS j
      LEFT JOIN SPECIAL_REQUEST sp ON sp.RequestCode = j.Code
     WHERE sp.RequestCode IS NULL OR j.Qty IS NULL OR j.Qty < 0
     LIMIT 1;
    IF v_bad_reason IS NOT NULL THEN
      CALL _raise(CONCAT('[C5_Request] Special request ', IFNULL(v_bad_code, '(no code)'), ': ', v_bad_reason, '.'));
    END IF;

    DELETE FROM ORDER_REQUEST
     WHERE OrderID = p_OrderID
       AND RequestCode IN (SELECT Code FROM JSON_TABLE(p_Requests, '$[*]' COLUMNS (
                             Code VARCHAR(30) PATH '$.code', Qty INT PATH '$.qty')) AS j WHERE Qty = 0);
    INSERT INTO ORDER_REQUEST (OrderID, RequestCode, Quantity)
    SELECT p_OrderID, j.Code, j.Qty
      FROM JSON_TABLE(p_Requests, '$[*]' COLUMNS (Code VARCHAR(30) PATH '$.code', Qty INT PATH '$.qty')) AS j
     WHERE j.Qty > 0
    ON DUPLICATE KEY UPDATE Quantity = j.Qty;
  END IF;
  CALL _order_reprice(p_OrderID);

  COMMIT;
END $$

-- -----------------------------------------------------------------------------
-- UPDATE (life cycle). One entry point for every status change (C6–C9, C11, C12):
--   ASSIGN_DRIVER  actor = driver      IDLE (within 15 min of ScheduledAt) / ASSIGNING → ACCEPTED
--   WITHDRAW_DRIVER actor = that driver ACCEPTED → ASSIGNING; 5th withdrawal → SYSTEM cancel
--   START_TRIP     actor = that driver ACCEPTED → IN_PROCESS, pick-up marked SUCCESS
--   COMPLETE_ORDER actor = that driver IN_PROCESS → COMPLETED, writes the driver ledger
--   CANCEL_ORDER   actor = own customer (before IN_PROCESS) / staff with CANCEL_ORDER
--   RATE_ORDER     actor = own customer, once, COMPLETED only; refreshes AvgRating
-- C8 eligibility is enforced by the §2.2.1 trigger when the driver is set.
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_Order_UpdateLifecycle $$
CREATE PROCEDURE sp_Order_UpdateLifecycle(
  IN p_OrderID        INT,
  IN p_ActionType     VARCHAR(30),
  IN p_ActorAccountID INT,
  IN p_CancelReason   VARCHAR(255),
  IN p_RatingStars    INT,
  IN p_RatingComment  VARCHAR(500)
)
BEGIN
  DECLARE v_now DATETIME DEFAULT NOW();
  DECLARE v_status, v_actor_type VARCHAR(20);
  DECLARE v_payment VARCHAR(30);
  DECLARE v_customer, v_driver, v_withdraws, v_rating INT;
  DECLARE v_total, v_commission BIGINT;
  DECLARE v_rate DECIMAL(5,2);
  DECLARE v_scheduled DATETIME;
  DECLARE v_reason VARCHAR(255) DEFAULT NULLIF(TRIM(p_CancelReason), '');

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  SELECT o.Status, o.CustomerID, o.DriverID, o.PaymentMethod, o.TotalFee,
         o.WithdrawCount, o.ScheduledAt, o.RatingStars, s.CommissionRate
    INTO v_status, v_customer, v_driver, v_payment, v_total,
         v_withdraws, v_scheduled, v_rating, v_rate
    FROM `ORDER` o JOIN SERVICE s ON s.CityID = o.CityID AND s.GroupCode = o.GroupCode
   WHERE o.OrderID = p_OrderID
   FOR UPDATE;
  IF v_status IS NULL THEN
    CALL _raise(CONCAT('[Order_NotFound] Order #', IFNULL(p_OrderID, 'NULL'), ' does not exist.'));
  END IF;

  SELECT AccountType INTO v_actor_type FROM ACCOUNT WHERE AccountID = p_ActorAccountID;
  IF v_actor_type IS NULL THEN
    CALL _raise(CONCAT('[Order_Input] Account #', IFNULL(p_ActorAccountID, 'NULL'), ' does not exist.'));
  END IF;

  CASE p_ActionType

  WHEN 'ASSIGN_DRIVER' THEN
    IF v_status = 'IDLE' AND v_now < v_scheduled - INTERVAL 15 MINUTE THEN
      CALL _raise(CONCAT('[C6_Schedule] Order #', p_OrderID, ' is scheduled for ', v_scheduled,
                         '; drivers can accept it from ', v_scheduled - INTERVAL 15 MINUTE, '.'));
    END IF;
    IF v_status NOT IN ('IDLE', 'ASSIGNING') THEN
      CALL _raise(CONCAT('[C6_Lifecycle] Order #', p_OrderID, ' is ', v_status,
                         '; only IDLE or ASSIGNING orders can be accepted.'));
    END IF;
    UPDATE `ORDER` SET Status = 'ACCEPTED', DriverID = p_ActorAccountID, AcceptedAt = v_now
     WHERE OrderID = p_OrderID;
    UPDATE DRIVER SET WorkStatus = 'BUSY' WHERE AccountID = p_ActorAccountID;

  WHEN 'WITHDRAW_DRIVER' THEN
    IF v_status <> 'ACCEPTED' OR NOT (v_driver <=> p_ActorAccountID) THEN
      CALL _raise(CONCAT('[C7_Withdraw] Only the assigned driver can withdraw, and only while the order is ',
                         'ACCEPTED (order #', p_OrderID, ' is ', v_status, ').'));
    END IF;
    IF v_withdraws + 1 >= 5 THEN
      UPDATE `ORDER`
         SET Status = 'CANCELLED', DriverID = NULL, AcceptedAt = NULL, WithdrawCount = 5,
             CancelledByType = 'SYSTEM', CancelledAt = v_now,
             CancelReason = 'System cancel: 5 driver withdrawals'
       WHERE OrderID = p_OrderID;
      IF v_payment = 'BALANCE' AND v_total > 0 THEN
        INSERT INTO TRANSACTION (TxnType, Amount, CreatedAt, AccountID, OrderID)
        VALUES ('REFUND', v_total, v_now, v_customer, p_OrderID);
      END IF;
    ELSE
      UPDATE `ORDER`
         SET Status = 'ASSIGNING', DriverID = NULL, AcceptedAt = NULL, WithdrawCount = v_withdraws + 1
       WHERE OrderID = p_OrderID;
    END IF;
    UPDATE DRIVER SET WorkStatus = 'ONLINE' WHERE AccountID = v_driver;

  WHEN 'START_TRIP' THEN
    IF v_status <> 'ACCEPTED' OR NOT (v_driver <=> p_ActorAccountID) THEN
      CALL _raise(CONCAT('[C6_Lifecycle] Only the assigned driver can start order #', p_OrderID,
                         ', and only when it is ACCEPTED (now ', v_status, ').'));
    END IF;
    UPDATE `ORDER` SET Status = 'IN_PROCESS', StartedAt = v_now WHERE OrderID = p_OrderID;
    UPDATE PATH_POINT SET PointStatus = 'SUCCESS' WHERE OrderID = p_OrderID AND SeqNo = 0;

  WHEN 'COMPLETE_ORDER' THEN
    IF v_status <> 'IN_PROCESS' OR NOT (v_driver <=> p_ActorAccountID) THEN
      CALL _raise(CONCAT('[C6_Lifecycle] Only the assigned driver can complete order #', p_OrderID,
                         ', and only when it is IN_PROCESS (now ', v_status, ').'));
    END IF;
    -- Demo simplification: every pending drop-off is delivered in full (C6).
    UPDATE PATH_POINT SET PointStatus = 'SUCCESS' WHERE OrderID = p_OrderID AND PointStatus = 'PENDING';
    UPDATE `ORDER` SET Status = 'COMPLETED', CompletedAt = v_now WHERE OrderID = p_OrderID;
    UPDATE DRIVER SET WorkStatus = 'ONLINE' WHERE AccountID = v_driver;
    -- C11 driver ledger: earning (BALANCE only), commission (C4), one COD per point
    SET v_commission = ROUND(v_total * v_rate / 100);
    IF v_payment = 'BALANCE' AND v_total > 0 THEN
      INSERT INTO TRANSACTION (TxnType, Amount, CreatedAt, AccountID, OrderID)
      VALUES ('EARNING', v_total, v_now, v_driver, p_OrderID);
    END IF;
    IF v_commission > 0 THEN
      INSERT INTO TRANSACTION (TxnType, Amount, CreatedAt, AccountID, OrderID)
      VALUES ('COMMISSION', -v_commission, v_now, v_driver, p_OrderID);
    END IF;
    INSERT INTO TRANSACTION (TxnType, Amount, CreatedAt, AccountID, OrderID, SeqNo)
    SELECT 'COD', -COD, v_now, v_driver, p_OrderID, SeqNo
      FROM PATH_POINT WHERE OrderID = p_OrderID AND PointStatus = 'SUCCESS' AND COD > 0;

  WHEN 'CANCEL_ORDER' THEN
    IF v_status IN ('COMPLETED', 'CANCELLED') THEN
      CALL _raise(CONCAT('[C6_Lifecycle] Order #', p_OrderID, ' is already ', v_status,
                         ' and can no longer be cancelled.'));
    END IF;
    IF v_actor_type = 'CUSTOMER' THEN
      IF p_ActorAccountID <> v_customer THEN
        CALL _raise(CONCAT('[C7_Cancel] Customer #', p_ActorAccountID, ' did not place order #', p_OrderID,
                           ' and cannot cancel it.'));
      END IF;
      IF v_status = 'IN_PROCESS' THEN
        CALL _raise(CONCAT('[C7_Cancel] Customer #', p_ActorAccountID, ' cannot cancel order #', p_OrderID,
                           ': the trip is already IN_PROCESS.'));
      END IF;
    ELSEIF v_actor_type = 'STAFF' THEN
      IF NOT EXISTS (SELECT 1 FROM STAFF_PERMISSION
                      WHERE StaffID = p_ActorAccountID AND Permission = 'CANCEL_ORDER') THEN
        CALL _raise(CONCAT('[C12_Permission] Staff #', p_ActorAccountID,
                           ' lacks the CANCEL_ORDER permission.'));
      END IF;
      IF v_reason IS NULL THEN
        CALL _raise('[C7_Cancel] Staff must give a reason when cancelling an order.');
      END IF;
    ELSE
      CALL _raise('[C7_Cancel] Drivers cannot cancel orders; use WITHDRAW_DRIVER instead.');
    END IF;
    UPDATE `ORDER`
       SET Status = 'CANCELLED', DriverID = NULL, AcceptedAt = NULL, StartedAt = NULL,
           CancelledBy = p_ActorAccountID, CancelledByType = v_actor_type,
           CancelledAt = v_now, CancelReason = v_reason
     WHERE OrderID = p_OrderID;
    UPDATE DRIVER SET WorkStatus = 'ONLINE' WHERE AccountID = v_driver;
    IF v_payment = 'BALANCE' AND v_total > 0 THEN
      INSERT INTO TRANSACTION (TxnType, Amount, CreatedAt, AccountID, OrderID)
      VALUES ('REFUND', v_total, v_now, v_customer, p_OrderID);
    END IF;

  WHEN 'RATE_ORDER' THEN
    IF NOT (p_ActorAccountID <=> v_customer) THEN
      CALL _raise(CONCAT('[C9_Rating] Only customer #', v_customer, ' who placed order #', p_OrderID,
                         ' can rate it.'));
    END IF;
    IF v_status <> 'COMPLETED' THEN
      CALL _raise(CONCAT('[C9_Rating] Order #', p_OrderID, ' is ', v_status,
                         '; only COMPLETED orders can be rated.'));
    END IF;
    IF v_rating IS NOT NULL THEN
      CALL _raise(CONCAT('[C9_Rating] Order #', p_OrderID, ' was already rated ', v_rating, ' stars.'));
    END IF;
    IF p_RatingStars IS NULL OR p_RatingStars NOT BETWEEN 1 AND 5 THEN
      CALL _raise('[C9_Rating] Stars must be between 1 and 5.');
    END IF;
    UPDATE `ORDER` SET RatingStars = p_RatingStars, RatingComment = NULLIF(TRIM(p_RatingComment), '')
     WHERE OrderID = p_OrderID;
    UPDATE DRIVER
       SET AvgRating = (SELECT ROUND(AVG(RatingStars), 2) FROM `ORDER`
                         WHERE DriverID = v_driver AND RatingStars IS NOT NULL)
     WHERE AccountID = v_driver;

  ELSE
    CALL _raise(CONCAT('[Order_Input] Unknown action "', IFNULL(p_ActionType, ''), '".'));
  END CASE;

  COMMIT;
END $$

-- -----------------------------------------------------------------------------
-- DELETE. Purpose: remove a booking created by mistake (wrong address, duplicate,
-- test) so it does not pollute search results, KPIs or the ledger.
-- Allowed only while it never left the booking stage: IDLE / ASSIGNING and no
-- driver ever accepted it (WithdrawCount = 0). Requested by its own customer or
-- a staff member with SUPERVISE_ORDER. Any other order is history (ratings,
-- commissions, refunds, audits) and must be CANCELLED instead.
-- The only ledger row such an order can have is its BALANCE payment; deleting
-- it fires the §2.2.2 trigger, which gives the money back to the wallet.
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_Order_Delete $$
CREATE PROCEDURE sp_Order_Delete(
  IN p_OrderID             INT,
  IN p_RequestingAccountID INT
)
BEGIN
  DECLARE v_status VARCHAR(20);
  DECLARE v_customer, v_withdraws INT;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  SELECT Status, CustomerID, WithdrawCount INTO v_status, v_customer, v_withdraws
    FROM `ORDER` WHERE OrderID = p_OrderID FOR UPDATE;
  IF v_status IS NULL THEN
    CALL _raise(CONCAT('[Order_NotFound] Order #', IFNULL(p_OrderID, 'NULL'), ' does not exist.'));
  END IF;
  IF NOT (p_RequestingAccountID <=> v_customer)
     AND NOT EXISTS (SELECT 1 FROM STAFF_PERMISSION
                      WHERE StaffID = p_RequestingAccountID AND Permission = 'SUPERVISE_ORDER') THEN
    CALL _raise(CONCAT('[Delete_Permission] Only customer #', v_customer,
                       ' or staff with SUPERVISE_ORDER may delete order #', p_OrderID, '.'));
  END IF;
  IF v_status NOT IN ('IDLE', 'ASSIGNING') OR v_withdraws > 0 THEN
    CALL _raise(CONCAT('[Delete_Blocked] Order #', p_OrderID, ' is ', v_status,
                       IF(v_withdraws > 0, ' and was accepted before', ''),
                       '; it is history now, cancel it instead of deleting.'));
  END IF;

  DELETE FROM TRANSACTION WHERE OrderID = p_OrderID;
  DELETE FROM `ORDER` WHERE OrderID = p_OrderID;   -- cascades points, items, requests

  COMMIT;
END $$

-- =============================================================================
-- §2.2.1 Business constraint C8 (driver eligibility)
-- A driver may hold an order only if the account is ACTIVE, verified, ONLINE
-- (no other active order), and has an ACTIVE operation for the order's service
-- whose vehicle has the required type, enough capacity and no expired paper.
-- A new assignment also needs a wallet that can absorb the trip (C11): COD to
-- remit + commission - wallet earning, or the order could never be completed.
-- DML that can break C8: INSERT `ORDER` as ACCEPTED/IN_PROCESS, UPDATE `ORDER`
-- (new driver, status, weight or service), UPDATE/DELETE OPERATION.
-- Service/weight edits on an active order are re-checked without requiring the
-- same driver to go back ONLINE in the middle of a trip.
-- Owner: C Nguyễn Trọng Nhân
-- =============================================================================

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
  DECLARE v_room, v_needed BIGINT;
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
  IF p_NewAssignment THEN   -- the order row exists for UPDATE; a direct INSERT has no route yet
    SELECT d.Balance + d.CreditLimit,
           (SELECT IFNULL(SUM(p.COD), 0) FROM PATH_POINT p WHERE p.OrderID = o.OrderID)
           + ROUND(o.TotalFee * s.CommissionRate / 100) - IF(o.PaymentMethod = 'BALANCE', o.TotalFee, 0)
      INTO v_room, v_needed
      FROM `ORDER` o
      JOIN SERVICE s ON s.CityID = o.CityID AND s.GroupCode = o.GroupCode
      JOIN DRIVER d ON d.AccountID = p_DriverID
     WHERE o.OrderID = p_OrderID;
    IF v_needed > v_room THEN
      SET v_message = CONCAT(v_prefix, 'wallet covers ', FORMAT(v_room, 0), ' VND but COD + commission need ',
                             FORMAT(v_needed, 0), '.');
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_message;
    END IF;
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


-- =============================================================================
-- §2.2.2 Derived attributes, computed in dependency order
--   B: `ORDER`.RequestFee → Discount → TotalFee     (C4, C13)
--      fired by INSERT / UPDATE / DELETE on ORDER_REQUEST
--   A: CUSTOMER.Balance / DRIVER.Balance = SUM(TRANSACTION.Amount)   (C11)
--      fired by INSERT / UPDATE / DELETE on TRANSACTION
-- B feeds A: a new TotalFee rewrites the order's BALANCE payment, whose
-- TRANSACTION trigger then recomputes the wallet. A never reads a stale B.
-- Owner: B Lê Minh Nhật
-- =============================================================================

-- B: recompute the fee of an order from its requests and promotion, then keep
-- the BALANCE payment equal to -TotalFee (C3), checking the wallet first.
DROP PROCEDURE IF EXISTS _order_reprice $$
CREATE PROCEDURE _order_reprice(IN p_OrderID INT)
BEGIN
  DECLARE v_customer, v_txn INT;
  DECLARE v_payment VARCHAR(30);
  DECLARE v_promo VARCHAR(30);
  DECLARE v_base, v_request_fee, v_discount, v_total, v_paid BIGINT;

  SELECT CustomerID, PaymentMethod, PromoCode, DistanceFee + StopFee
    INTO v_customer, v_payment, v_promo, v_base
    FROM `ORDER` WHERE OrderID = p_OrderID;

  SELECT COALESCE(SUM(sr.Price * r.Quantity), 0) INTO v_request_fee
    FROM ORDER_REQUEST r
    JOIN `ORDER` o ON o.OrderID = r.OrderID
    JOIN SERVICE_REQUEST sr
      ON sr.CityID = o.CityID AND sr.GroupCode = o.GroupCode AND sr.RequestCode = r.RequestCode
   WHERE r.OrderID = p_OrderID;

  SET v_discount = _promo_discount(v_promo, v_base + v_request_fee);
  SET v_total    = v_base + v_request_fee - v_discount;

  UPDATE `ORDER` SET RequestFee = v_request_fee, Discount = v_discount, TotalFee = v_total
   WHERE OrderID = p_OrderID;

  IF v_payment = 'BALANCE' THEN
    SELECT TxnID, -Amount INTO v_txn, v_paid
      FROM TRANSACTION WHERE OrderID = p_OrderID AND TxnType = 'PAYMENT' LIMIT 1;
    CALL _assert_wallet(v_customer, v_total, IFNULL(v_paid, 0));
    IF v_txn IS NULL AND v_total > 0 THEN
      INSERT INTO TRANSACTION (TxnType, Amount, CreatedAt, AccountID, OrderID)
      VALUES ('PAYMENT', -v_total, NOW(), v_customer, p_OrderID);
    ELSEIF v_total > 0 THEN
      UPDATE TRANSACTION SET Amount = -v_total WHERE TxnID = v_txn AND Amount <> -v_total;
    ELSE
      DELETE FROM TRANSACTION WHERE TxnID = v_txn;
    END IF;
  END IF;
END $$

-- C5 + C4 guard for ORDER_REQUEST rows: the service offers the request, the
-- quantity fits MaxInput, and fees are still open (no driver accepted yet).
DROP PROCEDURE IF EXISTS _assert_order_request $$
CREATE PROCEDURE _assert_order_request(IN p_OrderID INT, IN p_RequestCode VARCHAR(30), IN p_Quantity INT)
BEGIN
  DECLARE v_status, v_type VARCHAR(20);
  DECLARE v_service VARCHAR(30);
  DECLARE v_max INT;

  SELECT o.Status, CONCAT(o.CityID, '/', o.GroupCode), sr.MaxInput, sp.RequestType
    INTO v_status, v_service, v_max, v_type
    FROM `ORDER` o
    LEFT JOIN SERVICE_REQUEST sr
      ON sr.CityID = o.CityID AND sr.GroupCode = o.GroupCode AND sr.RequestCode = p_RequestCode
    LEFT JOIN SPECIAL_REQUEST sp ON sp.RequestCode = p_RequestCode
   WHERE o.OrderID = p_OrderID;

  IF v_status NOT IN ('IDLE', 'ASSIGNING') THEN
    CALL _raise(CONCAT('[C4_Fee] Order #', p_OrderID, ' is ', v_status,
                       '; special requests are fixed once a driver accepts it.'));
  END IF;
  IF p_Quantity IS NOT NULL THEN
    IF v_max IS NULL THEN
      CALL _raise(CONCAT('[C5_Request] Service ', v_service, ' does not offer request ', p_RequestCode, '.'));
    END IF;
    IF p_Quantity NOT BETWEEN 1 AND v_max THEN
      CALL _raise(IF(v_type = 'BOOLEAN',
        CONCAT('[C5_Request] ', p_RequestCode, ' is a yes/no request; its quantity is always 1.'),
        CONCAT('[C5_Request] ', p_RequestCode, ' quantity must be between 1 and ', v_max, '.')));
    END IF;
  END IF;
END $$

DROP TRIGGER IF EXISTS trg_OrderReq_AfterInsert_Reprice $$
CREATE TRIGGER trg_OrderReq_AfterInsert_Reprice
AFTER INSERT ON ORDER_REQUEST
FOR EACH ROW
BEGIN
  CALL _assert_order_request(NEW.OrderID, NEW.RequestCode, NEW.Quantity);
  CALL _order_reprice(NEW.OrderID);
END $$

DROP TRIGGER IF EXISTS trg_OrderReq_AfterUpdate_Reprice $$
CREATE TRIGGER trg_OrderReq_AfterUpdate_Reprice
AFTER UPDATE ON ORDER_REQUEST
FOR EACH ROW
BEGIN
  CALL _assert_order_request(NEW.OrderID, NEW.RequestCode, NEW.Quantity);
  CALL _order_reprice(NEW.OrderID);
  IF OLD.OrderID <> NEW.OrderID THEN
    CALL _order_reprice(OLD.OrderID);
  END IF;
END $$

DROP TRIGGER IF EXISTS trg_OrderReq_AfterDelete_Reprice $$
CREATE TRIGGER trg_OrderReq_AfterDelete_Reprice
AFTER DELETE ON ORDER_REQUEST
FOR EACH ROW
BEGIN
  CALL _assert_order_request(OLD.OrderID, OLD.RequestCode, NULL);
  CALL _order_reprice(OLD.OrderID);
END $$

-- A: Balance = SUM(Amount) of the account's ledger; never below -CreditLimit.
DROP PROCEDURE IF EXISTS _sync_account_balance $$
CREATE PROCEDURE _sync_account_balance(IN p_AccountID INT)
BEGIN
  DECLARE v_sum, v_limit BIGINT;

  SELECT COALESCE(SUM(Amount), 0) INTO v_sum FROM TRANSACTION WHERE AccountID = p_AccountID;
  SELECT CreditLimit INTO v_limit
    FROM (SELECT CreditLimit FROM CUSTOMER WHERE AccountID = p_AccountID
          UNION ALL
          SELECT CreditLimit FROM DRIVER WHERE AccountID = p_AccountID) AS wallet;

  IF v_limit IS NULL THEN
    CALL _raise(CONCAT('[C11_Wallet] Account #', p_AccountID,
                       ' has no wallet; only customers and drivers hold transactions.'));
  END IF;
  IF v_sum < -v_limit THEN
    CALL _raise(CONCAT('[C11_Wallet] Account #', p_AccountID, ' balance would be ', FORMAT(v_sum, 0),
                       ' VND, below its minimum of ', FORMAT(-v_limit, 0), ' VND.'));
  END IF;

  UPDATE CUSTOMER SET Balance = v_sum WHERE AccountID = p_AccountID;
  UPDATE DRIVER   SET Balance = v_sum WHERE AccountID = p_AccountID;
END $$

DROP TRIGGER IF EXISTS trg_Txn_AfterInsert_SyncBalance $$
CREATE TRIGGER trg_Txn_AfterInsert_SyncBalance
AFTER INSERT ON TRANSACTION
FOR EACH ROW
BEGIN
  CALL _sync_account_balance(NEW.AccountID);
END $$

DROP TRIGGER IF EXISTS trg_Txn_AfterUpdate_SyncBalance $$
CREATE TRIGGER trg_Txn_AfterUpdate_SyncBalance
AFTER UPDATE ON TRANSACTION
FOR EACH ROW
BEGIN
  CALL _sync_account_balance(NEW.AccountID);
  IF OLD.AccountID <> NEW.AccountID THEN
    CALL _sync_account_balance(OLD.AccountID);
  END IF;
END $$

DROP TRIGGER IF EXISTS trg_Txn_AfterDelete_SyncBalance $$
CREATE TRIGGER trg_Txn_AfterDelete_SyncBalance
AFTER DELETE ON TRANSACTION
FOR EACH ROW
BEGIN
  CALL _sync_account_balance(OLD.AccountID);
END $$

-- =============================================================================
-- §2.3 Query procedures
-- =============================================================================

-- -----------------------------------------------------------------------------
-- §2.3.1 Order list for the §3.2 screen: ORDER ⋈ CUSTOMER ⋈ ACCOUNT ⋈ SERVICE
-- ⋈ CITY (⟕ driver ACCOUNT) with WHERE filters from the UI and ORDER BY.
-- Every filter is optional (NULL = any). Phone keyword wildcards are escaped.
-- Owner: D Dương Minh Nhật
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_Order_SearchDetailed $$
CREATE PROCEDURE sp_Order_SearchDetailed(
  IN p_CityID               CHAR(3),
  IN p_Status               VARCHAR(20),
  IN p_PaymentMethod        VARCHAR(30),
  IN p_CustomerPhoneKeyword VARCHAR(20),
  IN p_FromDate             DATE,
  IN p_ToDate               DATE,
  IN p_SortBy               VARCHAR(20)
)
BEGIN
  DECLARE v_phone VARCHAR(80) DEFAULT
    REPLACE(REPLACE(REPLACE(TRIM(IFNULL(p_CustomerPhoneKeyword, '')), '\\', '\\\\'), '%', '\\%'), '_', '\\_');

  IF p_FromDate > p_ToDate THEN
    CALL _raise(CONCAT('[Search_Input] From date ', p_FromDate, ' is after To date ', p_ToDate, '.'));
  END IF;

  SELECT o.OrderID, o.Status, o.PaymentMethod, o.Distance, o.Weight, o.TotalFee,
         o.WithdrawCount, o.CreatedAt, o.ScheduledAt, o.RatingStars,
         o.CityID, o.GroupCode, s.SvcName, c.CityName,
         o.CustomerID, ca.Name AS CustomerName, ca.PhoneNumber AS CustomerPhone,
         o.DriverID, da.Name AS DriverName
    FROM `ORDER` o
    JOIN CUSTOMER cu  ON cu.AccountID = o.CustomerID
    JOIN ACCOUNT ca   ON ca.AccountID = cu.AccountID
    JOIN SERVICE s    ON s.CityID = o.CityID AND s.GroupCode = o.GroupCode
    JOIN CITY c       ON c.CityID = o.CityID
    LEFT JOIN ACCOUNT da ON da.AccountID = o.DriverID
   WHERE (p_CityID IS NULL OR o.CityID = p_CityID)
     AND (p_Status IS NULL OR o.Status = p_Status)
     AND (p_PaymentMethod IS NULL OR o.PaymentMethod = p_PaymentMethod)
     AND (v_phone = '' OR ca.PhoneNumber LIKE CONCAT('%', v_phone, '%'))
     AND (p_FromDate IS NULL OR o.CreatedAt >= p_FromDate)
     AND (p_ToDate IS NULL OR o.CreatedAt < p_ToDate + INTERVAL 1 DAY)
   ORDER BY
     CASE WHEN p_SortBy = 'FEE_DESC'     THEN o.TotalFee END DESC,
     CASE WHEN p_SortBy = 'FEE_ASC'      THEN o.TotalFee END ASC,
     CASE WHEN p_SortBy = 'DISTANCE_ASC' THEN o.Distance END ASC,
     CASE WHEN p_SortBy = 'CREATED_ASC'  THEN o.CreatedAt END ASC,
     o.CreatedAt DESC, o.OrderID DESC;
END $$

-- -----------------------------------------------------------------------------
-- §2.3.2 Service KPIs over completed orders in a period:
-- SERVICE ⋈ CITY ⋈ ORDER ⟕ TRANSACTION (commission), WHERE city/period,
-- GROUP BY service, HAVING minimum orders / revenue, ORDER BY revenue.
-- Commission comes from the COMMISSION transaction (C4: rate changes later do
-- not rewrite history); one such row per order, so no double counting.
-- Owner: E Trần Thế Nhân
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_Service_RevenueAndDriverKPI $$
CREATE PROCEDURE sp_Service_RevenueAndDriverKPI(
  IN p_CityID             CHAR(3),
  IN p_StartDate          DATE,
  IN p_EndDate            DATE,
  IN p_MinCompletedOrders INT,
  IN p_MinGrossRevenue    BIGINT
)
BEGIN
  IF p_StartDate IS NULL OR p_EndDate IS NULL THEN
    CALL _raise('[KPI_Input] Start date and end date are required.');
  END IF;
  IF p_StartDate > p_EndDate THEN
    CALL _raise(CONCAT('[KPI_Input] Start date ', p_StartDate, ' is after end date ', p_EndDate, '.'));
  END IF;
  IF IFNULL(p_MinCompletedOrders, 0) < 0 OR IFNULL(p_MinGrossRevenue, 0) < 0 THEN
    CALL _raise('[KPI_Input] Minimum orders and minimum revenue cannot be negative.');
  END IF;
  IF p_CityID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM CITY WHERE CityID = p_CityID) THEN
    CALL _raise(CONCAT('[KPI_Input] City ', p_CityID, ' does not exist.'));
  END IF;

  SELECT s.CityID, c.CityName, s.GroupCode, s.SvcName,
         COUNT(*)                       AS CompletedOrders,
         COUNT(DISTINCT o.DriverID)     AS ActiveDrivers,
         SUM(o.TotalFee)                AS GrossRevenue,
         COALESCE(-SUM(t.Amount), 0)    AS PlatformCommission,
         ROUND(AVG(o.TotalFee))         AS AvgOrderValue,
         ROUND(AVG(o.RatingStars), 2)   AS AvgRating
    FROM SERVICE s
    JOIN CITY c    ON c.CityID = s.CityID
    JOIN `ORDER` o ON o.CityID = s.CityID AND o.GroupCode = s.GroupCode
    LEFT JOIN TRANSACTION t ON t.OrderID = o.OrderID AND t.TxnType = 'COMMISSION'
   WHERE o.Status = 'COMPLETED'
     AND o.CompletedAt >= p_StartDate
     AND o.CompletedAt < p_EndDate + INTERVAL 1 DAY
     AND (p_CityID IS NULL OR s.CityID = p_CityID)
   GROUP BY s.CityID, c.CityName, s.GroupCode, s.SvcName
  HAVING COUNT(*) >= IFNULL(p_MinCompletedOrders, 0)
     AND SUM(o.TotalFee) >= IFNULL(p_MinGrossRevenue, 0)
   ORDER BY GrossRevenue DESC, CompletedOrders DESC;
END $$

-- =============================================================================
-- §2.4 Functions (cursor + LOOP/IF + queries + validated inputs)
-- =============================================================================

-- -----------------------------------------------------------------------------
-- §2.4.1 Settlement of one driver over a period (C4, C11). A cursor walks the
-- driver's completed orders; for each one it reads the commission transaction
-- (falls back to the service rate), adds the wallet earning of BALANCE orders or
-- the cash the driver kept, and the COD collected at successful drop-offs.
-- Net wallet change = earnings - commission - COD to remit.
-- Owner: E Trần Thế Nhân
-- -----------------------------------------------------------------------------
DROP FUNCTION IF EXISTS fn_CalculateDriverNetSettlement $$
CREATE FUNCTION fn_CalculateDriverNetSettlement(
  p_DriverID  INT,
  p_StartDate DATE,
  p_EndDate   DATE
) RETURNS VARCHAR(255)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
  DECLARE v_done BOOLEAN DEFAULT FALSE;
  DECLARE v_order_id, v_orders INT DEFAULT 0;
  DECLARE v_fee, v_value BIGINT;
  DECLARE v_payment VARCHAR(30);
  DECLARE v_rate DECIMAL(5,2);
  DECLARE v_gross, v_commission, v_earning, v_cash, v_cod BIGINT DEFAULT 0;

  DECLARE completed_orders CURSOR FOR
    SELECT o.OrderID, o.TotalFee, o.PaymentMethod, s.CommissionRate
      FROM `ORDER` o JOIN SERVICE s ON s.CityID = o.CityID AND s.GroupCode = o.GroupCode
     WHERE o.DriverID = p_DriverID AND o.Status = 'COMPLETED'
       AND o.CompletedAt >= p_StartDate AND o.CompletedAt < p_EndDate + INTERVAL 1 DAY
     ORDER BY o.CompletedAt;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;

  IF p_DriverID IS NULL OR p_StartDate IS NULL OR p_EndDate IS NULL THEN
    RETURN '[Settlement_Input] Driver, start date and end date are required.';
  END IF;
  IF p_StartDate > p_EndDate THEN
    RETURN CONCAT('[Settlement_Input] Start date ', p_StartDate, ' is after end date ', p_EndDate, '.');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM DRIVER WHERE AccountID = p_DriverID) THEN
    RETURN CONCAT('[Settlement_Input] Driver #', p_DriverID, ' does not exist.');
  END IF;

  OPEN completed_orders;
  read_orders: LOOP
    FETCH completed_orders INTO v_order_id, v_fee, v_payment, v_rate;
    IF v_done THEN
      LEAVE read_orders;
    END IF;

    SET v_orders = v_orders + 1;
    SET v_gross  = v_gross + v_fee;

    SET v_value = NULL;
    SELECT -SUM(Amount) INTO v_value FROM TRANSACTION
     WHERE OrderID = v_order_id AND AccountID = p_DriverID AND TxnType = 'COMMISSION';
    SET v_commission = v_commission + IFNULL(v_value, ROUND(v_fee * v_rate / 100));

    IF v_payment = 'BALANCE' THEN
      SET v_earning = v_earning + v_fee;     -- platform holds the fee and pays it out
    ELSE
      SET v_cash = v_cash + v_fee;           -- driver already collected it in cash
    END IF;

    SELECT COALESCE(SUM(COD), 0) INTO v_value FROM PATH_POINT
     WHERE OrderID = v_order_id AND SeqNo > 0 AND PointStatus = 'SUCCESS';
    SET v_cod = v_cod + v_value;
  END LOOP;
  CLOSE completed_orders;

  IF v_orders = 0 THEN
    RETURN CONCAT('Driver #', p_DriverID, ' completed no orders from ', p_StartDate, ' to ', p_EndDate, '.');
  END IF;
  RETURN CONCAT('Driver #', p_DriverID, ': ', v_orders, ' orders',
                ' | Fees ', FORMAT(v_gross, 0),
                ' | Commission -', FORMAT(v_commission, 0),
                ' | Wallet earning +', FORMAT(v_earning, 0),
                ' | Cash kept ', FORMAT(v_cash, 0),
                ' | COD to remit -', FORMAT(v_cod, 0),
                ' | Net wallet change ', FORMAT(v_earning - v_commission - v_cod, 0), ' VND');
END $$

-- -----------------------------------------------------------------------------
-- §2.4.2 Fleet compliance of one owner on a reference date (C8, C9).
-- A cursor walks the owner's vehicle documents and counts OK / REMINDER /
-- ALARM / URGENT papers; the score and dispatch status summarise the fleet.
-- Owner: C Nguyễn Trọng Nhân
-- -----------------------------------------------------------------------------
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


-- =============================================================================
-- §1.1 C10 partner accounts (cross-row rules; single-row parts are CHECKs on
-- CUSTOMER and the (PartnerID, RoleName) FK keeps roles inside the partner).
-- Owner: D Dương Minh Nhật
-- =============================================================================

-- A parent is a root customer of the same partner, and a child never has children.
DROP PROCEDURE IF EXISTS _assert_customer_hierarchy $$
CREATE PROCEDURE _assert_customer_hierarchy(IN p_AccountID INT, IN p_ParentID INT, IN p_PartnerID INT)
BEGIN
  DECLARE v_parent_partner, v_grandparent INT;

  IF p_ParentID IS NOT NULL THEN
    SELECT PartnerID, ParentID INTO v_parent_partner, v_grandparent
      FROM CUSTOMER WHERE AccountID = p_ParentID;
    IF v_grandparent IS NOT NULL THEN
      CALL _raise(CONCAT('[C10] Customer #', p_ParentID, ' is itself a child; the hierarchy has one level.'));
    END IF;
    IF NOT (v_parent_partner <=> p_PartnerID) THEN
      CALL _raise(CONCAT('[C10] Parent #', p_ParentID, ' must belong to the same partner as its child.'));
    END IF;
    IF EXISTS (SELECT 1 FROM CUSTOMER WHERE ParentID = p_AccountID) THEN
      CALL _raise(CONCAT('[C10] Customer #', p_AccountID, ' already has children and cannot become a child.'));
    END IF;
  END IF;
END $$

DROP TRIGGER IF EXISTS trg_Customer_BeforeInsert_C10 $$
CREATE TRIGGER trg_Customer_BeforeInsert_C10
BEFORE INSERT ON CUSTOMER
FOR EACH ROW
BEGIN
  CALL _assert_account_type(NEW.AccountID, 'CUSTOMER');   -- §1.1 disjoint subclasses, below
  CALL _assert_customer_hierarchy(NEW.AccountID, NEW.ParentID, NEW.PartnerID);
END $$

DROP TRIGGER IF EXISTS trg_Customer_BeforeUpdate_C10 $$
CREATE TRIGGER trg_Customer_BeforeUpdate_C10
BEFORE UPDATE ON CUSTOMER
FOR EACH ROW
BEGIN
  IF NOT (NEW.PartnerID <=> OLD.PartnerID) THEN
    IF EXISTS (SELECT 1 FROM CUSTOMER WHERE ParentID = NEW.AccountID) THEN
      CALL _raise(CONCAT('[C10] Customer #', NEW.AccountID, ' has children; it cannot change partner.'));
    END IF;
    IF EXISTS (SELECT 1 FROM PARTNER WHERE IntegrationID = NEW.AccountID
                AND NOT (PartnerID <=> NEW.PartnerID)) THEN
      CALL _raise(CONCAT('[C10] Integration account #', NEW.AccountID, ' must belong to its partner.'));
    END IF;
  END IF;
  IF NOT (NEW.ParentID <=> OLD.ParentID AND NEW.PartnerID <=> OLD.PartnerID) THEN
    CALL _assert_customer_hierarchy(NEW.AccountID, NEW.ParentID, NEW.PartnerID);
  END IF;
END $$

-- The integration account of a partner belongs to that partner. On INSERT the
-- account may still be unlinked (PartnerID NULL) because of the FK cycle.
DROP TRIGGER IF EXISTS trg_Partner_BeforeInsert_C10 $$
CREATE TRIGGER trg_Partner_BeforeInsert_C10
BEFORE INSERT ON PARTNER
FOR EACH ROW
BEGIN
  CALL _assert_owner_type(NEW.OwnerID, 'PARTNER');        -- C12, below
  IF EXISTS (SELECT 1 FROM CUSTOMER WHERE AccountID = NEW.IntegrationID
              AND PartnerID IS NOT NULL AND PartnerID <> NEW.PartnerID) THEN
    CALL _raise(CONCAT('[C10] Customer #', NEW.IntegrationID, ' already belongs to another partner.'));
  END IF;
END $$

DROP TRIGGER IF EXISTS trg_Partner_BeforeUpdate_C10 $$
CREATE TRIGGER trg_Partner_BeforeUpdate_C10
BEFORE UPDATE ON PARTNER
FOR EACH ROW
BEGIN
  IF NOT (NEW.OwnerID <=> OLD.OwnerID) THEN
    CALL _assert_owner_type(NEW.OwnerID, 'PARTNER');      -- C12, below
  END IF;
  IF NOT (NEW.IntegrationID <=> OLD.IntegrationID AND NEW.PartnerID <=> OLD.PartnerID)
     AND NOT EXISTS (SELECT 1 FROM CUSTOMER WHERE AccountID = NEW.IntegrationID
                      AND PartnerID = NEW.PartnerID) THEN
    CALL _raise(CONCAT('[C10] Integration account #', NEW.IntegrationID,
                       ' must belong to partner #', NEW.PartnerID, '.'));
  END IF;
END $$

-- =============================================================================
-- §1.1 Other A1 rules that span several tables (a CHECK only sees one row)
-- =============================================================================

-- -----------------------------------------------------------------------------
-- ACCOUNT is a total, disjoint specialisation by AccountType: an account lives in
-- the one subclass its type names, and the type never changes. C12: a driver is
-- verified by staff holding VERIFY_DRIVER; an OWNER is either one driver or one
-- partner as its OwnerType says; a vehicle never changes owner.
-- Owner: D Dương Minh Nhật
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS _assert_account_type $$
CREATE PROCEDURE _assert_account_type(IN p_AccountID INT, IN p_Type VARCHAR(20))
BEGIN
  IF NOT EXISTS (SELECT 1 FROM ACCOUNT WHERE AccountID = p_AccountID AND AccountType = p_Type) THEN
    CALL _raise(CONCAT('[Account_Type] Account #', IFNULL(p_AccountID, 'NULL'), ' is not a ', p_Type,
                       ' account, so it cannot be added to ', p_Type, '.'));
  END IF;
END $$

DROP PROCEDURE IF EXISTS _assert_owner_type $$
CREATE PROCEDURE _assert_owner_type(IN p_OwnerID INT, IN p_Type VARCHAR(20))
BEGIN
  IF p_OwnerID IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM OWNER WHERE OwnerID = p_OwnerID AND OwnerType = p_Type) THEN
    CALL _raise(CONCAT('[C12_Owner] Owner #', p_OwnerID, ' is not a ', p_Type, ' owner.'));
  END IF;
END $$

DROP PROCEDURE IF EXISTS _assert_verifier $$
CREATE PROCEDURE _assert_verifier(IN p_StaffID INT)
BEGIN
  IF p_StaffID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM STAFF_PERMISSION
                                            WHERE StaffID = p_StaffID AND Permission = 'VERIFY_DRIVER') THEN
    CALL _raise(CONCAT('[C12_Permission] Staff #', p_StaffID, ' lacks the VERIFY_DRIVER permission.'));
  END IF;
END $$

DROP TRIGGER IF EXISTS trg_Account_BeforeUpdate_Type $$
CREATE TRIGGER trg_Account_BeforeUpdate_Type
BEFORE UPDATE ON ACCOUNT
FOR EACH ROW
BEGIN
  IF NEW.AccountType <> OLD.AccountType THEN
    CALL _raise(CONCAT('[Account_Type] Account #', OLD.AccountID, ' stays ', OLD.AccountType,
                       '; AccountType cannot change.'));
  END IF;
END $$

DROP TRIGGER IF EXISTS trg_Staff_BeforeInsert_Type $$
CREATE TRIGGER trg_Staff_BeforeInsert_Type
BEFORE INSERT ON STAFF
FOR EACH ROW
BEGIN
  CALL _assert_account_type(NEW.AccountID, 'STAFF');
END $$

DROP TRIGGER IF EXISTS trg_Driver_BeforeInsert_C12 $$
CREATE TRIGGER trg_Driver_BeforeInsert_C12
BEFORE INSERT ON DRIVER
FOR EACH ROW
BEGIN
  CALL _assert_account_type(NEW.AccountID, 'DRIVER');
  CALL _assert_verifier(NEW.VerifiedBy);
  CALL _assert_owner_type(NEW.OwnerID, 'DRIVER');
END $$

DROP TRIGGER IF EXISTS trg_Driver_BeforeUpdate_C12 $$
CREATE TRIGGER trg_Driver_BeforeUpdate_C12
BEFORE UPDATE ON DRIVER
FOR EACH ROW
BEGIN
  IF NOT (NEW.VerifiedBy <=> OLD.VerifiedBy) THEN
    CALL _assert_verifier(NEW.VerifiedBy);
  END IF;
  IF NOT (NEW.OwnerID <=> OLD.OwnerID) THEN
    CALL _assert_owner_type(NEW.OwnerID, 'DRIVER');
  END IF;
END $$

DROP TRIGGER IF EXISTS trg_Owner_BeforeUpdate_Type $$
CREATE TRIGGER trg_Owner_BeforeUpdate_Type
BEFORE UPDATE ON OWNER
FOR EACH ROW
BEGIN
  IF NEW.OwnerType <> OLD.OwnerType THEN
    CALL _raise(CONCAT('[C12_Owner] Owner #', OLD.OwnerID, ' stays a ', OLD.OwnerType, ' owner.'));
  END IF;
END $$

DROP TRIGGER IF EXISTS trg_Vehicle_BeforeUpdate_Owner $$
CREATE TRIGGER trg_Vehicle_BeforeUpdate_Owner
BEFORE UPDATE ON VEHICLE
FOR EACH ROW
BEGIN
  IF NEW.OwnerID <> OLD.OwnerID THEN
    CALL _raise(CONCAT('[C12_Owner] Vehicle ', OLD.PlateNumber, ' never changes owner.'));
  END IF;
END $$

-- -----------------------------------------------------------------------------
-- C11 ledger ownership: an order's PAYMENT / REFUND belong to its customer and
-- its EARNING / COMMISSION / COD to its driver; a COD row settles one SUCCESS
-- drop-off for exactly that point's COD.
-- Owner: B Lê Minh Nhật
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS _assert_txn_owner $$
CREATE PROCEDURE _assert_txn_owner(IN p_Type VARCHAR(30), IN p_Amount BIGINT, IN p_AccountID INT,
                                   IN p_OrderID INT, IN p_SeqNo INT)
BEGIN
  DECLARE v_customer, v_driver INT;

  IF p_OrderID IS NOT NULL THEN
    SELECT CustomerID, DriverID INTO v_customer, v_driver FROM `ORDER` WHERE OrderID = p_OrderID;
    IF p_Type IN ('PAYMENT', 'REFUND') AND NOT (p_AccountID <=> v_customer) THEN
      CALL _raise(CONCAT('[C11_Ledger] The ', p_Type, ' of order #', p_OrderID, ' belongs to its customer #',
                         IFNULL(v_customer, '?'), '.'));
    END IF;
    IF p_Type IN ('EARNING', 'COMMISSION', 'COD') AND NOT (p_AccountID <=> v_driver) THEN
      CALL _raise(CONCAT('[C11_Ledger] The ', p_Type, ' of order #', p_OrderID, ' belongs to its driver (',
                         IFNULL(CONCAT('#', v_driver), 'none'), ').'));
    END IF;
  END IF;
  IF p_Type = 'COD' AND NOT EXISTS (SELECT 1 FROM PATH_POINT
                                     WHERE OrderID = p_OrderID AND SeqNo = p_SeqNo
                                       AND PointStatus = 'SUCCESS' AND COD = -p_Amount) THEN
    CALL _raise(CONCAT('[C11_Ledger] A COD row must settle a SUCCESS drop-off of order #', IFNULL(p_OrderID, '?'),
                       ' for exactly its COD.'));
  END IF;
END $$

DROP TRIGGER IF EXISTS trg_Txn_BeforeInsert_Owner $$
CREATE TRIGGER trg_Txn_BeforeInsert_Owner
BEFORE INSERT ON TRANSACTION
FOR EACH ROW
BEGIN
  CALL _assert_txn_owner(NEW.TxnType, NEW.Amount, NEW.AccountID, NEW.OrderID, NEW.SeqNo);
END $$

DROP TRIGGER IF EXISTS trg_Txn_BeforeUpdate_Owner $$
CREATE TRIGGER trg_Txn_BeforeUpdate_Owner
BEFORE UPDATE ON TRANSACTION
FOR EACH ROW
BEGIN
  CALL _assert_txn_owner(NEW.TxnType, NEW.Amount, NEW.AccountID, NEW.OrderID, NEW.SeqNo);
END $$

-- -----------------------------------------------------------------------------
-- C5 catalogue: a BOOLEAN special request is offered with MaxInput = 1, so its
-- quantity on an order is always 1 (RequestType lives in SPECIAL_REQUEST).
-- Owner: B Lê Minh Nhật
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS _assert_request_max $$
CREATE PROCEDURE _assert_request_max(IN p_RequestCode VARCHAR(30), IN p_MaxInput INT)
BEGIN
  IF p_MaxInput <> 1 AND EXISTS (SELECT 1 FROM SPECIAL_REQUEST
                                  WHERE RequestCode = p_RequestCode AND RequestType = 'BOOLEAN') THEN
    CALL _raise(CONCAT('[C5_Request] ', p_RequestCode, ' is a yes/no request; its MaxInput must be 1.'));
  END IF;
END $$

DROP TRIGGER IF EXISTS trg_ServiceRequest_BeforeInsert_C5 $$
CREATE TRIGGER trg_ServiceRequest_BeforeInsert_C5
BEFORE INSERT ON SERVICE_REQUEST
FOR EACH ROW
BEGIN
  CALL _assert_request_max(NEW.RequestCode, NEW.MaxInput);
END $$

DROP TRIGGER IF EXISTS trg_ServiceRequest_BeforeUpdate_C5 $$
CREATE TRIGGER trg_ServiceRequest_BeforeUpdate_C5
BEFORE UPDATE ON SERVICE_REQUEST
FOR EACH ROW
BEGIN
  CALL _assert_request_max(NEW.RequestCode, NEW.MaxInput);
END $$

DROP TRIGGER IF EXISTS trg_SpecialRequest_BeforeUpdate_C5 $$
CREATE TRIGGER trg_SpecialRequest_BeforeUpdate_C5
BEFORE UPDATE ON SPECIAL_REQUEST
FOR EACH ROW
BEGIN
  IF NEW.RequestType = 'BOOLEAN' AND EXISTS (SELECT 1 FROM SERVICE_REQUEST
                                              WHERE RequestCode = OLD.RequestCode AND MaxInput <> 1) THEN
    CALL _raise(CONCAT('[C5_Request] ', OLD.RequestCode, ' is offered with MaxInput > 1, so it cannot become BOOLEAN.'));
  END IF;
END $$

-- -----------------------------------------------------------------------------
-- C6 / C7 life cycle of an ORDER row, whatever statement changes it:
--   * the status only moves along IDLE → ASSIGNING → ACCEPTED → IN_PROCESS →
--     COMPLETED (a withdrawal sends ACCEPTED back to ASSIGNING) or ends CANCELLED;
--   * COMPLETED needs every drop-off marked; a closed order is history, only the
--     customer's rating may still be added, once (C9);
--   * CancelledBy determines CancelledByType (an FD the row repeats so that a
--     SYSTEM cancel needs no account): a CUSTOMER canceller placed the order, a
--     STAFF canceller holds CANCEL_ORDER (C12).
-- Path points are marked once, and proof photos go only to marked drop-offs.
-- Owner: A Võ Minh Trí
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS _assert_canceller $$
CREATE PROCEDURE _assert_canceller(IN p_OrderID INT, IN p_CustomerID INT,
                                   IN p_CancelledBy INT, IN p_Type VARCHAR(20))
BEGIN
  IF p_CancelledBy IS NOT NULL THEN
    IF NOT EXISTS (SELECT 1 FROM ACCOUNT WHERE AccountID = p_CancelledBy AND AccountType = p_Type) THEN
      CALL _raise(CONCAT('[C7_Cancel] Order #', IFNULL(p_OrderID, '?'), ': account #', p_CancelledBy,
                         ' is not a ', IFNULL(p_Type, 'NULL'), ', so CancelledByType does not match.'));
    END IF;
    IF p_Type = 'CUSTOMER' AND p_CancelledBy <> p_CustomerID THEN
      CALL _raise(CONCAT('[C7_Cancel] Order #', IFNULL(p_OrderID, '?'), ' can only be cancelled by its own customer #',
                         p_CustomerID, '.'));
    END IF;
    IF p_Type = 'STAFF' AND NOT EXISTS (SELECT 1 FROM STAFF_PERMISSION
                                         WHERE StaffID = p_CancelledBy AND Permission = 'CANCEL_ORDER') THEN
      CALL _raise(CONCAT('[C12_Permission] Staff #', p_CancelledBy, ' lacks the CANCEL_ORDER permission.'));
    END IF;
  END IF;
END $$

DROP TRIGGER IF EXISTS trg_Order_BeforeInsert_Canceller $$
CREATE TRIGGER trg_Order_BeforeInsert_Canceller
BEFORE INSERT ON `ORDER`
FOR EACH ROW
BEGIN
  CALL _assert_canceller(NEW.OrderID, NEW.CustomerID, NEW.CancelledBy, NEW.CancelledByType);
END $$

DROP TRIGGER IF EXISTS trg_Order_BeforeUpdate_Lifecycle $$
CREATE TRIGGER trg_Order_BeforeUpdate_Lifecycle
BEFORE UPDATE ON `ORDER`
FOR EACH ROW PRECEDES trg_Order_BeforeUpdate_DriverEligibility
BEGIN
  IF OLD.Status IN ('COMPLETED', 'CANCELLED') THEN
    IF NOT ((NEW.OrderID, NEW.Status, NEW.CreatedAt, NEW.PaymentMethod, NEW.Distance, NEW.Weight,
             NEW.DistanceFee, NEW.StopFee, NEW.RequestFee, NEW.Discount, NEW.TotalFee,
             NEW.CustomerID, NEW.CityID, NEW.GroupCode, NEW.DriverID, NEW.PromoCode, NEW.WithdrawCount,
             NEW.ScheduledAt, NEW.AcceptedAt, NEW.StartedAt, NEW.CompletedAt,
             NEW.CancelledAt, NEW.CancelledBy, NEW.CancelledByType, NEW.CancelReason)
        <=> (OLD.OrderID, OLD.Status, OLD.CreatedAt, OLD.PaymentMethod, OLD.Distance, OLD.Weight,
             OLD.DistanceFee, OLD.StopFee, OLD.RequestFee, OLD.Discount, OLD.TotalFee,
             OLD.CustomerID, OLD.CityID, OLD.GroupCode, OLD.DriverID, OLD.PromoCode, OLD.WithdrawCount,
             OLD.ScheduledAt, OLD.AcceptedAt, OLD.StartedAt, OLD.CompletedAt,
             OLD.CancelledAt, OLD.CancelledBy, OLD.CancelledByType, OLD.CancelReason)) THEN
      CALL _raise(CONCAT('[C6_Lifecycle] Order #', OLD.OrderID, ' is ', OLD.Status,
                         '; only its rating can still be added.'));
    END IF;
    IF OLD.RatingStars IS NOT NULL
       AND NOT ((NEW.RatingStars, NEW.RatingComment) <=> (OLD.RatingStars, OLD.RatingComment)) THEN
      CALL _raise(CONCAT('[C9_Rating] Order #', OLD.OrderID, ' was already rated ', OLD.RatingStars, ' stars.'));
    END IF;
  ELSEIF NEW.Status <> OLD.Status THEN
    IF NOT ((OLD.Status, NEW.Status) IN (('IDLE', 'ASSIGNING'), ('IDLE', 'ACCEPTED'), ('ASSIGNING', 'ACCEPTED'),
                                         ('ACCEPTED', 'ASSIGNING'), ('ACCEPTED', 'IN_PROCESS'),
                                         ('IN_PROCESS', 'COMPLETED'))
            OR NEW.Status = 'CANCELLED') THEN
      CALL _raise(CONCAT('[C6_Lifecycle] Order #', OLD.OrderID, ' cannot go from ', OLD.Status,
                         ' to ', NEW.Status, '.'));
    END IF;
    IF NEW.Status = 'COMPLETED' AND EXISTS (SELECT 1 FROM PATH_POINT WHERE OrderID = OLD.OrderID
                                              AND SeqNo > 0 AND PointStatus = 'PENDING') THEN
      CALL _raise(CONCAT('[C6_Lifecycle] Order #', OLD.OrderID,
                         ' still has PENDING drop-offs; mark each SUCCESS or FAILED first.'));
    END IF;
  END IF;
  IF NOT ((NEW.CancelledBy, NEW.CancelledByType) <=> (OLD.CancelledBy, OLD.CancelledByType)) THEN
    CALL _assert_canceller(NEW.OrderID, NEW.CustomerID, NEW.CancelledBy, NEW.CancelledByType);
  END IF;
END $$

DROP TRIGGER IF EXISTS trg_PathPoint_BeforeUpdate_MarkOnce $$
CREATE TRIGGER trg_PathPoint_BeforeUpdate_MarkOnce
BEFORE UPDATE ON PATH_POINT
FOR EACH ROW
BEGIN
  IF OLD.PointStatus <> 'PENDING' AND NEW.PointStatus <> OLD.PointStatus THEN
    CALL _raise(CONCAT('[C6_Point] Point ', OLD.OrderID, '/', OLD.SeqNo, ' is already ', OLD.PointStatus,
                       '; a point is marked once.'));
  END IF;
END $$

DROP TRIGGER IF EXISTS trg_ProofPhoto_BeforeInsert_Marked $$
CREATE TRIGGER trg_ProofPhoto_BeforeInsert_Marked
BEFORE INSERT ON PROOF_PHOTO
FOR EACH ROW
BEGIN
  IF NOT EXISTS (SELECT 1 FROM PATH_POINT WHERE OrderID = NEW.OrderID AND SeqNo = NEW.SeqNo
                    AND PointStatus <> 'PENDING') THEN
    CALL _raise(CONCAT('[C6_Photo] Point ', NEW.OrderID, '/', NEW.SeqNo,
                       ' is not marked yet; proof photos follow the delivery.'));
  END IF;
END $$

-- -----------------------------------------------------------------------------
-- Account helpers for the "My account" screen.
-- Top-up: a TOPUP transaction; the §2.2.2 trigger recomputes the wallet (C11).
-- Owner: B Lê Minh Nhật (top-up) / C Nguyễn Trọng Nhân (driver status)
-- -----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_Wallet_TopUp $$
CREATE PROCEDURE sp_Wallet_TopUp(IN p_CustomerID INT, IN p_Amount BIGINT)
BEGIN
  IF NOT EXISTS (SELECT 1 FROM CUSTOMER c JOIN ACCOUNT a ON a.AccountID = c.AccountID
                  WHERE c.AccountID = p_CustomerID AND a.AccountStatus = 'ACTIVE') THEN
    CALL _raise(CONCAT('[TopUp_Input] Customer #', IFNULL(p_CustomerID, 'NULL'),
                       ' does not exist or is not ACTIVE.'));
  END IF;
  IF p_Amount IS NULL OR p_Amount NOT BETWEEN 10000 AND 10000000 OR p_Amount % 1000 <> 0 THEN
    CALL _raise('[TopUp_Input] A top-up must be 10,000 to 10,000,000 VND in steps of 1,000.');
  END IF;

  INSERT INTO TRANSACTION (TxnType, Amount, CreatedAt, AccountID, OrderID)
  VALUES ('TOPUP', p_Amount, NOW(), p_CustomerID, NULL);
  SELECT Balance FROM CUSTOMER WHERE AccountID = p_CustomerID;
END $$

-- Driver goes ONLINE / OFFLINE. BUSY belongs to the order life cycle, so a
-- driver holding an ACCEPTED / IN_PROCESS order cannot switch (C8).
DROP PROCEDURE IF EXISTS sp_Driver_SetWorkStatus $$
CREATE PROCEDURE sp_Driver_SetWorkStatus(IN p_DriverID INT, IN p_Status VARCHAR(20))
BEGIN
  DECLARE v_order INT;

  IF IFNULL(p_Status, '') NOT IN ('ONLINE', 'OFFLINE') THEN
    CALL _raise('[Driver_Status] A driver can only switch to ONLINE or OFFLINE; BUSY is set by orders.');
  END IF;
  IF NOT EXISTS (SELECT 1 FROM DRIVER d JOIN ACCOUNT a ON a.AccountID = d.AccountID
                  WHERE d.AccountID = p_DriverID AND a.AccountStatus = 'ACTIVE') THEN
    CALL _raise(CONCAT('[Driver_Status] Driver #', IFNULL(p_DriverID, 'NULL'),
                       ' does not exist or is not ACTIVE.'));
  END IF;
  SELECT MIN(OrderID) INTO v_order FROM `ORDER`
   WHERE DriverID = p_DriverID AND Status IN ('ACCEPTED', 'IN_PROCESS');
  IF v_order IS NOT NULL THEN
    CALL _raise(CONCAT('[Driver_Status] Driver #', p_DriverID, ' is on order #', v_order,
                       '; finish or withdraw it first.'));
  END IF;

  UPDATE DRIVER SET WorkStatus = p_Status WHERE AccountID = p_DriverID;
END $$

DELIMITER ;

SELECT '03_programmability.sql loaded' AS notice;
