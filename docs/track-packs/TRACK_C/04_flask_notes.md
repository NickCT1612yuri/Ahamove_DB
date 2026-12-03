# Track C setup and demo

## Standalone database

Use a disposable MySQL 8.0 instance and run the MySQL client from the
repository root. The fixture supplies the shared account, staff, service
and order rows needed for the Track C demo.

```sql
CREATE DATABASE ahamove_a2 CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
SOURCE sql/01_schema.sql
SOURCE tests/track_c_demo_fixture.sql
SOURCE sql/02_seed.sql
SOURCE sql/03_programmability.sql
SOURCE tests/test_c8_trigger.sql
SOURCE tests/test_fn_fleet_compliance.sql
```

Stop if database creation reports that `ahamove_a2` already exists. The
schema script drops and recreates its tables. Both test suites should report
`PASS` and roll back their fixture changes.

## Demonstrate a rejected assignment

Run these statements one at a time in the same MySQL session. Driver 9 is
verified and online and has an active BIKE operation. The insurance is the
reason for rejection. The seed date is November 3, 2026, and C8 compares it
to the MySQL server's current date.

```sql
START TRANSACTION;

UPDATE `ORDER`
   SET DriverID = 9, Status = 'ACCEPTED', AcceptedAt = NOW()
 WHERE OrderID = 102;
-- [C8_Eligibility] Driver #9, Order #102: 59-X1 999.99 INSURANCE expired on 2026-11-03.

SELECT Status, DriverID, AcceptedAt FROM `ORDER` WHERE OrderID = 102;
-- ASSIGNING, NULL, NULL

UPDATE `ORDER`
   SET DriverID = 6, Status = 'ACCEPTED', AcceptedAt = NOW()
 WHERE OrderID = 102;

SELECT Status, DriverID, AcceptedAt FROM `ORDER` WHERE OrderID = 102;
-- ACCEPTED, 6, assignment timestamp

ROLLBACK;
```

For the Flask version, load the integrated Track A lifecycle procedure first.
For a standalone rehearsal, you can load the existing Track A pack with
`SOURCE docs/track-packs/TRACK_A/02_programmability.sql` after the base
programmability script. Start Flask with the README setup and point its
MySQL environment variables at the demo instance. In **Orders**, use
**ASSIGN_DRIVER**, OrderID 102, then ActorAccountID 9 followed by 6. Flask
calls `sp_Order_UpdateLifecycle`, which updates the order before setting
the successful driver to BUSY. After the positive demo, use
**WITHDRAW_DRIVER** as driver 6 to make order 102 assignable again.

## Demonstrate fleet compliance

On **Analytics**, enter the following owner IDs with reference date
`2026-11-05`. The same results are available from SQL.

```sql
SELECT OwnerID, fn_EvaluateFleetCompliance(OwnerID, '2026-11-05') AS FleetAudit
FROM OWNER
WHERE OwnerID IN (1, 4, 5, 6)
ORDER BY OwnerID;
```

- Owner 1 has two OK documents, score 100, DISPATCH=OK.
- Owner 4 has an expired insurance document and one OK document, score 75, DISPATCH=BLOCKED.
- Owner 5 has a 20-day reminder, score 95, DISPATCH=OK.
- Owner 6 has a 10-day alarm, score 85, DISPATCH=OK.

The readiness summary is an owner-level policy. An URGENT paper can be
within its validity period. C8 checks whether the selected vehicle has
an expired paper on the day of the assignment.

## Integrate with the group seed

Load B's accounts, D's staff and E's city/service rows before C's seed.
Load C's owners before D's partners, and insert the order history before
installing the order triggers. The order-104 draft in A's pack already has
driver 6 in IN_PROCESS. For the shared demo, complete that trip using the
lifecycle procedure before assigning order 102, or coordinate a seed change
with Track A. Load the standalone fixture only for the isolated rehearsal.
