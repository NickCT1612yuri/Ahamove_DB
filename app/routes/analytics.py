"""§3.3 Analytics & function tester — KPI proc + both §2.4 functions."""

from datetime import date

from flask import Blueprint, flash, g, render_template, request

import db

bp = Blueprint("analytics", __name__)


@bp.route("/analytics", methods=["GET", "POST"])
def analytics_screen():
    kpi_rows = []
    settlement = None
    fleet = None
    error = None
    fleet_owner_id = "1"
    fleet_reference_date = "2026-11-05"

    if request.method == "POST":
        panel = request.form.get("panel", "kpi")

        if panel == "kpi":
            city = request.form.get("city_id") or None
            start = request.form.get("start_date")
            end = request.form.get("end_date")
            min_orders = request.form.get("min_completed_orders", type=int) or 0
            min_revenue = request.form.get("min_gross_revenue", type=int) or 0
            g.last_sql = (
                f"CALL sp_Service_RevenueAndDriverKPI({city!r}, {start!r}, {end!r}, "
                f"{min_orders}, {min_revenue})"
            )
            kpi_rows, error = db.call_proc(
                "sp_Service_RevenueAndDriverKPI",
                [city, start, end, min_orders, min_revenue],
            )
        elif panel == "settlement":
            driver_id = request.form.get("driver_id", type=int)
            start = request.form.get("start_datetime")
            end = request.form.get("end_datetime")
            g.last_sql = (
                f"SELECT fn_CalculateDriverNetSettlement({driver_id}, {start!r}, {end!r})"
            )
            settlement, error = db.call_function(
                "SELECT fn_CalculateDriverNetSettlement(%s, %s, %s) AS result",
                (driver_id, start, end),
            )
        elif panel == "fleet":
            fleet_owner_id = request.form.get("owner_id", "")
            fleet_reference_date = request.form.get("reference_date", "")
            owner_id = request.form.get("owner_id", type=int)
            try:
                ref_date = date.fromisoformat(fleet_reference_date)
            except ValueError:
                ref_date = None

            if owner_id is None or not 1 <= owner_id <= 2147483647:
                error = "[Fleet_Input] Enter a positive OwnerID (up to 2147483647)."
            elif ref_date is None or ref_date.year < 1000:
                error = "[Fleet_Input] Enter a valid reference date (year 1000 or later)."
            else:
                g.last_sql = f"SELECT fn_EvaluateFleetCompliance({owner_id}, '{ref_date}')"
                fleet, error = db.call_function(
                    "SELECT fn_EvaluateFleetCompliance(%s, %s) AS result",
                    (owner_id, ref_date),
                )
                if isinstance(fleet, str) and fleet.startswith("[Fleet_Input]"):
                    error = fleet
                    fleet = None

        if error:
            flash(error, "danger")

    return render_template(
        "analytics.html",
        kpi_rows=kpi_rows,
        settlement=settlement,
        fleet=fleet,
        fleet_owner_id=fleet_owner_id,
        fleet_reference_date=fleet_reference_date,
        error=error,
    )
