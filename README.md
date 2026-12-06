# Ahamove A2: MySQL + Flask

Database Systems, Assignment 2. The A1 design (23 relations, constraint groups C1–C13) is implemented
on MySQL 8 with `CHECK` constraints, triggers, stored procedures and functions, plus a small Flask web
app that calls them. The table chosen for §2.1 is `` `ORDER` ``.

## Requirements

- MySQL 8.0+
- Python 3.10+

## Run

```bash
python3 -m venv venv && source venv/bin/activate     # Windows: venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env                                 # set MYSQL_PASSWORD

./sql/reset_demo.sh                                  # (re)create database ahamove_a2
./tests/run_all.sh                                   # optional: run every test, prints PASS/FAIL
cd app && python run.py                              # http://127.0.0.1:5000
```

**Without bash (e.g. MySQL Workbench):** run `sql/01_schema.sql` (it drops and recreates the database), `02_seed.sql`,
`03_programmability.sql` **in this order**. The triggers in file 03 would reject part of the sample
data (orders already in progress) if they were created before it.

## Demo accounts

Sign in with a phone number or e-mail (no password: `ACCOUNT` in A1 has none). The signed-in account is
the actor of every procedure call, and the screens adapt to its role.


| Role     | Phone                      | Notes                                          |
| ---------- | ---------------------------- | ------------------------------------------------ |
| Customer | `0901000001`               | #1, well-funded wallet                         |
| Customer | `0901000002`               | #2, low wallet (C3 error)                      |
| Driver   | `0902000006`               | #6, eligible to accept orders                  |
| Driver   | `0902000007` / `08` / `09` | #7 busy, #8 not verified, #9 expired insurance |
| Staff    | `0903000011`               | #11, may cancel and delete orders              |
| Staff    | `0903000012`               | #12, may not cancel (C12 error)                |

## What is implemented


| Section                              | Objects                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               | Test                             |
| -------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------- |
| 1.1 Tables and constraints           | 23 tables with PK/FK; every other candidate key as `UNIQUE`, including the conditional keys of `TRANSACTION` (one PAYMENT/REFUND/COMMISSION/EARNING per order, one COD per drop-off); single-row rules as `CHECK` (`01_schema.sql`); cross-table A1 rules (disjoint `ACCOUNT` subclasses, C5, C6, C7, C10, C11, C12) as triggers (`03_programmability.sql` §1.1). Functional-dependency analysis: 21 tables in BCNF, `ORDER` and `CUSTOMER` in 2NF on purpose, each non-key FD guarded (slides 7–10 and appendix A) | `test_1_1_a1_rules.sql`          |
| 1.2 Sample data                      | At least 5 meaningful rows per table, all constraints satisfied                                                                                                                                                                                                                                                                                                                                                                                                                                                       | `sql/02_seed.sql`                |
| 2.1 Insert/update/delete `ORDER`     | `sp_Order_Create`, `sp_Order_UpdateDetails`, `sp_Order_UpdateLifecycle`, `sp_Order_Delete`                                                                                                                                                                                                                                                                                                                                                                                                                            | `test_2_1_order_crud.sql`        |
| 2.2.1 Constraint trigger             | C8 driver eligibility: `trg_Order_*_DriverEligibility`, `trg_Operation_*`                                                                                                                                                                                                                                                                                                                                                                                                                                             | `test_2_2_1_c8_trigger.sql`      |
| 2.2.2 Derived-attribute trigger      | `ORDER_REQUEST` → `RequestFee`/`TotalFee` → `TRANSACTION` → `Balance`                                                                                                                                                                                                                                                                                                                                                                                                                                              | `test_2_2_2_derived_fee.sql`     |
| 2.3.1 Query with WHERE + ORDER BY    | `sp_Order_SearchDetailed`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             | `test_2_3_1_search.sql`          |
| 2.3.2 Query with GROUP BY + HAVING   | `sp_Service_RevenueAndDriverKPI`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      | `test_2_3_2_service_kpi.sql`     |
| 2.4 Two functions (cursor, loop, IF) | `fn_CalculateDriverNetSettlement`, `fn_EvaluateFleetCompliance`                                                                                                                                                                                                                                                                                                                                                                                                                                                       | `test_2_4_1_…`, `test_2_4_2_…` |
| 3.1 Insert/update/delete screen      | **New order**, **Order detail** (edit, special requests, lifecycle actions, delete)                                                                                                                                                                                                                                                                                                                                                                                                                                   |                                  |
| 3.2 List screen                      | **Orders**: filters → `sp_Order_SearchDetailed`; row actions → §2.1 procedures                                                                                                                                                                                                                                                                                                                                                                                                                                     |                                  |
| 3.3 Other procedure/function screen  | **Analytics** (staff): service KPI and both §2.4 functions                                                                                                                                                                                                                                                                                                                                                                                                                                                           |                                  |

All objects of §2 live in `sql/03_programmability.sql`, one section per requirement. Every
insert/update/delete on `ORDER` from the app goes through a §2.1 procedure, and the footer of each page
lists the exact `CALL` / `SELECT fn(...)` statements sent to MySQL. Errors are raised with
`SIGNAL SQLSTATE '45000'` and a message of the form `[ConstraintCode] explanation`, shown as-is in the UI.

Extras beyond the spec: route distance is estimated from the address text (`fn_EstimateRouteKm`), customers
can top up their wallet, drivers can go ONLINE/OFFLINE, and staff get a **Drivers** page (status, papers, active order).

## Presentation

`presentation/slides.pdf` (LaTeX Beamer source `slides.tex`, figures from A1 and app screenshots in
`figures/`). The slides follow the order of the A2 requirements (§1.1 → §3); each part starts from a
picture of the A1 survey or EERD, then the code is opened and run live in the app. The appendix holds the
full FD table, the relational schema and the A1 rule map. Rebuild with
`cd presentation && xelatex slides && xelatex slides`.

## Project structure

```text
sql/           01_schema.sql, 02_seed.sql, 03_programmability.sql, reset_demo.sh
tests/         test_<section>_*.sql (8 files, one per object group, print PASS/FAIL), run_all.sh
app/           run.py, db.py, routes/ (auth, orders, account, analytics), templates/, static/
presentation/  slides.tex, slides.pdf, figures/
```

## Team assignment


| Member                        | Student ID | Part                      | SQL objects (`03_programmability.sql`)                                                                                                                                                                                                                             | UI                                         | Test                                                             |
| ------------------------------- | ------------ | --------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------- | ------------------------------------------------------------------ |
| **A** · Võ Minh Trí        | 2453323    | §2.1 + §3.1             | `sp_Order_Create`, `sp_Order_UpdateDetails`, `sp_Order_UpdateLifecycle`, `sp_Order_Delete`, §1.1 C6/C7 triggers (`trg_Order_BeforeUpdate_Lifecycle`, `trg_Order_BeforeInsert_Canceller`, `trg_PathPoint_*`, `trg_ProofPhoto_*`), `_geocode`, `fn_EstimateRouteKm` | New order, Order detail                    | `test_2_1_order_crud.sql`                                        |
| **B** · Lê Minh Nhật       | 2452891    | §1.2 + §2.2.2           | `_order_reprice`, `trg_OrderReq_*`, `_sync_account_balance`, `trg_Txn_*` (incl. C11 ledger owner), §1.1 C5 triggers, `sp_Wallet_TopUp`                                                                                                                            | My account (customer)                      | `test_2_2_2_derived_fee.sql`                                     |
| **C** · Nguyễn Trọng Nhân | 2452883    | §2.2.1 + §2.4.2         | `_assert_driver_eligibility`, `trg_Order_*_DriverEligibility`, `trg_Operation_*`, `fn_EvaluateFleetCompliance`, `sp_Driver_SetWorkStatus`                                                                                                                          | My account (driver), Drivers               | `test_2_2_1_c8_trigger.sql`, `test_2_4_2_fleet_compliance.sql`   |
| **D** · Dương Minh Nhật   | 2452889    | §1.1 + §2.3.1 + §3.2   | `01_schema.sql` (keys from the FD analysis), `sp_Order_SearchDetailed`, §1.1 triggers for C10, account subclasses and C12                                                                                                                                         | Sign-in, Orders list                       | `test_2_3_1_search.sql`, `test_1_1_a1_rules.sql`                 |
| **E** · Trần Thế Nhân     | 2452886    | §2.3.2 + §2.4.1 + §3.3 | `sp_Service_RevenueAndDriverKPI`, `fn_CalculateDriverNetSettlement`                                                                                                                                                                                                | Analytics; `db.py`, reset and test scripts | `test_2_3_2_service_kpi.sql`, `test_2_4_1_driver_settlement.sql` |

## Notes

- Seed IDs: customers 1–5 and 16–18, drivers 6–10, staff 11–15, orders 101–109. `OrderID` and `TxnID` are
  `AUTO_INCREMENT`, so new orders start at 110.
- Tests pin dates where needed (C8 runs on 2026-11-26, fleet tests pass a reference date), so results do
  not depend on the day they are run.
