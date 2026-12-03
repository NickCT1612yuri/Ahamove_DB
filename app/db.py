"""MySQL access for the Flask app.

One connection per request, closed on teardown. Autocommit is on because every
write is a stored procedure that runs its own transaction; plain SELECTs only
feed dropdowns and detail panels. Each procedure / function call is recorded in
g.sql_log so the page footer can show exactly what reached the database.
"""

from __future__ import annotations

from typing import Any

import mysql.connector
from flask import g, session

from config import Config


class DBError(Exception):
    """A database error; str(err) is the message to show (SIGNAL text for business rules)."""


def _connection():
    if "db" not in g:
        try:
            g.db = mysql.connector.connect(
                host=Config.MYSQL_HOST,
                port=Config.MYSQL_PORT,
                user=Config.MYSQL_USER,
                password=Config.MYSQL_PASSWORD,
                database=Config.MYSQL_DATABASE,
                charset="utf8mb4",
                collation="utf8mb4_0900_ai_ci",
                autocommit=True,
            )
        except mysql.connector.Error as exc:
            raise DBError(
                f"Cannot connect to MySQL ({exc.msg}). Check .env and load the sql/ scripts."
            ) from exc
    return g.db


def close(_exc: BaseException | None = None) -> None:
    conn = g.pop("db", None)
    if conn is not None:
        conn.close()


def _run(work):
    cursor = _connection().cursor(dictionary=True)
    try:
        return work(cursor)
    except mysql.connector.Error as exc:
        raise DBError(exc.msg) from exc
    finally:
        cursor.close()


def _literal(value: Any) -> str:
    if value is None:
        return "NULL"
    if isinstance(value, (int, float)):
        return str(value)
    return "'" + str(value).replace("'", "''") + "'"


def _log(sql: str) -> None:
    g.setdefault("sql_log", []).append(sql)


def call_proc(name: str, *args: Any) -> list[dict]:
    """CALL a stored procedure and return the rows of all its result sets."""
    _log(f"CALL {name}({', '.join(map(_literal, args))})")

    def work(cursor):
        cursor.callproc(name, args)
        return [row for result in cursor.stored_results() for row in result.fetchall()]

    return _run(work)


def call_function(name: str, *args: Any) -> Any:
    """SELECT a stored function and return its value."""
    _log(f"SELECT {name}({', '.join(map(_literal, args))})")
    placeholders = ", ".join(["%s"] * len(args))
    return query(f"SELECT {name}({placeholders}) AS result", *args)[0]["result"]


def query(sql: str, *params: Any) -> list[dict]:
    """Run a read-only SELECT."""

    def work(cursor):
        cursor.execute(sql, params)
        return cursor.fetchall()

    return _run(work)


def keep_log_for_next_page() -> None:
    """Carry this request's SQL log across a redirect (Post/Redirect/Get)."""
    session["sql_log"] = g.get("sql_log", [])


def page_log() -> list[str]:
    return session.pop("sql_log", []) + g.get("sql_log", [])
