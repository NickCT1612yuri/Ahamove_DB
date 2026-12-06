from flask import Flask, flash, g, redirect, render_template, url_for

import db
from config import Config

STATUS_COLORS = {
    "IDLE": "secondary",
    "ASSIGNING": "info",
    "ACCEPTED": "primary",
    "IN_PROCESS": "warning",
    "COMPLETED": "success",
    "CANCELLED": "danger",
}


# Payment methods (C3) as customers read them.
PAYMENT_LABELS = {"BALANCE": "Wallet balance", "CASH": "Cash by sender", "CASH_BY_RECIPIENT": "Cash by recipient"}


# Vehicle paper alert levels (C9) → Bootstrap colours.
LEVEL_COLORS = {"OK": "success", "REMINDER": "info", "ALARM": "warning", "URGENT": "danger", "EXPIRED": "dark"}


def create_app() -> Flask:
    app = Flask(__name__)
    app.config.from_object(Config)
    app.teardown_appcontext(db.close)

    from routes.account import bp as account_bp
    from routes.analytics import bp as analytics_bp
    from routes.auth import bp as auth_bp
    from routes.orders import bp as orders_bp

    app.register_blueprint(auth_bp)
    app.register_blueprint(orders_bp)
    app.register_blueprint(account_bp)
    app.register_blueprint(analytics_bp)

    @app.template_filter("vnd")
    def vnd(value) -> str:
        return "—" if value is None else f"{int(value):,} ₫"  # no-break space keeps "₫" on the line

    @app.context_processor
    def globals_for_templates():
        return {"status_colors": STATUS_COLORS, "level_colors": LEVEL_COLORS, "payment_labels": PAYMENT_LABELS, "sql_log": db.page_log(), "user": g.get("user")}

    @app.errorhandler(403)
    def wrong_role(_err):
        flash("Not available for your role.", "warning")
        return redirect(url_for("orders.list_orders"))

    @app.errorhandler(db.DBError)
    def database_unavailable(err):
        return render_template("error.html", message=str(err)), 500

    return app
