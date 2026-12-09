"""Database layer for the Full Price Books dashboard.

All MySQL access lives here so app.py only deals with the UI.
The dashboard is read-only: the only statements sent to the server are
SELECTs and CALL sp_revenue_report (which only reads).

Errors are logged server-side with full details, but callers only ever see
DatabaseError / SecretsNotConfigured with a short, safe message, because
PyMySQL error text includes the server host name and the page is public.
"""

import logging
from datetime import date
from decimal import Decimal

import certifi
import pandas as pd
import pymysql
import streamlit as st

log = logging.getLogger("full_price_books.db")

CACHE_TTL = 60  # seconds; data shown is at most a minute old

# Columns each helper always returns, even when the query has no rows
SALES_COLUMNS = ["isbn", "book_name", "authors", "genres", "publisher_name",
                 "buy_price", "copies_sold", "unique_customers", "revenue",
                 "stock", "average_rating", "review_count"]
STOCK_COLUMNS = ["isbn", "book_name", "publisher_name", "stock", "buy_price"]
HISTORY_COLUMNS = ["changed_at", "isbn", "book_name", "old_price", "new_price"]
REPORT_COLUMNS = ["order_id", "purchase_date", "customer_name", "books_sold", "order_total"]


class DatabaseError(Exception):
    """A query failed. The message is safe to show on the public page."""


class SecretsNotConfigured(DatabaseError):
    """The [mysql] block in st.secrets is missing or incomplete."""


# ---------------------------------------------------------------------
# Connection
# ---------------------------------------------------------------------
REQUIRED_KEYS = ("host", "user", "password", "database")


def get_config() -> dict:
    """Read the [mysql] secrets block, or raise SecretsNotConfigured."""
    try:
        cfg = dict(st.secrets["mysql"])
    except Exception:  # no secrets.toml at all, or no [mysql] section
        log.warning("st.secrets has no [mysql] section")
        raise SecretsNotConfigured("Database secrets are not configured.") from None
    missing = [k for k in REQUIRED_KEYS if not cfg.get(k)]
    if missing:
        log.warning("st.secrets[mysql] is missing keys: %s", missing)
        raise SecretsNotConfigured("Database secrets are not configured.")
    return cfg


def connect():
    """Open a new TLS connection to Azure MySQL using st.secrets."""
    cfg = get_config()
    try:
        return pymysql.connect(
            host=cfg["host"],
            port=int(cfg.get("port", 3306)),
            user=cfg["user"],
            password=cfg["password"],
            database=cfg["database"],
            ssl={"ca": certifi.where()},  # Azure MySQL requires TLS
            cursorclass=pymysql.cursors.DictCursor,
            connect_timeout=10,
            read_timeout=30,
        )
    except Exception:
        log.exception("Could not connect to MySQL")
        raise DatabaseError("Could not connect to the database.") from None


# ---------------------------------------------------------------------
# Pure helpers (no Streamlit, no network: easy to unit test)
# ---------------------------------------------------------------------
def to_frame(rows) -> pd.DataFrame:
    """Turn DictCursor rows into a DataFrame with Decimal columns as floats.

    MySQL DECIMAL and SUM() values come back as decimal.Decimal, which
    pandas stores as 'object' and the charts cannot plot.
    """
    df = pd.DataFrame(list(rows or []))
    for col in df.columns:
        if df[col].dtype == object and df[col].map(lambda v: isinstance(v, Decimal)).any():
            df[col] = pd.to_numeric(df[col], errors="coerce").astype(float)
    return df


def ensure_columns(df: pd.DataFrame, columns) -> pd.DataFrame:
    """Make sure df has the given columns (an empty fetchall has none)."""
    for col in columns:
        if col not in df.columns:
            df[col] = pd.Series(dtype=object)
    return df


def _check_read_only(sql: str) -> None:
    """Refuse anything that is not a SELECT (guards against typos)."""
    first = sql.lstrip().split(None, 1)[0].upper() if sql.strip() else ""
    if first not in ("SELECT", "WITH"):
        raise ValueError("The dashboard only runs SELECT statements.")


def run_select(conn, sql: str, params: tuple = ()) -> pd.DataFrame:
    """Run one SELECT on an open connection and return a DataFrame."""
    _check_read_only(sql)
    with conn.cursor() as cur:
        cur.execute(sql, params)
        return to_frame(cur.fetchall())


def run_revenue_report(conn, start: date, end: date):
    """CALL sp_revenue_report on an open connection.

    Returns (rows DataFrame, total float). The OUT parameter is read with
    a SELECT on the same connection, after draining the CALL's results.
    """
    with conn.cursor() as cur:
        cur.execute("CALL sp_revenue_report(%s, %s, @rev)", (start, end))
        rows = to_frame(cur.fetchall())
        while cur.nextset():  # the CALL also returns a trailing status result
            pass
        cur.execute("SELECT CAST(@rev AS DECIMAL(10, 2)) AS total")
        row = cur.fetchone() or {}
    total = row.get("total")
    return rows, float(total) if total is not None else 0.0


def _with_connection(func, *args):
    """Open a connection, run func(conn, *args), always close it.

    Any failure is logged in full and re-raised as a safe DatabaseError.
    """
    conn = connect()
    try:
        return func(conn, *args)
    except DatabaseError:
        raise
    except Exception:
        log.exception("Query failed: %s", getattr(func, "__name__", func))
        raise DatabaseError("A database query failed.") from None
    finally:
        try:
            conn.close()
        except Exception:
            pass


# ---------------------------------------------------------------------
# Cached query functions used by app.py
# ---------------------------------------------------------------------
@st.cache_data(ttl=CACHE_TTL, show_spinner=False)
def query(sql: str, params: tuple = ()) -> pd.DataFrame:
    """Run a SELECT and cache the result for CACHE_TTL seconds."""
    return _with_connection(run_select, sql, params)


@st.cache_data(ttl=CACHE_TTL, show_spinner=False)
def _cached_revenue_report(start: date, end: date):
    return _with_connection(run_revenue_report, start, end)


def revenue_report(start: date, end: date):
    """CALL sp_revenue_report(start, end, @rev): (rows, total), cached.

    The procedure SIGNALs an error if start > end, so check that first.
    """
    if start > end:
        raise ValueError("Start date must be on or before end date.")
    rows, total = _cached_revenue_report(start, end)
    return ensure_columns(rows.copy(), REPORT_COLUMNS), total


def summary_counts() -> dict:
    """Header metrics: books, customers, orders and copies in stock."""
    df = query(
        """SELECT (SELECT COUNT(*) FROM inventory)                 AS books,
                  (SELECT COUNT(*) FROM customers)                 AS customers,
                  (SELECT COUNT(*) FROM orders)                    AS orders,
                  (SELECT COALESCE(SUM(stock), 0) FROM inventory)  AS copies_in_stock"""
    )
    keys = ("books", "customers", "orders", "copies_in_stock")
    if df.empty:
        return {k: 0 for k in keys}
    row = df.iloc[0]
    return {k: int(row[k]) if k in row and pd.notna(row[k]) else 0 for k in keys}


def book_sales() -> pd.DataFrame:
    """One row per book from the v_book_sales view, best sellers first."""
    df = query(
        """SELECT isbn, book_name, authors, genres, publisher_name, buy_price,
                  copies_sold, unique_customers, revenue, stock,
                  average_rating, review_count
           FROM v_book_sales
           ORDER BY copies_sold DESC, revenue DESC, book_name"""
    )
    return ensure_columns(df.copy(), SALES_COLUMNS)


def stock_levels() -> pd.DataFrame:
    """Every book with its publisher and current stock, lowest stock first."""
    df = query(
        """SELECT i.isbn, i.book_name, p.publisher_name, i.stock, i.buy_price
           FROM inventory i
           JOIN publishers p ON p.publisher_id = i.publisher_id
           ORDER BY i.stock, i.book_name"""
    )
    return ensure_columns(df.copy(), STOCK_COLUMNS)


def price_history() -> pd.DataFrame:
    """Price changes logged by trg_inventory_after_update, newest first."""
    df = query(
        """SELECT ph.changed_at, i.isbn, i.book_name, ph.old_price, ph.new_price
           FROM price_history ph
           JOIN inventory i ON i.isbn = ph.isbn
           ORDER BY ph.changed_at DESC, ph.history_id DESC"""
    )
    return ensure_columns(df.copy(), HISTORY_COLUMNS)


def purchase_date_range():
    """(earliest, latest) orders.purchase_date, or (None, None) if no orders."""
    df = query(
        "SELECT MIN(purchase_date) AS first_day, MAX(purchase_date) AS last_day FROM orders"
    )
    if df.empty or "first_day" not in df.columns:
        return None, None
    first, last = df.iloc[0]["first_day"], df.iloc[0]["last_day"]
    if pd.isna(first) or pd.isna(last):
        return None, None
    return pd.Timestamp(first).date(), pd.Timestamp(last).date()
