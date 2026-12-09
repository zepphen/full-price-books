"""Full Price Books dashboard (CS 3743 extra credit).

Read-only Streamlit app over the team's Azure MySQL database.
Run from the repo root:  streamlit run dashboard/app.py
Credentials come from st.secrets (see dashboard/secrets.toml.example).
All database code is in dashboard/db.py; this file is only the UI.
"""

import logging
import sys
from datetime import date, timedelta
from pathlib import Path

import altair as alt
import pandas as pd
import streamlit as st

# Make "import db" work no matter which folder streamlit is started from
sys.path.insert(0, str(Path(__file__).resolve().parent))
import db  # noqa: E402

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s")

REPO_URL = "https://github.com/zepphen/full-price-books"
FRIENDLY_ERROR = "Could not load data from the database right now. Please try again in a minute."
SECRETS_ERROR = (
    "Database secrets are not configured. Add a [mysql] section to "
    ".streamlit/secrets.toml (see dashboard/secrets.toml.example) or to the "
    "hosting platform's secrets settings."
)

st.set_page_config(page_title="Full Price Books", layout="wide")
# Public page: never show tracebacks, even if started without the repo's .streamlit/config.toml
st.set_option("client.showErrorDetails", "none")


# ---------------------------------------------------------------------
# Small UI helpers
# ---------------------------------------------------------------------
def load(func, *args):
    """Call a db.* function; on failure show a safe message and return None.

    The real error is already logged server-side by db.py, so the public
    page never shows exception text (it would include the host name).
    """
    try:
        return func(*args)
    except db.SecretsNotConfigured:
        st.error(SECRETS_ERROR)
    except Exception:
        logging.getLogger("full_price_books.app").exception("Loading %s failed", func.__name__)
        st.error(FRIENDLY_ERROR)
    return None


def split_list(text) -> list:
    """'Fantasy, Fiction' -> ['Fantasy', 'Fiction'] (NULL -> [])."""
    if not isinstance(text, str):
        return []
    return [part.strip() for part in text.split(",") if part.strip()]


MONEY = "$%.2f"

# Shared column formatting for the tables
COLUMNS = {
    "isbn": st.column_config.TextColumn("ISBN"),
    "book_name": st.column_config.TextColumn("Title"),
    "authors": st.column_config.TextColumn("Authors"),
    "genres": st.column_config.TextColumn("Genres"),
    "publisher_name": st.column_config.TextColumn("Publisher"),
    "buy_price": st.column_config.NumberColumn("Price", format=MONEY),
    "copies_sold": st.column_config.NumberColumn("Copies sold", format="%d"),
    "unique_customers": st.column_config.NumberColumn("Customers", format="%d"),
    "revenue": st.column_config.NumberColumn("Revenue", format=MONEY),
    "stock": st.column_config.NumberColumn("In stock", format="%d"),
    "average_rating": st.column_config.NumberColumn("Rating", format="%.1f"),
    "review_count": st.column_config.NumberColumn("Reviews", format="%d"),
    "order_id": st.column_config.NumberColumn("Order", format="%d"),
    "purchase_date": st.column_config.DateColumn("Purchase date"),
    "customer_name": st.column_config.TextColumn("Customer"),
    "books_sold": st.column_config.NumberColumn("Books", format="%d"),
    "order_total": st.column_config.NumberColumn("Order total", format=MONEY),
    "changed_at": st.column_config.DatetimeColumn("Changed at", format="YYYY-MM-DD HH:mm"),
    "old_price": st.column_config.NumberColumn("Old price", format=MONEY),
    "new_price": st.column_config.NumberColumn("New price", format=MONEY),
    "status": st.column_config.TextColumn("Status"),
}


def show_table(df: pd.DataFrame, **kwargs):
    """st.dataframe with our column labels/formats and full width."""
    st.dataframe(df, column_config=COLUMNS, hide_index=True, width="stretch", **kwargs)


# ---------------------------------------------------------------------
# Header
# ---------------------------------------------------------------------
st.title("Full Price Books")
st.caption("CS 3743 Database Systems, UTSA, Fall 2026. Live, read-only data from Azure Database for MySQL 8.")

totals = load(db.summary_counts)
if totals is None:
    st.stop()  # nothing else will work without the database

c1, c2, c3, c4 = st.columns(4)
c1.metric("Books", f"{totals['books']:,}")
c2.metric("Customers", f"{totals['customers']:,}")
c3.metric("Orders", f"{totals['orders']:,}")
c4.metric("Copies in stock", f"{totals['copies_in_stock']:,}")

tab_sales, tab_stock, tab_revenue, tab_prices = st.tabs(
    ["Book sales", "Stock levels", "Revenue report", "Price history"]
)

# ---------------------------------------------------------------------
# Book sales (v_book_sales view)
# ---------------------------------------------------------------------
with tab_sales:
    st.subheader("Sales by book")
    st.caption("From the v_book_sales view: one row per book, joining 7 tables.")
    sales = load(db.book_sales)
    if sales is not None:
        all_genres = sorted({g for text in sales["genres"] for g in split_list(text)})
        f1, f2 = st.columns([1, 1])
        picked = f1.multiselect("Genres", all_genres, placeholder="All genres", key="sales_genres")
        search = f2.text_input("Search title or author", key="sales_search").strip()

        shown = sales
        if picked:
            wanted = set(picked)
            shown = shown[shown["genres"].map(lambda t: bool(wanted & set(split_list(t))))]
        if search:
            hit = shown["book_name"].fillna("").str.contains(search, case=False, regex=False) | shown[
                "authors"
            ].fillna("").str.contains(search, case=False, regex=False)
            shown = shown[hit]

        if shown.empty:
            st.info("No books match these filters." if len(sales) else "No books in the database yet.")
        else:
            top = shown.head(10)  # already sorted by copies sold
            if top["copies_sold"].fillna(0).sum() > 0:
                st.markdown("**Top 10 by copies sold**")
                chart = pd.DataFrame(
                    {"Title": top["book_name"].astype(str), "Copies sold": top["copies_sold"].fillna(0)}
                )
                # Altair directly so the bars keep best-seller order
                bars = (
                    alt.Chart(chart)
                    .mark_bar()
                    .encode(
                        x=alt.X("Copies sold:Q"),
                        y=alt.Y("Title:N", sort="-x", title=None),
                        tooltip=["Title", "Copies sold"],
                    )
                )
                st.altair_chart(bars)
            st.caption(f"{len(shown)} of {len(sales)} books")
            show_table(shown)

# ---------------------------------------------------------------------
# Stock levels
# ---------------------------------------------------------------------
with tab_stock:
    st.subheader("Stock levels")
    stock = load(db.stock_levels)
    if stock is not None:
        threshold = st.slider("Low-stock threshold", 0, 20, 5, key="stock_threshold")
        levels = pd.to_numeric(stock["stock"], errors="coerce")
        stock = stock.assign(
            status=levels.map(lambda n: "Sold out" if n == 0 else ("Low" if n < threshold else "OK"))
        )
        low = stock[levels < threshold]
        sold_out = int((levels == 0).sum())

        m1, m2 = st.columns(2)
        m1.metric(f"Books with fewer than {threshold} copies", len(low))
        m2.metric("Sold out", sold_out)

        def styled(df):
            """Red background for sold-out rows, prices with 2 decimals."""

            def highlight(row):
                color = "background-color: rgba(255, 75, 75, 0.25)" if row["status"] == "Sold out" else ""
                return [color] * len(row)

            return df.style.apply(highlight, axis=1).format({"buy_price": "${:,.2f}"}, na_rep="")

        cols = ["status", "book_name", "publisher_name", "stock", "buy_price", "isbn"]
        if low.empty:
            st.success(f"No books have fewer than {threshold} copies.")
        else:
            show_table(styled(low[cols]))
        with st.expander("All books"):
            if stock.empty:
                st.info("No books in the database yet.")
            else:
                show_table(styled(stock[cols]))

# ---------------------------------------------------------------------
# Revenue report (stored procedure sp_revenue_report)
# ---------------------------------------------------------------------
with tab_revenue:
    st.subheader("Revenue report")
    st.caption(
        "Calls the stored procedure sp_revenue_report(start, end, @total). "
        "Revenue is copies sold times the book's current price, as in fn_order_total."
    )
    date_range = load(db.purchase_date_range)
    if date_range is not None:
        first_day, last_day = date_range
        if first_day is None:  # no orders at all
            first_day = last_day = date.today()
        lowest = min(first_day, date(2000, 1, 1))
        highest = max(last_day, date.today()) + timedelta(days=366)

        col_a, col_b = st.columns(2)
        start = col_a.date_input("Start date", first_day, min_value=lowest, max_value=highest, key="rev_start")
        end = col_b.date_input("End date", last_day, min_value=lowest, max_value=highest, key="rev_end")

        if start > end:
            st.warning("Start date must be on or before end date.")
        else:
            report = load(db.revenue_report, start, end)
            if report is not None:
                rows, total = report
                m1, m2 = st.columns(2)
                m1.metric("Total revenue", f"${total:,.2f}")
                m2.metric("Orders", f"{len(rows):,}")
                if rows.empty:
                    st.info("No orders in this date range.")
                else:
                    # Revenue by month, derived from the procedure's own rows
                    by_month = (
                        rows.assign(
                            Month=pd.to_datetime(rows["purchase_date"], errors="coerce").dt.strftime("%Y-%m"),
                            Revenue=pd.to_numeric(rows["order_total"], errors="coerce").fillna(0),
                        )
                        .dropna(subset=["Month"])
                        .groupby("Month", as_index=False)["Revenue"]
                        .sum()
                    )
                    if not by_month.empty:
                        st.markdown("**Revenue by month**")
                        st.bar_chart(by_month, x="Month", y="Revenue")
                    show_table(rows)

# ---------------------------------------------------------------------
# Price history (written by trg_inventory_after_update)
# ---------------------------------------------------------------------
with tab_prices:
    st.subheader("Price history")
    st.caption("Rows are written by the trg_inventory_after_update trigger whenever a book's price changes.")
    history = load(db.price_history)
    if history is not None:
        if history.empty:
            st.info("No price changes have been recorded yet.")
        else:
            points = history.assign(
                changed_at=pd.to_datetime(history["changed_at"], errors="coerce"),
                new_price=pd.to_numeric(history["new_price"], errors="coerce"),
            ).dropna(subset=["changed_at", "new_price"])
            if not points.empty:
                st.markdown("**New price at each change**")
                st.scatter_chart(
                    points.rename(columns={"changed_at": "Changed at", "new_price": "New price", "book_name": "Book"}),
                    x="Changed at",
                    y="New price",
                    color="Book",
                )
            show_table(history)

# ---------------------------------------------------------------------
# About / footer
# ---------------------------------------------------------------------
st.divider()
with st.expander("About this dashboard"):
    st.markdown(
        f"""
Full Price Books is a team database project for CS 3743 (Database Systems) at UTSA:
a MySQL 8 bookstore schema with inventory, customers, orders, authors, genres,
triggers, a view and stored procedures, hosted on Azure Database for MySQL.

This dashboard is **read-only**. It connects with a database user that can only
run SELECT queries and the sp_revenue_report procedure, so nothing on this page
can change the data. Results are cached for up to {db.CACHE_TTL} seconds.

Source code and SQL scripts: [{REPO_URL}]({REPO_URL})
"""
    )
st.caption(f"Full Price Books, CS 3743 Fall 2026. Source: {REPO_URL}")
