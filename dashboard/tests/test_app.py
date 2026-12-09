"""Run dashboard/app.py headlessly with streamlit's AppTest and a fake DB layer."""

from datetime import date, datetime
from pathlib import Path

import pandas as pd
import pymysql
import pytest
from streamlit.testing.v1 import AppTest

import db

APP = str(Path(__file__).resolve().parents[1] / "app.py")
SECRET_HOST = "secret-host.mysql.database.azure.com"


def run_app(secrets=None):
    at = AppTest.from_file(APP, default_timeout=60)
    if secrets:
        at.secrets["mysql"] = secrets
    return at.run()


def sample_sales():
    return db.to_frame([
        {"isbn": "9780441478125", "book_name": "The Left Hand of Darkness", "authors": "Ursula K. Le Guin",
         "genres": "Fiction, Science Fiction", "publisher_name": "Ace", "buy_price": 17.0, "copies_sold": 9.0,
         "unique_customers": 7, "revenue": 153.0, "stock": 0, "average_rating": 4.2, "review_count": 10},
        {"isbn": "9780547951973", "book_name": "The Hobbit", "authors": "J.R.R. Tolkien",
         "genres": "Fantasy", "publisher_name": "Mariner", "buy_price": 14.99, "copies_sold": 4.0,
         "unique_customers": 4, "revenue": 59.96, "stock": 12, "average_rating": None, "review_count": 0},
    ])


@pytest.fixture
def fake_data(monkeypatch):
    """Patch every db helper the app uses with fixture data."""
    sales = sample_sales()
    monkeypatch.setattr(db, "summary_counts", lambda: {"books": 2, "customers": 5, "orders": 3, "copies_in_stock": 12})
    monkeypatch.setattr(db, "book_sales", lambda: sales.copy())
    monkeypatch.setattr(db, "stock_levels", lambda: sales[db.STOCK_COLUMNS].copy())
    monkeypatch.setattr(db, "price_history", lambda: pd.DataFrame([
        {"changed_at": datetime(2026, 12, 1, 10, 0), "isbn": "9780547951973", "book_name": "The Hobbit",
         "old_price": 12.99, "new_price": 14.99},
    ]))
    monkeypatch.setattr(db, "purchase_date_range", lambda: (date(2023, 6, 7), date(2026, 12, 8)))
    report = pd.DataFrame([
        {"order_id": 3, "purchase_date": date(2026, 12, 8), "customer_name": "Ann Lee", "books_sold": 2.0, "order_total": 29.98},
        {"order_id": 2, "purchase_date": date(2026, 11, 2), "customer_name": "Bo Diaz", "books_sold": 1.0, "order_total": 17.0},
        {"order_id": 1, "purchase_date": date(2023, 6, 7), "customer_name": "Ann Lee", "books_sold": 1.0, "order_total": 17.0},
    ])
    calls = []

    def fake_report(start, end):
        calls.append((start, end))
        return report.copy(), 63.98

    monkeypatch.setattr(db, "revenue_report", fake_report)
    return calls


@pytest.fixture
def empty_data(monkeypatch):
    """Every query comes back empty (as an empty fetchall would)."""
    monkeypatch.setattr(db, "query", lambda *a, **k: pd.DataFrame())
    monkeypatch.setattr(db, "_cached_revenue_report", lambda s, e: (pd.DataFrame(), 0.0))


def all_text(at):
    parts = [e.value for e in at.markdown] + [e.value for e in at.caption]
    parts += [str(e.value) for e in at.error] + [str(e.value) for e in at.info] + [str(e.value) for e in at.warning]
    return "\n".join(str(p) for p in parts)


def test_normal_data_renders_all_tabs(fake_data):
    at = run_app()
    assert not at.exception
    assert not at.error
    assert [t.label for t in at.tabs] == ["Book sales", "Stock levels", "Revenue report", "Price history"]
    assert at.metric[0].value == "2"
    # Revenue tab defaults to the full order history and shows a 2-decimal total
    assert fake_data == [(date(2023, 6, 7), date(2026, 12, 8))]
    assert "$63.98" in [m.value for m in at.metric]
    assert len(at.dataframe) >= 4
    assert len(at.get("vega_lite_chart")) == 3  # top 10, revenue by month, price history
    assert "github.com/zepphen/full-price-books" in all_text(at)


def test_filters_work(fake_data):
    at = run_app()
    at.multiselect(key="sales_genres").select("Fantasy").run()
    assert not at.exception
    assert "1 of 2 books" in all_text(at)
    at.multiselect(key="sales_genres").unselect("Fantasy").run()
    at.text_input(key="sales_search").input("guin").run()
    assert "1 of 2 books" in all_text(at)
    at.text_input(key="sales_search").input("no such book").run()
    assert "No books match these filters." in all_text(at)


def test_reversed_dates_warn_instead_of_calling_procedure(fake_data):
    at = run_app()
    at.date_input(key="rev_start").set_value(date(2026, 12, 8))
    at.date_input(key="rev_end").set_value(date(2026, 1, 1)).run()
    assert not at.exception
    assert [w.value for w in at.warning] == ["Start date must be on or before end date."]
    assert len(fake_data) == 1  # only the first run called the procedure


def test_empty_data_renders(empty_data):
    at = run_app()
    assert not at.exception
    assert not at.error
    assert [m.value for m in at.metric][:4] == ["0", "0", "0", "0"]
    text = all_text(at)
    assert "No books in the database yet." in text
    assert "No orders in this date range." in text
    assert "No price changes have been recorded yet." in text


def test_db_failure_shows_friendly_error(monkeypatch):
    def boom(**kwargs):
        raise pymysql.err.OperationalError(2003, f"Can't connect to MySQL server on '{SECRET_HOST}' (timed out)")

    monkeypatch.setattr(db.pymysql, "connect", boom)
    at = run_app(secrets={"host": SECRET_HOST, "port": 3306, "user": "ro", "password": "pw", "database": "books"})
    assert not at.exception
    assert len(at.error) == 1
    assert "Could not load data" in at.error[0].value
    # Nothing on the page may leak the host or the exception text
    page = all_text(at) + repr([e.proto for e in at.main])
    assert SECRET_HOST not in page and "OperationalError" not in page and "2003" not in page
    assert not at.tabs  # app stops after the header error


def test_missing_secrets_message(monkeypatch):
    class NoSecrets:
        def __getitem__(self, key):
            raise FileNotFoundError("No secrets found")

    monkeypatch.setattr(db.st, "secrets", NoSecrets())
    at = run_app()
    assert not at.exception
    assert len(at.error) == 1 and "secrets are not configured" in at.error[0].value
