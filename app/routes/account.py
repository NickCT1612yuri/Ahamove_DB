"""My account (every role) and the driver directory (staff).

GET  /account              profile of the signed-in account
POST /account/topup        customer: sp_Wallet_TopUp (TRANSACTION trigger → Balance)
POST /account/status       driver:   sp_Driver_SetWorkStatus (ONLINE / OFFLINE)
GET  /drivers              staff: every driver with status, papers and active order
GET  /drivers/<id>         staff: one driver's profile (same panel as the driver sees)

Everything here is read with SELECTs except the two procedure calls above.
"""

from __future__ import annotations

from flask import Blueprint, abort, flash, g, redirect, render_template, request, url_for

import db

bp = Blueprint("account", __name__)

def _require(role: str) -> None:
    if g.user["type"] != role:
        abort(403)


def _attempt(proc: str, *args, success: str) -> None:
    try:
        db.call_proc(proc, *args)
    except db.DBError as err:
        flash(str(err), "danger")
    else:
        flash(success, "success")
    finally:
        db.keep_log_for_next_page()


# --------------------------------------------------------------------------- profiles

def _ledger(account_id: int) -> list[dict]:
    return db.query(
        "SELECT TxnID, TxnType, Amount, CreatedAt, OrderID, SeqNo FROM TRANSACTION"
        " WHERE AccountID = %s ORDER BY CreatedAt DESC, TxnID DESC LIMIT 15",
        account_id,
    )


def _customer_profile(account_id: int) -> dict:
    info = db.query(
        "SELECT a.AccountID, a.Name, a.PhoneNumber, a.Email, a.AccountStatus,"
        " c.Balance, c.CreditLimit, c.RoleName, p.LegalName AS PartnerName,"
        " c.ParentID, pa.Name AS ParentName"
        " FROM CUSTOMER c JOIN ACCOUNT a ON a.AccountID = c.AccountID"
        " LEFT JOIN PARTNER p ON p.PartnerID = c.PartnerID"
        " LEFT JOIN ACCOUNT pa ON pa.AccountID = c.ParentID"
        " WHERE c.AccountID = %s",
        account_id,
    )[0]
    info["ledger"] = _ledger(account_id)
    return info


def driver_profile(driver_id: int) -> dict | None:
    found = db.query(
        "SELECT a.AccountID, a.Name, a.PhoneNumber, a.Email, a.AccountStatus,"
        " d.NationalID, d.WorkStatus, d.VerifiedAt, v.Name AS VerifiedByName,"
        " d.AvgRating, d.Balance, d.CreditLimit,"
        " (SELECT MIN(o.OrderID) FROM `ORDER` o"
        "   WHERE o.DriverID = d.AccountID AND o.Status IN ('ACCEPTED', 'IN_PROCESS')) AS ActiveOrder,"
        " (SELECT COUNT(*) FROM `ORDER` o WHERE o.DriverID = d.AccountID AND o.Status = 'COMPLETED') AS Completed"
        " FROM DRIVER d JOIN ACCOUNT a ON a.AccountID = d.AccountID"
        " LEFT JOIN ACCOUNT v ON v.AccountID = d.VerifiedBy"
        " WHERE d.AccountID = %s",
        driver_id,
    )
    if not found:
        return None
    p = found[0]
    p["operations"] = db.query(
        "SELECT op.CityID, op.GroupCode, s.SvcName, s.RequiredVehicleType, op.OpStatus,"
        " op.PlateNumber, ve.VehicleType, ve.LoadCapacity, ow.OwnerType,"
        " COALESCE(oa.Name, pt.LegalName) AS OwnerName"
        " FROM OPERATION op"
        " JOIN SERVICE s ON s.CityID = op.CityID AND s.GroupCode = op.GroupCode"
        " JOIN VEHICLE ve ON ve.PlateNumber = op.PlateNumber"
        " JOIN OWNER ow ON ow.OwnerID = ve.OwnerID"
        " LEFT JOIN DRIVER od ON od.OwnerID = ow.OwnerID LEFT JOIN ACCOUNT oa ON oa.AccountID = od.AccountID"
        " LEFT JOIN PARTNER pt ON pt.OwnerID = ow.OwnerID"
        " WHERE op.DriverID = %s ORDER BY op.OpStatus, op.CityID, op.GroupCode",
        driver_id,
    )
    p["docs"] = db.query(
        "SELECT vd.PlateNumber, vd.DocType, vd.DocNumber, vd.ExpiryDate,"
        " DATEDIFF(vd.ExpiryDate, CURDATE()) AS DaysLeft"
        " FROM VEHICLE_DOC vd"
        " WHERE vd.PlateNumber IN (SELECT PlateNumber FROM OPERATION WHERE DriverID = %s)"
        " ORDER BY vd.ExpiryDate",
        driver_id,
    )
    p["ledger"] = _ledger(driver_id)
    return p


# --------------------------------------------------------------------------- routes

@bp.get("/account")
def account():
    kind = g.user["type"]
    if kind == "CUSTOMER":
        return render_template("account.html", c=_customer_profile(g.user["id"]))
    if kind == "DRIVER":
        return render_template("account.html", p=driver_profile(g.user["id"]), own=True)
    staff = db.query(
        "SELECT a.AccountID, a.Name, a.PhoneNumber, a.Email, s.Position,"
        " GROUP_CONCAT(sp.Permission ORDER BY sp.Permission SEPARATOR ', ') AS Permissions"
        " FROM STAFF s JOIN ACCOUNT a ON a.AccountID = s.AccountID"
        " LEFT JOIN STAFF_PERMISSION sp ON sp.StaffID = s.AccountID"
        " WHERE s.AccountID = %s GROUP BY a.AccountID, a.Name, a.PhoneNumber, a.Email, s.Position",
        g.user["id"],
    )[0]
    return render_template("account.html", s=staff)


@bp.post("/account/topup")
def topup():
    _require("CUSTOMER")
    raw = request.form.get("amount", "").strip()
    amount = int(raw) if raw.isdigit() else None
    _attempt("sp_Wallet_TopUp", g.user["id"], amount,
             success=f"Topped up {amount or 0:,} ₫.")
    return redirect(url_for("account.account"))


@bp.post("/account/status")
def set_status():
    _require("DRIVER")
    status = request.form.get("status")
    _attempt("sp_Driver_SetWorkStatus", g.user["id"], status, success=f"You are now {status}.")
    return redirect(request.form.get("next") or url_for("account.account"))


@bp.get("/drivers")
def drivers():
    _require("STAFF")
    rows = db.query(
        "SELECT d.AccountID, a.Name, a.PhoneNumber, a.AccountStatus, d.WorkStatus,"
        " d.VerifiedBy IS NOT NULL AS Verified, d.AvgRating, d.Balance,"
        " (SELECT GROUP_CONCAT(CONCAT(op.CityID, '/', op.GroupCode, ' · ', op.PlateNumber) SEPARATOR '; ')"
        "   FROM OPERATION op WHERE op.DriverID = d.AccountID AND op.OpStatus = 'ACTIVE') AS Operations,"
        " (SELECT MIN(DATEDIFF(vd.ExpiryDate, CURDATE())) FROM VEHICLE_DOC vd"
        "   JOIN OPERATION op ON op.PlateNumber = vd.PlateNumber"
        "   WHERE op.DriverID = d.AccountID AND op.OpStatus = 'ACTIVE') AS DaysLeft,"
        " (SELECT MIN(o.OrderID) FROM `ORDER` o"
        "   WHERE o.DriverID = d.AccountID AND o.Status IN ('ACCEPTED', 'IN_PROCESS')) AS ActiveOrder"
        " FROM DRIVER d JOIN ACCOUNT a ON a.AccountID = d.AccountID ORDER BY d.AccountID"
    )
    return render_template("drivers.html", rows=rows)


@bp.get("/drivers/<int:driver_id>")
def driver_detail(driver_id: int):
    _require("STAFF")
    p = driver_profile(driver_id)
    if p is None:
        flash(f"Driver #{driver_id} not found.", "warning")
        return redirect(url_for("account.drivers"))
    return render_template("account.html", p=p, own=False)
