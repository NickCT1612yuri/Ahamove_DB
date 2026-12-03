-- =============================================================================
-- 02_seed.sql — Meaningful sample data (>= 5 rows per table)
-- Loaded with FOREIGN_KEY_CHECKS on, in dependency order, BEFORE 03 (triggers),
-- so every row below must already satisfy C1–C13 by itself.
--
-- Demo cast (IDs are referenced by tests/ and the live demo)
--   Customers  1 individual (wallet)      2 individual, low wallet
--              3 Coffee House integration 4 Pharmacity integration
--              5 child of 3 (Coffee staff) 16/17/18 BHX / Fahasa / Tiki integrations
--   Drivers    6 ONLINE, ready (happy path)    7 BUSY on order 103
--              8 not verified                  9 insurance expired 2026-11-03
--             10 BUSY on order 104 (partner van of Coffee House)
--   Staff     11 has CANCEL_ORDER   12 lacks CANCEL_ORDER (C12 negative demo)
--             13 catalogue  14 promotions  15 verifies drivers
--   Orders   101 IDLE scheduled  102 ASSIGNING  103 ACCEPTED (4 withdrawals)
--            104 IN_PROCESS      105–107, 109 COMPLETED   108 CANCELLED
-- =============================================================================

USE ahamove_a2;
SET NAMES utf8mb4;

-- -----------------------------------------------------------------------------
-- Catalogue: CITY, SERVICE, SPECIAL_REQUEST, SERVICE_REQUEST, PROMOTION
-- -----------------------------------------------------------------------------
INSERT INTO CITY (CityID, CityName) VALUES
('SGN', 'Ho Chi Minh City'),
('HAN', 'Ha Noi'),
('DAD', 'Da Nang'),
('CTO', 'Can Tho'),
('HPH', 'Hai Phong');

INSERT INTO SERVICE (CityID, GroupCode, SvcName, MaxCOD, MaxStops, BaseFee, PerKmFee, StopFee,
                     RequiredVehicleType, CommissionRate) VALUES
('SGN', 'BIKE',    'SGN Bike',    2000000, 3, 15000,  5000,  8000, 'BIKE',  20.00),
('SGN', 'EXPRESS', 'SGN Express', 3000000, 2, 25000,  7000, 10000, 'BIKE',  18.00),
('SGN', 'VAN',     'SGN Van',     5000000, 5, 40000,  9000, 12000, 'VAN',   15.00),
('SGN', 'TRUCK',   'SGN Truck',   8000000, 5, 80000, 12000, 15000, 'TRUCK', 12.00),
('HAN', 'BIKE',    'HAN Bike',    2000000, 3, 14000,  4800,  7500, 'BIKE',  20.00),
('DAD', 'BIKE',    'DAD Bike',    1500000, 3, 13000,  4500,  7000, 'BIKE',  20.00);

INSERT INTO SPECIAL_REQUEST (RequestCode, ReqName, RequestType) VALUES
('EXPRESS',     'Priority delivery',            'BOOLEAN'),
('RETURN_TRIP', 'Carry goods back to pick-up',  'BOOLEAN'),
('TIP',         'Driver tip (unit = 1,000 VND)', 'PER_UNIT'),
('LOADING',     'Loading helper (unit = 1 helper)', 'PER_UNIT'),
('WAITING',     'Waiting time (unit = 10 min)', 'PER_UNIT');

-- C5: BOOLEAN requests always have MaxInput = 1
INSERT INTO SERVICE_REQUEST (CityID, GroupCode, RequestCode, Price, MaxInput) VALUES
('SGN', 'BIKE', 'EXPRESS',     20000,  1),
('SGN', 'BIKE', 'RETURN_TRIP', 25000,  1),
('SGN', 'BIKE', 'TIP',          5000, 10),
('SGN', 'BIKE', 'LOADING',     15000,  5),
('SGN', 'BIKE', 'WAITING',     10000,  3),
('SGN', 'VAN',  'LOADING',     25000,  5),
('SGN', 'VAN',  'WAITING',     15000,  6),
('HAN', 'BIKE', 'LOADING',     14000,  5),
('DAD', 'BIKE', 'TIP',          5000, 10);

INSERT INTO PROMOTION (PromoCode, DiscountType, DiscountValue, MaxDiscount, FundedBy, ValidFrom, ValidTo) VALUES
('AHA50',   'FIXED',       5000,  5000, 'AHAMOVE', '2026-01-01 00:00:00', '2027-06-30 23:59:59'),
('PCT10',   'PERCENTAGE',    10, 20000, 'AHAMOVE', '2026-01-01 00:00:00', '2027-06-30 23:59:59'),
('SELL20',  'FIXED',      20000, 20000, 'SELLER',  '2026-06-01 00:00:00', '2027-06-30 23:59:59'),
('NEWUSER', 'PERCENTAGE',    15, 15000, 'AHAMOVE', '2026-01-01 00:00:00', '2027-06-30 23:59:59'),
('EXP2025', 'FIXED',      10000, 10000, 'AHAMOVE', '2025-01-01 00:00:00', '2025-12-31 23:59:59');

-- -----------------------------------------------------------------------------
-- Accounts: ACCOUNT, CUSTOMER, STAFF, STAFF_PERMISSION
-- -----------------------------------------------------------------------------
INSERT INTO ACCOUNT (AccountID, PhoneNumber, Email, Name, AccountStatus, AccountType) VALUES
(1,  '0901000001', 'minhanh.nguyen@example.com', 'Nguyễn Minh Anh',          'ACTIVE', 'CUSTOMER'),
(2,  '0901000002', 'thuha.tran@example.com',     'Trần Thu Hà',              'ACTIVE', 'CUSTOMER'),
(3,  '0901000003', 'ops@coffeehouse.example.com', 'The Coffee House (API)',  'ACTIVE', 'CUSTOMER'),
(4,  '0901000004', 'ops@pharmacity.example.com', 'Pharmacity (API)',         'ACTIVE', 'CUSTOMER'),
(5,  '0901000005', 'nam.le@coffeehouse.example.com', 'Lê Hoàng Nam',         'ACTIVE', 'CUSTOMER'),
(16, '0901000016', 'ops@bhx.example.com',        'Bách Hóa Xanh (API)',      'ACTIVE', 'CUSTOMER'),
(17, '0901000017', 'ops@fahasa.example.com',     'Fahasa (API)',             'ACTIVE', 'CUSTOMER'),
(18, '0901000018', 'ops@tikinow.example.com',    'TikiNow (API)',            'ACTIVE', 'CUSTOMER'),
(6,  '0902000006', 'duc.pham@example.com',       'Phạm Văn Đức',             'ACTIVE', 'DRIVER'),
(7,  '0902000007', 'long.vo@example.com',        'Võ Thành Long',            'ACTIVE', 'DRIVER'),
(8,  '0902000008', 'bao.dang@example.com',       'Đặng Quốc Bảo',            'ACTIVE', 'DRIVER'),
(9,  '0902000009', 'tuan.bui@example.com',       'Bùi Minh Tuấn',            'ACTIVE', 'DRIVER'),
(10, '0902000010', 'khang.huynh@example.com',    'Huỳnh Gia Khang',          'ACTIVE', 'DRIVER'),
(11, '0903000011', 'tam.ly@ahamove.example.com', 'Lý Thanh Tâm',             'ACTIVE', 'STAFF'),
(12, '0903000012', 'ngoc.ngo@ahamove.example.com', 'Ngô Bảo Ngọc',           'ACTIVE', 'STAFF'),
(13, '0903000013', 'yen.do@ahamove.example.com', 'Đỗ Hải Yến',               'ACTIVE', 'STAFF'),
(14, '0903000014', 'huy.phan@ahamove.example.com', 'Phan Quang Huy',         'ACTIVE', 'STAFF'),
(15, '0903000015', 'linh.trinh@ahamove.example.com', 'Trịnh Mai Linh',       'ACTIVE', 'STAFF');

-- Balance starts at 0 and is synchronised from TRANSACTION at the end (C11).
-- Partner links are set after PARTNER exists (CUSTOMER <-> PARTNER FK cycle).
INSERT INTO CUSTOMER (AccountID, Balance, CreditLimit) VALUES
(1, 0, 0), (2, 0, 0), (3, 0, 5000000), (4, 0, 2000000),
(5, 0, 0), (16, 0, 1000000), (17, 0, 1000000), (18, 0, 0);

INSERT INTO STAFF (AccountID, Position) VALUES
(11, 'Ops Supervisor'),
(12, 'Support Agent'),
(13, 'Catalogue Admin'),
(14, 'Promotion Manager'),
(15, 'Driver Verifier');

INSERT INTO STAFF_PERMISSION (StaffID, Permission) VALUES
(11, 'CANCEL_ORDER'),
(11, 'SUPERVISE_ORDER'),
(12, 'SUPERVISE_ORDER'),
(13, 'MANAGE_CATALOGUE'),
(14, 'MANAGE_PROMOTION'),
(15, 'VERIFY_DRIVER');

-- -----------------------------------------------------------------------------
-- Fleet: OWNER, DRIVER, VEHICLE, VEHICLE_DOC, OPERATION
-- -----------------------------------------------------------------------------
INSERT INTO OWNER (OwnerID, OwnerType) VALUES
(1, 'DRIVER'), (2, 'DRIVER'), (3, 'DRIVER'), (4, 'DRIVER'),
(5, 'PARTNER'), (6, 'PARTNER');

INSERT INTO DRIVER (AccountID, NationalID, WorkStatus, Lat, Lng, UpdatedAt,
                    VerifiedBy, VerifiedAt, OwnerID, Balance, CreditLimit) VALUES
(6,  '079090000001', 'ONLINE', 10.7720, 106.6980, '2026-12-01 08:00:00', 15, '2026-09-01 10:00:00', 1,    0, 500000),
(7,  '079090000002', 'BUSY',   10.7800, 106.7000, '2026-12-01 08:00:00', 15, '2026-09-01 10:00:00', 2,    0, 500000),
(8,  '079090000003', 'ONLINE', 10.7750, 106.6900, '2026-12-01 08:00:00', NULL, NULL,                3,    0, 500000),
(9,  '079090000004', 'ONLINE', 10.7700, 106.6850, '2026-12-01 08:00:00', 15, '2026-09-02 10:00:00', 4,    0, 500000),
(10, '079090000005', 'BUSY',   10.7600, 106.6800, '2026-12-01 08:00:00', 15, '2026-09-03 10:00:00', NULL, 0, 500000);

INSERT INTO VEHICLE (PlateNumber, ChassisNo, VehicleType, LoadCapacity, OwnerID) VALUES
('59-X1 111.11', 'CHS001', 'BIKE',    30.00, 1),
('59-X1 222.22', 'CHS002', 'BIKE',    30.00, 2),
('59-X1 333.33', 'CHS003', 'BIKE',    25.00, 3),
('59-X1 999.99', 'CHS009', 'BIKE',    30.00, 4),
('51A-123.45',   'CHS010', 'VAN',    500.00, 5),
('51C-678.90',   'CHS011', 'TRUCK', 2000.00, 6);

-- Fixed dates: fleet-function tests pin their reference date (see tests/).
INSERT INTO VEHICLE_DOC (PlateNumber, DocType, DocNumber, IssueDate, ExpiryDate) VALUES
('59-X1 111.11', 'INSURANCE',       'INS-111',  '2025-01-01', '2035-01-01'),
('59-X1 111.11', 'REGISTRATION',    'REG-111',  '2025-01-01', '2028-01-01'),
('59-X1 222.22', 'INSPECTION',      'INSP-222', '2025-01-01', '2027-06-01'),
('59-X1 333.33', 'INSURANCE',       'INS-333',  '2025-01-01', '2035-01-01'),
('59-X1 999.99', 'INSURANCE',       'INS-999',  '2024-01-01', '2026-11-03'),
('59-X1 999.99', 'REGISTRATION',    'REG-999',  '2024-01-01', '2035-01-01'),
('51A-123.45',   'TRANSPORT_BADGE', 'BDG-VAN',  '2025-01-01', '2026-11-25'),
('51C-678.90',   'INSURANCE',       'INS-TRK',  '2025-01-01', '2026-11-15');

-- C8: a driver-owned vehicle is used only by its owner; partner vans by anyone
INSERT INTO OPERATION (DriverID, CityID, GroupCode, PlateNumber, ActivatedAt, OpStatus) VALUES
(6,  'SGN', 'BIKE',    '59-X1 111.11', '2026-10-01 07:00:00', 'ACTIVE'),
(7,  'SGN', 'BIKE',    '59-X1 222.22', '2026-10-01 07:00:00', 'ACTIVE'),
(8,  'SGN', 'BIKE',    '59-X1 333.33', '2026-10-01 07:00:00', 'ACTIVE'),
(9,  'SGN', 'BIKE',    '59-X1 999.99', '2026-10-01 07:00:00', 'ACTIVE'),
(10, 'SGN', 'VAN',     '51A-123.45',   '2026-10-01 07:00:00', 'ACTIVE'),
(6,  'SGN', 'EXPRESS', '59-X1 111.11', '2026-10-01 07:00:00', 'INACTIVE');

-- -----------------------------------------------------------------------------
-- Partners: PARTNER, PARTNER_ROLE, ROLE_PERMISSION, then CUSTOMER links (C10)
-- -----------------------------------------------------------------------------
INSERT INTO PARTNER (PartnerID, APIKey, LegalName, WebhookURL, IntegrationID, OwnerID) VALUES
(1, 'key_coffee_01', 'The Coffee House JSC',  'https://example.com/hook/coffee', 3,  5),
(2, 'key_pharma_02', 'Pharmacity JSC',        'https://example.com/hook/pharma', 4,  6),
(3, 'key_fahasa_03', 'Fahasa Corporation',    'https://example.com/hook/fahasa', 17, NULL),
(4, 'key_tiki_04',   'Tiki Corporation',      'https://example.com/hook/tiki',   18, NULL),
(5, 'key_bhx_05',    'Bach Hoa Xanh JSC',     'https://example.com/hook/bhx',    16, NULL);

INSERT INTO PARTNER_ROLE (PartnerID, RoleName) VALUES
(1, 'Admin'), (1, 'Moderator'), (1, 'Viewer'),
(2, 'Admin'), (2, 'Viewer'),
(3, 'Admin'), (3, 'Viewer'),
(4, 'Admin'), (4, 'Viewer'),
(5, 'Admin'), (5, 'Viewer');

-- The six Partner Portal permissions from A1
INSERT INTO ROLE_PERMISSION (PartnerID, RoleName, Permission) VALUES
(1, 'Admin', 'MANAGE_ORDERS'), (1, 'Admin', 'MANAGE_EMPLOYEES'), (1, 'Admin', 'MANAGE_API_ACCOUNT'),
(1, 'Admin', 'UPDATE_ALL_ORDERS'), (1, 'Admin', 'UPDATE_OWN_ORDERS'), (1, 'Admin', 'VIEW_ALL_ORDERS'),
(1, 'Moderator', 'UPDATE_ALL_ORDERS'), (1, 'Moderator', 'UPDATE_OWN_ORDERS'), (1, 'Moderator', 'VIEW_ALL_ORDERS'),
(1, 'Viewer', 'VIEW_ALL_ORDERS'),
(2, 'Admin', 'MANAGE_ORDERS'), (2, 'Admin', 'MANAGE_EMPLOYEES'), (2, 'Admin', 'MANAGE_API_ACCOUNT'),
(2, 'Admin', 'UPDATE_ALL_ORDERS'), (2, 'Admin', 'UPDATE_OWN_ORDERS'), (2, 'Admin', 'VIEW_ALL_ORDERS'),
(2, 'Viewer', 'VIEW_ALL_ORDERS'),
(3, 'Admin', 'MANAGE_ORDERS'), (3, 'Admin', 'VIEW_ALL_ORDERS'),
(3, 'Viewer', 'VIEW_ALL_ORDERS'),
(4, 'Admin', 'MANAGE_ORDERS'), (4, 'Admin', 'MANAGE_API_ACCOUNT'), (4, 'Admin', 'VIEW_ALL_ORDERS'),
(4, 'Viewer', 'VIEW_ALL_ORDERS'),
(5, 'Admin', 'MANAGE_ORDERS'), (5, 'Admin', 'MANAGE_EMPLOYEES'), (5, 'Admin', 'MANAGE_API_ACCOUNT'),
(5, 'Admin', 'UPDATE_ALL_ORDERS'), (5, 'Admin', 'UPDATE_OWN_ORDERS'), (5, 'Admin', 'VIEW_ALL_ORDERS'),
(5, 'Viewer', 'VIEW_ALL_ORDERS');

-- Each integration account belongs to its partner; customer 5 is a child of 3
UPDATE CUSTOMER SET PartnerID = 1, RoleName = 'Admin'  WHERE AccountID = 3;
UPDATE CUSTOMER SET PartnerID = 2, RoleName = 'Admin'  WHERE AccountID = 4;
UPDATE CUSTOMER SET PartnerID = 5, RoleName = 'Admin'  WHERE AccountID = 16;
UPDATE CUSTOMER SET PartnerID = 3, RoleName = 'Admin'  WHERE AccountID = 17;
UPDATE CUSTOMER SET PartnerID = 4, RoleName = 'Admin'  WHERE AccountID = 18;
UPDATE CUSTOMER SET PartnerID = 1, RoleName = 'Viewer', ParentID = 3 WHERE AccountID = 5;

-- -----------------------------------------------------------------------------
-- Orders: ORDER, PATH_POINT, ORDER_REQUEST, ORDER_ITEM, PROOF_PHOTO
-- Fees follow C4 with the SERVICE tariff above:
--   DistanceFee = BaseFee + PerKmFee * Distance, StopFee = StopFee * (drop-offs - 1)
--   RequestFee  = SUM(Price * Quantity),          TotalFee = sum - Discount
-- -----------------------------------------------------------------------------
INSERT INTO `ORDER` (
  OrderID, Status, CreatedAt, PaymentMethod, Distance, Weight,
  DistanceFee, StopFee, RequestFee, Discount, TotalFee,
  CustomerID, CityID, GroupCode, DriverID, PromoCode,
  AcceptedAt, RatingStars, RatingComment,
  CancelledBy, CancelledAt, CancelReason, WithdrawCount, CancelledByType,
  ScheduledAt, StartedAt, CompletedAt
) VALUES
-- 101 IDLE: booked for New Year's Eve, cannot be assigned before its window (C6)
(101, 'IDLE', '2026-11-28 08:00:00', 'CASH', 3.00, 2.00,
  30000, 0, 0, 0, 30000, 1, 'SGN', 'BIKE', NULL, NULL, NULL, NULL, NULL,
  NULL, NULL, NULL, 0, NULL, '2026-12-31 09:00:00', NULL, NULL),
-- 102 ASSIGNING, BALANCE, one TIP: the C8 demo (driver 9 rejected, driver 6 accepted)
(102, 'ASSIGNING', '2026-11-25 09:00:00', 'BALANCE', 4.00, 5.00,
  35000, 0, 5000, 0, 40000, 3, 'SGN', 'BIKE', NULL, NULL, NULL, NULL, NULL,
  NULL, NULL, NULL, 0, NULL, NULL, NULL, NULL),
-- 103 ACCEPTED by driver 7 after 4 withdrawals: one more and the system cancels (C7)
(103, 'ACCEPTED', '2026-11-29 10:00:00', 'BALANCE', 5.00, 4.00,
  40000, 0, 0, 5000, 35000, 1, 'SGN', 'BIKE', 7, 'AHA50', '2026-11-29 10:40:00', NULL, NULL,
  NULL, NULL, NULL, 4, NULL, NULL, NULL, NULL),
-- 104 IN_PROCESS on the partner van: a customer can no longer cancel it (C7)
(104, 'IN_PROCESS', '2026-11-24 11:00:00', 'CASH', 6.00, 120.00,
  94000, 0, 0, 0, 94000, 16, 'SGN', 'VAN', 10, NULL, '2026-11-24 11:05:00', NULL, NULL,
  NULL, NULL, NULL, 0, NULL, NULL, '2026-11-24 11:30:00', NULL),
-- 105–107, 109 COMPLETED (analytics, settlement, ratings)
(105, 'COMPLETED', '2026-10-18 09:00:00', 'BALANCE', 8.00, 5.00,
  55000, 8000, 25000, 0, 88000, 1, 'SGN', 'BIKE', 6, NULL, '2026-10-18 09:05:00', 5, 'Great, very careful',
  NULL, NULL, NULL, 0, NULL, NULL, '2026-10-18 09:20:00', '2026-10-18 10:10:00'),
(106, 'COMPLETED', '2026-10-19 14:00:00', 'BALANCE', 7.00, 4.00,
  50000, 8000, 20000, 0, 78000, 3, 'SGN', 'BIKE', 6, NULL, '2026-10-19 14:03:00', 4, 'On time',
  NULL, NULL, NULL, 0, NULL, NULL, '2026-10-19 14:15:00', '2026-10-19 15:00:00'),
(107, 'COMPLETED', '2026-10-20 09:00:00', 'CASH', 5.00, 2.00,
  40000, 0, 10000, 0, 50000, 4, 'SGN', 'BIKE', 7, NULL, '2026-10-20 09:04:00', 5, 'Fast',
  NULL, NULL, NULL, 0, NULL, NULL, '2026-10-20 09:15:00', '2026-10-20 10:00:00'),
-- 108 CANCELLED by its own customer before pick-up: payment refunded (C7)
(108, 'CANCELLED', '2026-10-12 09:00:00', 'BALANCE', 4.00, 2.00,
  35000, 0, 0, 5000, 30000, 2, 'SGN', 'BIKE', NULL, 'AHA50', NULL, NULL, NULL,
  2, '2026-10-12 09:20:00', 'Changed mind', 0, 'CUSTOMER', NULL, NULL, NULL),
(109, 'COMPLETED', '2026-11-20 08:00:00', 'BALANCE', 10.00, 200.00,
  130000, 12000, 50000, 19200, 172800, 16, 'SGN', 'VAN', 10, 'PCT10', '2026-11-20 08:10:00', 4, 'Good',
  NULL, NULL, NULL, 0, NULL, NULL, '2026-11-20 08:40:00', '2026-11-20 10:30:00');

INSERT INTO PATH_POINT (OrderID, SeqNo, TrackingNumber, Address, Lat, Lng, ContactName, ContactMobile, COD, PointStatus) VALUES
(101, 0, NULL,      '268 Ly Thuong Kiet, District 10',      10.7726, 106.6579, 'Nguyễn Minh Anh', '0901000001',      0, 'PENDING'),
(101, 1, 'AH101-1', '1 Vo Van Ngan, Thu Duc',               10.8505, 106.7719, 'Trần Văn Bình',   '0909111222',      0, 'PENDING'),
(102, 0, NULL,      '86 Cao Thang, District 3',             10.7710, 106.6830, 'Coffee House Q3', '0901000003',      0, 'PENDING'),
(102, 1, 'AH102-1', '45 Nguyen Hue, District 1',            10.7740, 106.7038, 'Phạm Thị Lan',    '0909111000', 150000, 'PENDING'),
(103, 0, NULL,      '12 Nguyen Thi Minh Khai, District 1',  10.7810, 106.6990, 'Nguyễn Minh Anh', '0901000001',      0, 'PENDING'),
(103, 1, 'AH103-1', '200 Dien Bien Phu, Binh Thanh',        10.8010, 106.7150, 'Hoàng Văn Sơn',   '0909111001',      0, 'PENDING'),
(104, 0, NULL,      'BHX Warehouse, Tan Binh',              10.8010, 106.6520, 'Kho BHX',         '0901000016',      0, 'SUCCESS'),
(104, 1, 'AH104-1', 'BHX Store 312, Go Vap',                10.8380, 106.6650, 'Cửa hàng 312',    '0909111002',      0, 'PENDING'),
(105, 0, NULL,      '12 Nguyen Thi Minh Khai, District 1',  10.7810, 106.6990, 'Nguyễn Minh Anh', '0901000001',      0, 'SUCCESS'),
(105, 1, 'AH105-1', '30 Phan Xich Long, Phu Nhuan',         10.7990, 106.6870, 'Đinh Thu Trang',  '0909111003', 200000, 'SUCCESS'),
(105, 2, 'AH105-2', '9 Truong Sa, Binh Thanh',              10.7950, 106.6970, 'Lâm Quốc Việt',   '0909111007',      0, 'SUCCESS'),
(106, 0, NULL,      '86 Cao Thang, District 3',             10.7710, 106.6830, 'Coffee House Q3', '0901000003',      0, 'SUCCESS'),
(106, 1, 'AH106-1', '72 Le Thanh Ton, District 1',          10.7790, 106.7030, 'Coffee House Q1', '0909111004',      0, 'SUCCESS'),
(106, 2, 'AH106-2', '15 Thao Dien, Thu Duc',                10.8030, 106.7340, 'Coffee House Q2', '0909111008',      0, 'SUCCESS'),
(107, 0, NULL,      'Pharmacity 120 Hai Ba Trung, District 1', 10.7860, 106.6960, 'Pharmacity HBT', '0901000004',    0, 'SUCCESS'),
(107, 1, 'AH107-1', '55 Tran Hung Dao, District 5',         10.7550, 106.6750, 'Vũ Thị Mai',      '0909111005',  50000, 'SUCCESS'),
(108, 0, NULL,      '18 Hoang Dieu, District 4',            10.7600, 106.7020, 'Trần Thu Hà',     '0901000002',      0, 'PENDING'),
(108, 1, 'AH108-1', '3 Ton Duc Thang, District 1',          10.7820, 106.7060, 'Mai Văn Tú',      '0909111006',      0, 'PENDING'),
(109, 0, NULL,      'BHX Warehouse, Tan Binh',              10.8010, 106.6520, 'Kho BHX',         '0901000016',      0, 'SUCCESS'),
(109, 1, 'AH109-1', 'BHX Office, District 7',               10.7300, 106.7210, 'Văn phòng BHX',   '0909111009',      0, 'SUCCESS'),
(109, 2, 'AH109-2', '88 Nguyen Van Linh, District 7',       10.7290, 106.7000, 'Châu Minh Khoa',  '0909111010', 300000, 'SUCCESS');

-- C5: requests are supported by the order's service, within MaxInput
INSERT INTO ORDER_REQUEST (OrderID, RequestCode, Quantity) VALUES
(102, 'TIP',     1),
(105, 'LOADING', 1),
(105, 'TIP',     2),
(106, 'EXPRESS', 1),
(107, 'WAITING', 1),
(109, 'LOADING', 2);

-- Items go to drop-offs only (SeqNo >= 1)
INSERT INTO ORDER_ITEM (OrderID, ItemID, Name, Price, Quantity, SeqNo) VALUES
(101, 1, 'Contract documents', 0,       1, 1),
(102, 1, 'Coffee beans 1kg',   250000,  5, 1),
(103, 1, 'Laptop bag',         450000,  1, 1),
(104, 1, 'Grocery crates',     0,       6, 1),
(105, 1, 'Documents',          0,       1, 1),
(105, 2, 'Sample box',         200000,  1, 2),
(106, 1, 'Cups and lids',      0,       2, 1),
(106, 2, 'Syrup bottles',      0,       4, 2),
(107, 1, 'Medicine pack',      50000,   1, 1),
(109, 1, 'Office chair',       0,       4, 1),
(109, 2, 'Standing desk',      300000,  1, 2);

-- C6: photos only on drop-offs that have been marked, each <= 10 MB
INSERT INTO PROOF_PHOTO (OrderID, SeqNo, PhotoNo, PhotoURL, FileSize) VALUES
(105, 1, 1, 'https://cdn.example.com/pod/105-1-1.jpg', 204800),
(105, 1, 2, 'https://cdn.example.com/pod/105-1-2.jpg', 198000),
(105, 2, 1, 'https://cdn.example.com/pod/105-2-1.jpg', 210000),
(106, 1, 1, 'https://cdn.example.com/pod/106-1-1.jpg', 180000),
(106, 2, 1, 'https://cdn.example.com/pod/106-2-1.jpg', 190000),
(107, 1, 1, 'https://cdn.example.com/pod/107-1-1.jpg', 175000),
(109, 2, 1, 'https://cdn.example.com/pod/109-2-1.jpg', 2400000);

-- -----------------------------------------------------------------------------
-- Wallet ledger (C3, C7, C11): payment / refund for BALANCE orders; commission,
-- earning (BALANCE only) and COD for each completed order's driver.
-- -----------------------------------------------------------------------------
INSERT INTO TRANSACTION (TxnID, TxnType, Amount, CreatedAt, AccountID, OrderID, SeqNo) VALUES
(1,  'TOPUP',       500000, '2026-10-01 08:00:00', 1,  NULL, NULL),
(2,  'TOPUP',        30000, '2026-10-01 08:30:00', 2,  NULL, NULL),
(3,  'TOPUP',       500000, '2026-10-01 09:00:00', 3,  NULL, NULL),
(4,  'TOPUP',       300000, '2026-10-02 08:00:00', 4,  NULL, NULL),
(5,  'TOPUP',       100000, '2026-10-02 08:30:00', 5,  NULL, NULL),
(6,  'TOPUP',       250000, '2026-10-02 09:00:00', 16, NULL, NULL),
(7,  'PAYMENT',     -30000, '2026-10-12 09:00:00', 2,  108,  NULL),
(8,  'REFUND',       30000, '2026-10-12 09:20:00', 2,  108,  NULL),
(9,  'PAYMENT',     -88000, '2026-10-18 09:00:00', 1,  105,  NULL),
(10, 'EARNING',      88000, '2026-10-18 10:10:00', 6,  105,  NULL),
(11, 'COMMISSION',  -17600, '2026-10-18 10:10:00', 6,  105,  NULL),
(12, 'COD',        -200000, '2026-10-18 10:10:00', 6,  105,  1),
(13, 'PAYMENT',     -78000, '2026-10-19 14:00:00', 3,  106,  NULL),
(14, 'EARNING',      78000, '2026-10-19 15:00:00', 6,  106,  NULL),
(15, 'COMMISSION',  -15600, '2026-10-19 15:00:00', 6,  106,  NULL),
(16, 'COMMISSION',  -10000, '2026-10-20 10:00:00', 7,  107,  NULL),
(17, 'COD',         -50000, '2026-10-20 10:00:00', 7,  107,  1),
(18, 'PAYMENT',    -172800, '2026-11-20 08:00:00', 16, 109,  NULL),
(19, 'EARNING',     172800, '2026-11-20 10:30:00', 10, 109,  NULL),
(20, 'COMMISSION',  -25920, '2026-11-20 10:30:00', 10, 109,  NULL),
(21, 'COD',        -300000, '2026-11-20 10:30:00', 10, 109,  2),
(22, 'PAYMENT',     -35000, '2026-11-29 10:00:00', 1,  103,  NULL),
(23, 'PAYMENT',     -40000, '2026-11-25 09:00:00', 3,  102,  NULL);

-- -----------------------------------------------------------------------------
-- Derived attributes: Balance = SUM(ledger) (C11), AvgRating = AVG(ratings)
-- From here on the triggers in 03_programmability.sql keep them in sync.
-- -----------------------------------------------------------------------------
UPDATE CUSTOMER c
   SET Balance = (SELECT COALESCE(SUM(t.Amount), 0) FROM TRANSACTION t WHERE t.AccountID = c.AccountID);
UPDATE DRIVER d
   SET Balance = (SELECT COALESCE(SUM(t.Amount), 0) FROM TRANSACTION t WHERE t.AccountID = d.AccountID),
       AvgRating = (SELECT COALESCE(ROUND(AVG(o.RatingStars), 2), 0)
                      FROM `ORDER` o WHERE o.DriverID = d.AccountID AND o.RatingStars IS NOT NULL);

SELECT '02_seed.sql loaded' AS notice;
