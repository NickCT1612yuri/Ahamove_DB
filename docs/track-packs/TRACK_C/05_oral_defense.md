# Track C oral defense

## DDL and sample data

- OWNER is the driver/partner ownership key. DRIVER references ACCOUNT,
  STAFF (verifier) and optionally OWNER. VEHICLE belongs to one OWNER.
- VEHICLE_DOC has key (PlateNumber, DocType). Its CHECK constraints cover
  the four document types and require IssueDate to precede ExpiryDate.
  Paper renewal updates the current row for the same vehicle/type.
- OPERATION has key (DriverID, CityID, GroupCode), so an operation identifies
  a single vehicle for one driver and service. The demo has 6 OWNER, 5 DRIVER,
  6 VEHICLE, 8 VEHICLE_DOC and 6 OPERATION rows.

## C8 eligibility

- A BEFORE INSERT trigger checks orders inserted as ACCEPTED or IN_PROCESS.
  BEFORE UPDATE checks new assignments and service or weight changes on
  active orders. Moving the same assignment from ACCEPTED to IN_PROCESS
  does not require the driver to become ONLINE again.
- C8 reads ACCOUNT, DRIVER, ORDER, OPERATION, SERVICE, VEHICLE, OWNER and
  VEHICLE_DOC. It reports the specific rejection with SQLSTATE 45000.
  A row CHECK can handle local field domains. C8 needs data from other rows
  and tables.
- An indexed lookup finds another ACCEPTED or IN_PROCESS order for the
  driver. The eligibility guard locks the driver row during assignment and
  the unique active-driver index adds a database backstop.
- An OPERATION can use a partner vehicle or its driver's own vehicle.
  A vehicle change requires an INACTIVE operation and no active order.
  The in-use operation cannot be deleted while its order is active.
- Completing, withdrawing from or cancelling an order releases the
  one-active-order slot. Track A owns the related lifecycle state changes.

## Fleet function

- The function validates the owner and reference date. A cursor iterates
  over the fleet's current document rows. It counts OK (>30 days), REMINDER
  (15-30), ALARM (7-14) and URGENT (<7, including expired papers).
- Start at 100 and deduct 5, 15 and 25 for each REMINDER, ALARM and URGENT
  paper respectively. The minimum is zero. An URGENT document blocks fleet
  dispatch in the summary. If some vehicles have no papers and none are
  urgent, the result is UNKNOWN. A fleet with no documents has no score.
- Alert levels are calculated for the supplied date. The nullable
  VEHICLE_DOC.AlertLevel column remains available under the shared schema
  contract and does not drive the audit.
- For C8, a document expiring today is still valid. For C9, it is URGENT.
  C8 rejects the vehicle from the day after the expiry date.
