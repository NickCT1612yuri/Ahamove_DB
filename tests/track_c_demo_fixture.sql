USE ahamove_a2;

-- Minimal shared-table fixtures for a clean, standalone Track C rehearsal.
-- Load after 01_schema.sql and before 02_seed.sql. Team seed supplies these in integration.
INSERT INTO ACCOUNT (AccountID, PhoneNumber, Email, Name, AccountStatus, AccountType) VALUES
(3,  '0901000003', 'cust3@example.com', 'Demo customer', 'ACTIVE', 'CUSTOMER'),
(6,  '0902000006', 'drv6@example.com', 'Ready driver', 'ACTIVE', 'DRIVER'),
(7,  '0902000007', 'drv7@example.com', 'Busy driver', 'ACTIVE', 'DRIVER'),
(8,  '0902000008', 'drv8@example.com', 'Unverified driver', 'ACTIVE', 'DRIVER'),
(9,  '0902000009', 'drv9@example.com', 'Expired document driver', 'ACTIVE', 'DRIVER'),
(10, '0902000010', 'drv10@example.com', 'Partner van driver', 'ACTIVE', 'DRIVER'),
(15, '0903000015', 'staff15@example.com', 'Driver verifier', 'ACTIVE', 'STAFF');

INSERT INTO CUSTOMER (AccountID, Balance, CreditLimit) VALUES (3, 465000, 5000000);
INSERT INTO STAFF (AccountID, Position) VALUES (15, 'Driver Verifier');
INSERT INTO STAFF_PERMISSION (StaffID, Permission) VALUES (15, 'VERIFY_DRIVER');
INSERT INTO CITY (CityID, CityName) VALUES ('SGN', 'Ho Chi Minh City');
INSERT INTO SERVICE (
  CityID, GroupCode, SvcName, MaxCOD, MaxStops, BaseFee, PerKmFee, StopFee,
  RequiredVehicleType, CommissionRate
) VALUES
('SGN', 'BIKE',    'SGN Bike',    2000000, 3, 15000, 5000, 8000,  'BIKE', 20),
('SGN', 'EXPRESS', 'SGN Express', 3000000, 2, 25000, 7000, 10000, 'BIKE', 18),
('SGN', 'VAN',     'SGN Van',     5000000, 5, 40000, 9000, 12000, 'VAN',  15);

INSERT INTO `ORDER` (
  OrderID, Status, CreatedAt, PaymentMethod, Distance, Weight,
  DistanceFee, StopFee, TotalFee, CustomerID, CityID, GroupCode
) VALUES (102, 'ASSIGNING', '2026-10-15 09:00:00', 'BALANCE', 4, 5, 35000, 0, 35000, 3, 'SGN', 'BIKE');

INSERT INTO PATH_POINT (OrderID, SeqNo, TrackingNumber, Address, Lat, Lng, ContactName, ContactMobile, COD) VALUES
(102, 0, NULL, 'Coffee House HQ', 10.78, 106.70, 'Coffee', '0901000003', 0),
(102, 1, 'TRK102', 'District 1 drop', 10.77, 106.71, 'Recipient', '0909111000', 150000);

INSERT INTO TRANSACTION (TxnID, TxnType, Amount, CreatedAt, AccountID, OrderID) VALUES
(3, 'TOPUP', 500000, '2026-10-01 08:00:00', 3, NULL),
(4, 'PAYMENT', -35000, '2026-10-15 09:00:00', 3, 102);
