-- =============================================================================
-- 02_seed.sql — Meaningful sample data (≥5 rows per table)
-- Respect fixed ID ranges so tracks can insert independently.
-- =============================================================================

USE ahamove_a2;

-- -----------------------------------------------------------------------------
-- ID CONTRACT (do not collide)
--   AccountID  1–5   = Customers
--   AccountID  16    = Extra customer (partner Integration)
--   AccountID  6–10  = Drivers
--              6 = verified ONLINE happy path
--              7 = BUSY (active order) — fails C8 single-order
--              8 = unverified — fails C8
--              9 = expired vehicle docs — fails C8
--   AccountID 11–15  = Staff
--   PartnerID  1–5
--   OwnerID    1–6
--   OrderID  101–108
--     101 IDLE draft (delete demo)
--     102 ASSIGNING BALANCE (C8 eligibility demo)
--     103 ACCEPTED WithdrawCount=4 (C7 withdraw→cancel)
--     104 IN_PROCESS (cancel-too-late demo)
--     105–107 COMPLETED (analytics / settlement)
--     108 reserved / CANCELLED as needed
-- -----------------------------------------------------------------------------

-- =============================================================================
-- PASTE TRACK_B HERE: SPECIAL_REQUEST, ACCOUNT, CUSTOMER
-- docs/track-packs/TRACK_B/01_seed_fragment.sql
-- =============================================================================

-- =============================================================================
-- PASTE TRACK_D STAFF AND STAFF_PERMISSION HERE (before DRIVER.VerifiedBy).
-- docs/track-packs/TRACK_D/01_seed_fragment.sql
-- =============================================================================

-- =============================================================================
-- PASTE TRACK_E HERE: CITY, SERVICE, SERVICE_REQUEST
-- docs/track-packs/TRACK_E/01_seed_fragment.sql
-- =============================================================================

-- =============================================================================
-- Track C: OWNER, DRIVER, VEHICLE, VEHICLE_DOC, OPERATION
-- The shared seed must load B's ACCOUNT, D's STAFF and E's SERVICE first.
-- Load these OWNER rows before D's PARTNER inserts.
-- =============================================================================

INSERT INTO OWNER (OwnerID, OwnerType) VALUES
(1, 'DRIVER'),
(2, 'DRIVER'),
(3, 'DRIVER'),
(4, 'DRIVER'),
(5, 'PARTNER'),
(6, 'PARTNER');

INSERT INTO DRIVER (
  AccountID, NationalID, WorkStatus, Lat, Lng, UpdatedAt,
  VerifiedBy, VerifiedAt, OwnerID, Balance, CreditLimit, AvgRating
) VALUES
(6,  '079090000001', 'ONLINE',  10.772, 106.698, NOW(), 15, '2026-09-01 10:00:00', 1, 136000, 500000, 4.80),
(7,  '079090000002', 'BUSY',    10.780, 106.700, NOW(), 15, '2026-09-01 10:00:00', 2, 0, 500000, 4.50),
(8,  '079090000003', 'ONLINE',  10.775, 106.690, NOW(), NULL, NULL, 3, 0, 500000, 0.00),
(9,  '079090000004', 'ONLINE',  10.770, 106.685, NOW(), 15, '2026-09-02 10:00:00', 4, 0, 500000, 4.00),
(10, '079090000005', 'ONLINE',  10.760, 106.680, NOW(), 15, '2026-09-03 10:00:00', NULL, 0, 500000, 3.90);

INSERT INTO VEHICLE (PlateNumber, ChassisNo, VehicleType, LoadCapacity, OwnerID) VALUES
('59-X1 111.11', 'CHS001', 'BIKE',  30.00, 1),
('59-X1 222.22', 'CHS002', 'BIKE',  30.00, 2),
('59-X1 333.33', 'CHS003', 'BIKE',  25.00, 3),
('59-X1 999.99', 'CHS009', 'BIKE',  30.00, 4),
('51A-123.45',   'CHS010', 'VAN',  500.00, 5),
('51C-678.90',   'CHS011', 'TRUCK',2000.00, 6);

INSERT INTO VEHICLE_DOC (PlateNumber, DocType, DocNumber, IssueDate, ExpiryDate) VALUES
('59-X1 111.11', 'INSURANCE', 'INS-111', '2025-01-01', '2035-01-01'),
('59-X1 111.11', 'REGISTRATION', 'REG-111', '2025-01-01', '2028-01-01'),
('59-X1 222.22', 'INSPECTION', 'INSP-222', '2025-01-01', '2027-06-01'),
('59-X1 333.33', 'INSURANCE', 'INS-333', '2025-01-01', '2035-01-01'),
('59-X1 999.99', 'INSURANCE', 'INS-999', '2024-01-01', '2026-11-03'),
('59-X1 999.99', 'REGISTRATION', 'REG-999', '2024-01-01', '2035-01-01'),
('51A-123.45', 'TRANSPORT_BADGE', 'BDG-VAN', '2025-01-01', '2026-11-25'),
('51C-678.90', 'INSURANCE', 'INS-TRK', '2025-01-01', '2026-11-15');

INSERT INTO OPERATION (DriverID, CityID, GroupCode, PlateNumber, ActivatedAt, OpStatus) VALUES
(6,  'SGN', 'BIKE', '59-X1 111.11', '2026-10-01 07:00:00', 'ACTIVE'),
(7,  'SGN', 'BIKE', '59-X1 222.22', '2026-10-01 07:00:00', 'ACTIVE'),
(8,  'SGN', 'BIKE', '59-X1 333.33', '2026-10-01 07:00:00', 'ACTIVE'),
(9,  'SGN', 'BIKE', '59-X1 999.99', '2026-10-01 07:00:00', 'ACTIVE'),
(10, 'SGN', 'VAN', '51A-123.45', '2026-10-01 07:00:00', 'ACTIVE'),
(6,  'SGN', 'EXPRESS', '59-X1 111.11', '2026-10-01 07:00:00', 'INACTIVE');

-- =============================================================================
-- PASTE TRACK_A HERE: PROMOTION, ORDER 101–108, PATH_POINT, …
-- docs/track-packs/TRACK_A/01_seed_fragment.sql
-- =============================================================================

-- =============================================================================
-- PASTE TRACK_B HERE: TRANSACTION, ORDER_REQUEST
-- docs/track-packs/TRACK_B/01_seed_fragment.sql
-- =============================================================================

-- =============================================================================
-- PASTE TRACK_D HERE: PARTNER, PARTNER_ROLE, ROLE_PERMISSION, CUSTOMER links
-- docs/track-packs/TRACK_D/01_seed_fragment.sql
-- =============================================================================

SELECT '02_seed.sql loaded' AS notice;
