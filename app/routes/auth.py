"""Sign-in by phone number or e-mail (no password: ACCOUNT from A1 has none).

The signed-in account is the actor of every procedure call, so its role decides
what the screens offer:
  CUSTOMER  own orders: create, edit, special requests, cancel, delete, rate
  DRIVER    accept open orders (C8 trigger), withdraw, start, complete own trips
  STAFF     all orders: cancel (CANCEL_ORDER) and delete (SUPERVISE_ORDER)
The database still checks every rule; the UI only hides buttons that never apply.
"""

from __future__ import annotations

import re

from flask import Blueprint, flash, g, redirect, render_template, request, session, url_for

import db

bp = Blueprint("auth", __name__)

PHONE = re.compile(r"^0[0-9]{9}$")
EMAIL = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
PUBLIC_ENDPOINTS = {"auth.login", "static"}


@bp.before_app_request
def require_login():
    g.user = session.get("user")
    if g.user is None and request.endpoint not in PUBLIC_ENDPOINTS:
        return redirect(url_for("auth.login"))
    return None


@bp.route("/login", methods=["GET", "POST"])
def login():
    identifier = request.form.get("identifier", "").strip()
    if request.method == "POST":
        if not (PHONE.match(identifier) or EMAIL.match(identifier)):
            flash("Enter a phone number (0xxxxxxxxx) or an e-mail address.", "danger")
        else:
            found = db.query(
                "SELECT AccountID, Name, AccountType, AccountStatus, PhoneNumber FROM ACCOUNT"
                " WHERE PhoneNumber = %s OR Email = %s",
                identifier, identifier.lower(),
            )
            if not found:
                flash("No account found.", "danger")
            elif found[0]["AccountStatus"] != "ACTIVE":
                flash(f"This account is {found[0]['AccountStatus']}.", "danger")
            else:
                a = found[0]
                session["user"] = {"id": a["AccountID"], "name": a["Name"],
                                   "type": a["AccountType"], "phone": a["PhoneNumber"]}
                return redirect(url_for("orders.list_orders"))

    return render_template("login.html", identifier=identifier)


@bp.post("/logout")
def logout():
    session.clear()
    return redirect(url_for("auth.login"))
