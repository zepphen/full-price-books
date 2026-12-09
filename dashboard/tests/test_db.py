"""Unit tests for dashboard/db.py using a fake PyMySQL connection (no network)."""

from datetime import date
from decimal import Decimal

import pandas as pd
import pymysql
import pytest

import db


class FakeCursor:
    """Minimal DictCursor stand-in. results maps a SQL prefix to rows."""

    def __init__(self, conn):
        self.conn = conn
        self._rows = []
        self._extra_sets = 0

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        return False

    def execute(self, sql, params=()):
        self.conn.executed.append((sql.strip(), params))
        if self.conn.fail:
            raise pymysql.err.OperationalError(2003, "Can't connect to MySQL server on 'secret-host.example.com'")
        if sql.strip().startswith("CALL"):
            self._rows = self.conn.call_rows
            self._extra_sets = 1  # the status result every CALL returns
        elif "@rev" in sql:
            self._rows = [{"total": self.conn.out_total}]
        else:
            self._rows = self.conn.select_rows

    def fetchall(self):
        return list(self._rows)

    def fetchone(self):
        return self._rows[0] if self._rows else None

    def nextset(self):
        if self._extra_sets:
            self._extra_sets -= 1
            self._rows = []
            return True
        return None


class FakeConnection:
    def __init__(self, select_rows=(), call_rows=(), out_total=None, fail=False):
        self.select_rows = list(select_rows)
        self.call_rows = list(call_rows)
        self.out_total = out_total
        self.fail = fail
        self.executed = []
        self.closed = False

    def cursor(self):
        return FakeCursor(self)

    def close(self):
        self.closed = True


# --- to_frame / ensure_columns ------------------------------------------
def test_to_frame_converts_decimals_to_float():
    df = db.to_frame([
        {"book_name": "Dune", "copies_sold": Decimal("12"), "buy_price": Decimal("9.99"), "average_rating": None},
        {"book_name": "Emma", "copies_sold": Decimal("0"), "buy_price": Decimal("5.50"), "average_rating": Decimal("4.5")},
    ])
    assert df["copies_sold"].dtype == float
    assert df["buy_price"].tolist() == [9.99, 5.5]
    assert pd.isna(df["average_rating"][0]) and df["average_rating"][1] == 4.5
    assert df["book_name"].tolist() == ["Dune", "Emma"]  # text left alone


def test_to_frame_empty_has_no_columns_and_ensure_columns_adds_them():
    df = db.to_frame([])
    assert df.empty and list(df.columns) == []
    df = db.ensure_columns(df, db.SALES_COLUMNS)
    assert list(df.columns) == db.SALES_COLUMNS and df.empty


# --- run_select ----------------------------------------------------------
def test_run_select_returns_frame():
    conn = FakeConnection(select_rows=[{"n": 1}])
    df = db.run_select(conn, "SELECT 1 AS n")
    assert df["n"].tolist() == [1]


@pytest.mark.parametrize("sql", ["DELETE FROM orders", "UPDATE inventory SET stock = 0", "  ", "CALL sp_add_order(1, 'x', @o)"])
def test_run_select_refuses_writes(sql):
    with pytest.raises(ValueError):
        db.run_select(FakeConnection(), sql)


# --- run_revenue_report --------------------------------------------------
def test_revenue_report_reads_rows_and_out_param():
    rows = [
        {"order_id": 2, "purchase_date": date(2026, 2, 1), "customer_name": "A B",
         "books_sold": Decimal("3"), "order_total": Decimal("30.00")},
        {"order_id": 1, "purchase_date": date(2026, 1, 5), "customer_name": "C D",
         "books_sold": Decimal("1"), "order_total": Decimal("12.50")},
    ]
    conn = FakeConnection(call_rows=rows, out_total=Decimal("42.50"))
    df, total = db.run_revenue_report(conn, date(2026, 1, 1), date(2026, 12, 31))
    assert total == 42.50
    assert df["order_total"].dtype == float and df["order_total"].sum() == 42.5
    assert conn.executed[0][0].startswith("CALL sp_revenue_report")
    assert conn.executed[0][1] == (date(2026, 1, 1), date(2026, 12, 31))
    assert "@rev" in conn.executed[1][0]


def test_revenue_report_null_total_is_zero():
    df, total = db.run_revenue_report(FakeConnection(out_total=None), date(2026, 1, 1), date(2026, 1, 2))
    assert total == 0.0 and df.empty


def test_revenue_report_rejects_reversed_dates_before_calling_db(monkeypatch):
    monkeypatch.setattr(db, "connect", lambda: pytest.fail("should not connect"))
    with pytest.raises(ValueError):
        db.revenue_report(date(2026, 2, 1), date(2026, 1, 1))


def test_revenue_report_wrapper_adds_columns_when_empty(monkeypatch):
    monkeypatch.setattr(db, "connect", lambda: FakeConnection(out_total=Decimal("0")))
    df, total = db.revenue_report(date(2026, 1, 1), date(2026, 1, 2))
    assert list(df.columns) == db.REPORT_COLUMNS and total == 0.0


# --- error handling ------------------------------------------------------
def test_query_error_is_wrapped_and_hides_details(monkeypatch, caplog):
    conn = FakeConnection(fail=True)
    monkeypatch.setattr(db, "connect", lambda: conn)
    with pytest.raises(db.DatabaseError) as info:
        db.query("SELECT 1")
    assert "secret-host" not in str(info.value)
    assert conn.closed  # connection closed even on failure
    assert "secret-host" in caplog.text  # but the details are logged server-side


def test_connect_failure_is_wrapped(monkeypatch):
    monkeypatch.setattr(db, "get_config", lambda: {"host": "secret-host.example.com", "user": "u",
                                                   "password": "p", "database": "d"})

    def boom(**kwargs):
        raise pymysql.err.OperationalError(2003, "Can't connect to MySQL server on 'secret-host.example.com'")

    monkeypatch.setattr(db.pymysql, "connect", boom)
    with pytest.raises(db.DatabaseError) as info:
        db.connect()
    assert "secret-host" not in str(info.value)


def test_missing_secrets(monkeypatch):
    class NoSecrets:
        def __getitem__(self, key):
            raise FileNotFoundError("No secrets found")

    monkeypatch.setattr(db.st, "secrets", NoSecrets())
    with pytest.raises(db.SecretsNotConfigured):
        db.get_config()


def test_incomplete_secrets(monkeypatch):
    monkeypatch.setattr(db.st, "secrets", {"mysql": {"host": "h", "user": "u"}})
    with pytest.raises(db.SecretsNotConfigured):
        db.get_config()


# --- named helpers -------------------------------------------------------
def test_summary_counts_handles_empty_and_decimal(monkeypatch):
    monkeypatch.setattr(db, "query", lambda *a, **k: pd.DataFrame())
    assert db.summary_counts() == {"books": 0, "customers": 0, "orders": 0, "copies_in_stock": 0}
    monkeypatch.setattr(db, "query", lambda *a, **k: db.to_frame(
        [{"books": 5, "customers": 3, "orders": 7, "copies_in_stock": Decimal("120")}]))
    assert db.summary_counts()["copies_in_stock"] == 120


def test_purchase_date_range(monkeypatch):
    monkeypatch.setattr(db, "query", lambda *a, **k: db.to_frame(
        [{"first_day": date(2023, 6, 7), "last_day": date(2026, 12, 8)}]))
    assert db.purchase_date_range() == (date(2023, 6, 7), date(2026, 12, 8))
    monkeypatch.setattr(db, "query", lambda *a, **k: db.to_frame([{"first_day": None, "last_day": None}]))
    assert db.purchase_date_range() == (None, None)
    monkeypatch.setattr(db, "query", lambda *a, **k: pd.DataFrame())
    assert db.purchase_date_range() == (None, None)


def test_list_helpers_always_have_columns(monkeypatch):
    monkeypatch.setattr(db, "query", lambda *a, **k: pd.DataFrame())
    assert list(db.book_sales().columns) == db.SALES_COLUMNS
    assert list(db.stock_levels().columns) == db.STOCK_COLUMNS
    assert list(db.price_history().columns) == db.HISTORY_COLUMNS
