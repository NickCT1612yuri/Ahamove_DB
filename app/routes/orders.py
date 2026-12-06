"""Orders.

§3.2  GET  /orders                   list via sp_Order_SearchDetailed (+ row actions)
§3.1  GET/POST /orders/new           create via sp_Order_Create
      GET  /orders/<id>              detail: fee breakdown, route, ledger, actions
      POST /orders/<id>/edit         sp_Order_UpdateDetails (details + special requests)
      POST /orders/<id>/action       sp_Order_UpdateLifecycle / sp_Order_Delete

The signed-in account (routes/auth.py) is the actor of every call. Customers
only see their own orders; drivers and staff see all of them.
"""

from __future__ import annotations

import json

from flask import Blueprint, flash, g, redirect, render_template, request, url_for

import db

bp = Blueprint("orders", __name__)

STATUSES = ("IDLE", "ASSIGNING", "ACCEPTED", "IN_PROCESS", "COMPLETED", "CANCELLED")
OPEN = ("IDLE", "ASSIGNING")   # waiting for a driver
PAYMENTS = ("BALANCE", "CASH", "CASH_BY_RECIPIENT")
SORTS = {
    "CREATED_DESC": "Newest first",
    "CREATED_ASC": "Oldest first",
    "FEE_DESC": "Highest fee",
    "FEE_ASC": "Lowest fee",
    "DISTANCE_ASC": "Shortest distance",
}
FILTERS = ("city", "status", "payment", "phone", "from_date", "to_date", "sort")


# --------------------------------------------------------------------------- helpers

def _int(value: str | None) -> int | None:
    try:
        return int(value)
    except (TypeError, ValueError):
        return None


def _float(value: str | None) -> float | None:
    try:
        return float(value)
    except (TypeError, ValueError):
        return None


def _text(value: str | None) -> str | None:
    value = (value or "").strip()
    return value or None


def _datetime(value: str | None) -> str | None:
    """'2026-12-31T09:00' from <input type=datetime-local> → MySQL DATETIME text."""
    value = _text(value)
    return value.replace("T", " ") if value else None


def _safe_next(default: str) -> str:
    target = request.form.get("next", "")
    return target if target.startswith("/") and not target.startswith("//") else default


def _attempt(proc: str, *args, success: str | None = None) -> bool:
    """Call a write procedure; flash its SIGNAL text on failure, `success` otherwise."""
    try:
        db.call_proc(proc, *args)
    except db.DBError as err:
        flash(str(err), "danger")
        return False
    finally:
        db.keep_log_for_next_page()
    if success:
        flash(success, "success")
    return True


def _is_customer() -> bool:
    return g.user["type"] == "CUSTOMER"


def _may_see(order: dict) -> bool:
    """A customer sees their own orders; a driver sees open orders and their own; staff see all."""
    if _is_customer():
        return order["CustomerID"] == g.user["id"]
    if g.user["type"] == "DRIVER":
        return order["Status"] in OPEN or order["DriverID"] == g.user["id"]
    return True


def _visible(order_id: int) -> bool:
    """The order still exists and the signed-in account may open it."""
    rows = db.query("SELECT CustomerID, DriverID, Status FROM `ORDER` WHERE OrderID = %s", order_id)
    return bool(rows) and _may_see(rows[0])


def _wallet() -> dict | None:
    """Balance and credit of the signed-in customer."""
    if not _is_customer():
        return None
    return db.query("SELECT Balance, CreditLimit FROM CUSTOMER WHERE AccountID = %s", g.user["id"])[0]


def _promo(value: str | None) -> str | None:
    """The code the customer typed; MySQL reports an unknown or expired code (C13)."""
    code = _text(value)
    return code.upper() if code else None


# --------------------------------------------------------------------------- §3.2 list

@bp.get("/")
def home():
    return redirect(url_for("orders.list_orders"))


@bp.get("/orders")
def list_orders():
    f = {key: request.args.get(key, "").strip() for key in FILTERS}
    f["sort"] = f["sort"] if f["sort"] in SORTS else "CREATED_DESC"
    if _is_customer():
        f["phone"] = g.user["phone"]   # phone numbers are unique: only this customer's orders
    elif g.user["type"] == "DRIVER":
        f["phone"] = ""                # drivers do not search customers
    rows = []
    try:
        rows = db.call_proc(
            "sp_Order_SearchDetailed",
            f["city"] or None, f["status"] or None, f["payment"] or None, f["phone"] or None,
            f["from_date"] or None, f["to_date"] or None, f["sort"],
        )
    except db.DBError as err:
        flash(str(err), "danger")
    return render_template(
        "orders_list.html",
        rows=[o for o in rows if _may_see(o)], f=f, statuses=STATUSES, payments=PAYMENTS, sorts=SORTS,
        cities=db.query("SELECT CityID, CityName FROM CITY ORDER BY CityName"),
        wallet=_wallet(),
    )


# --------------------------------------------------------------------------- §3.1 create

@bp.route("/orders/new", methods=["GET", "POST"])
def new_order():
    if not _is_customer():
        flash("Only customers can place orders.", "warning")
        return redirect(url_for("orders.list_orders"))
    form = request.form
    if request.method == "POST":
        dropoffs = [
            {"address": a.strip(), "name": n.strip(), "mobile": m.strip(), "cod": 0 if not c.strip() else _int(c)}
            for a, n, m, c in zip(
                form.getlist("drop_address"), form.getlist("drop_name"),
                form.getlist("drop_mobile"), form.getlist("drop_cod"),
            )
        ]
        city, _, group = form.get("service", "").partition("/")
        try:
            created = db.call_proc(
                "sp_Order_Create",
                g.user["id"], city or None, group or None, form.get("payment_method"),
                None, _float(form.get("weight")),   # distance: estimated by MySQL from the addresses
                _promo(form.get("promo_code")), _datetime(form.get("scheduled_at")),
                _text(form.get("pickup_address")), _text(form.get("pickup_name")), _text(form.get("pickup_mobile")),
                json.dumps(dropoffs, ensure_ascii=False),
            )[0]
        except db.DBError as err:
            flash(str(err), "danger")
        else:
            flash(f"Order #{created['OrderID']} created: {created['Distance']} km, {created['TotalFee']:,} ₫.", "success")
            db.keep_log_for_next_page()
            return redirect(url_for("orders.order_detail", order_id=created["OrderID"]))
    else:
        dropoffs = [{"address": "", "name": "", "mobile": "", "cod": 0}]

    return render_template(
        "order_new.html",
        form=form, dropoffs=dropoffs, payments=PAYMENTS,
        wallet=_wallet(),
        services=db.query(
            "SELECT s.CityID, s.GroupCode, s.SvcName, s.BaseFee, s.PerKmFee, s.StopFee, s.MaxStops, s.MaxCOD"
            " FROM SERVICE s ORDER BY s.CityID = 'SGN' DESC, s.CityID, s.GroupCode"
        ),
    )


# --------------------------------------------------------------------------- §3.1 detail / edit

@bp.get("/orders/<int:order_id>")
def order_detail(order_id: int):
    found = db.query(
        "SELECT o.*, s.SvcName, s.CommissionRate, ca.Name AS CustomerName, ca.PhoneNumber AS CustomerPhone,"
        " cu.Balance AS CustomerBalance, cu.CreditLimit AS CustomerCredit, da.Name AS DriverName,"
        " cb.Name AS CancelledByName"
        " FROM `ORDER` o"
        " JOIN SERVICE s ON s.CityID = o.CityID AND s.GroupCode = o.GroupCode"
        " JOIN CUSTOMER cu ON cu.AccountID = o.CustomerID"
        " JOIN ACCOUNT ca ON ca.AccountID = o.CustomerID"
        " LEFT JOIN ACCOUNT da ON da.AccountID = o.DriverID"
        " LEFT JOIN ACCOUNT cb ON cb.AccountID = o.CancelledBy"
        " WHERE o.OrderID = %s",
        order_id,
    )
    if not found:
        flash(f"Order #{order_id} not found.", "warning")
        return redirect(url_for("orders.list_orders"))
    order = found[0]
    if not _may_see(order):
        flash(f"Order #{order_id} is not available to you.", "warning")
        return redirect(url_for("orders.list_orders"))
    return render_template(
        "order_detail.html",
        o=order,
        editable=order["Status"] in ("IDLE", "ASSIGNING") and order["CustomerID"] == g.user["id"],
        points=db.query(
            "SELECT * FROM PATH_POINT WHERE OrderID = %s ORDER BY SeqNo",
            order_id,
        ),
        requests=db.query(
            "SELECT r.RequestCode, sp.ReqName, r.Quantity, sr.Price, sr.Price * r.Quantity AS Subtotal"
            " FROM ORDER_REQUEST r JOIN SPECIAL_REQUEST sp ON sp.RequestCode = r.RequestCode"
            " JOIN SERVICE_REQUEST sr ON sr.CityID = %s AND sr.GroupCode = %s AND sr.RequestCode = r.RequestCode"
            " WHERE r.OrderID = %s ORDER BY r.RequestCode",
            order["CityID"], order["GroupCode"], order_id,
        ),
        offered=db.query(
            "SELECT sr.RequestCode, sp.ReqName, sp.RequestType, sr.Price, sr.MaxInput,"
            " IFNULL(r.Quantity, 0) AS Quantity"
            " FROM SERVICE_REQUEST sr JOIN SPECIAL_REQUEST sp ON sp.RequestCode = sr.RequestCode"
            " LEFT JOIN ORDER_REQUEST r ON r.OrderID = %s AND r.RequestCode = sr.RequestCode"
            " WHERE sr.CityID = %s AND sr.GroupCode = %s ORDER BY sr.RequestCode",
            order_id, order["CityID"], order["GroupCode"],
        ),
        ledger=db.query(
            "SELECT t.TxnID, t.TxnType, t.Amount, t.CreatedAt, t.SeqNo, a.AccountID, a.Name, a.AccountType"
            " FROM TRANSACTION t JOIN ACCOUNT a ON a.AccountID = t.AccountID"
            " WHERE t.OrderID = %s ORDER BY t.TxnID",
            order_id,
        ),
    )


@bp.post("/orders/<int:order_id>/edit")
def edit_order(order_id: int):
    form = request.form
    requests = [  # one entry per offered request; qty 0 removes it, a bad value is reported by MySQL
        {"code": code, "qty": 0 if not form.get(f"qty_{code}", "").strip() else _int(form.get(f"qty_{code}"))}
        for code in form.getlist("request_code")
    ]
    _attempt(
        "sp_Order_UpdateDetails",
        order_id, g.user["id"],
        None, _float(form.get("weight")),   # NULL keeps the route's distance
        _promo(form.get("promo_code")), _datetime(form.get("scheduled_at")),
        json.dumps(requests),
        success=f"Order #{order_id} updated.",
    )
    return redirect(url_for("orders.order_detail", order_id=order_id))


# --------------------------------------------------------------------------- life cycle + delete

@bp.post("/orders/<int:order_id>/action")
def order_action(order_id: int):
    form = request.form
    action = form.get("action", "")
    actor = g.user["id"]
    detail_url = url_for("orders.order_detail", order_id=order_id)
    target = _safe_next(detail_url)

    if action == "DELETE":
        _attempt("sp_Order_Delete", order_id, actor, success=f"Order #{order_id} deleted.")
    elif _attempt(
        "sp_Order_UpdateLifecycle",
        order_id, action, actor, _text(form.get("reason")),
        _int(form.get("stars")), _text(form.get("comment")),
    ):
        status = db.query("SELECT Status FROM `ORDER` WHERE OrderID = %s", order_id)[0]["Status"]
        flash(f"Order #{order_id} rated." if action == "RATE_ORDER" else f"Order #{order_id} is now {status}.", "success")
    if target == detail_url and not _visible(order_id):
        target = url_for("orders.list_orders")   # deleted, or not this customer's order
    return redirect(target)
