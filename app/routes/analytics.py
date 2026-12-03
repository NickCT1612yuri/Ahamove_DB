"""§3.3 Analytics (staff only): sp_Service_RevenueAndDriverKPI (§2.3.2) and both §2.4 functions.

Each panel is a GET form; panels not submitted show their default inputs, so the
page always demonstrates all three objects.
"""

from __future__ import annotations

from datetime import date

from flask import Blueprint, abort, g, render_template, request

import db

bp = Blueprint("analytics", __name__)

DEFAULTS = {
    "city": "", "start": "2026-10-01", "end": date.today().isoformat(),
    "min_orders": "1", "min_revenue": "0",
    "driver": "6", "s_start": "2026-10-01", "s_end": date.today().isoformat(),
    "owner": "1", "ref_date": date.today().isoformat(),
}


def _int(value: str) -> int | None:
    try:
        return int(value)
    except ValueError:
        return None


def _run(work):
    """(result, error): business errors come back as SIGNAL text or as a '[...' string."""
    try:
        result = work()
    except db.DBError as err:
        return None, str(err)
    if isinstance(result, str) and result.startswith("["):
        return None, result
    return result, None


@bp.get("/analytics")
def analytics():
    if g.user["type"] != "STAFF":
        abort(403)   # management reports; a driver sees their own settlement on My account
    f = {key: request.args.get(key, default).strip() for key, default in DEFAULTS.items()}

    kpi, kpi_error = _run(lambda: db.call_proc(
        "sp_Service_RevenueAndDriverKPI",
        f["city"] or None, f["start"] or None, f["end"] or None,
        _int(f["min_orders"] or "0"), _int(f["min_revenue"] or "0"),
    ))
    settlement, settlement_error = _run(lambda: db.call_function(
        "fn_CalculateDriverNetSettlement", _int(f["driver"]), f["s_start"] or None, f["s_end"] or None,
    ))
    fleet, fleet_error = _run(lambda: db.call_function(
        "fn_EvaluateFleetCompliance", _int(f["owner"]), f["ref_date"] or None,
    ))

    return render_template(
        "analytics.html",
        f=f,
        kpi=kpi or [], kpi_error=kpi_error,
        settlement=settlement.split(" | ") if settlement else [], settlement_error=settlement_error,
        fleet=fleet.split(" | ") if fleet else [], fleet_error=fleet_error,
        cities=db.query("SELECT CityID, CityName FROM CITY ORDER BY CityName"),
        drivers=db.query(
            "SELECT d.AccountID, a.Name FROM DRIVER d JOIN ACCOUNT a ON a.AccountID = d.AccountID"
            " ORDER BY d.AccountID"
        ),
        owners=db.query(
            "SELECT o.OwnerID, COALESCE(a.Name, p.LegalName) AS Name"
            " FROM OWNER o"
            " LEFT JOIN DRIVER d ON d.OwnerID = o.OwnerID LEFT JOIN ACCOUNT a ON a.AccountID = d.AccountID"
            " LEFT JOIN PARTNER p ON p.OwnerID = o.OwnerID ORDER BY o.OwnerID"
        ),
    )
