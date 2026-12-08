"""Full Price Books dashboard (CS 3743 extra credit).

Read-only Streamlit app over the team's Azure MySQL database.
Run from the repo root:  streamlit run dashboard/app.py
Credentials come from st.secrets (see dashboard/secrets.toml.example).
"""

from datetime import date, timedelta

import certifi
import pandas as pd
import pymysql
import streamlit as st

st.set_page_config(page_title="Full Price Books", layout="wide")


# ---------------------------------------------------------------------
# Database helpers
# ---------------------------------------------------------------------
def connect():
    cfg = st.secrets["mysql"]
    return pymysql.connect(
        host=cfg["host"],
        port=int(cfg.get("port", 3306)),
        user=cfg["user"],
        password=cfg["password"],
        database=cfg["database"],
        ssl={"ca": certifi.where()},  # Azure MySQL requires TLS
        cursorclass=pymysql.cursors.DictCursor,
        connect_timeout=10,
    )


@st.cache_data(ttl=60)
def query(sql: str, params: tuple = ()) -> pd.DataFrame:
    conn = connect()
    try:
        with conn.cursor() as cur:
            cur.execute(sql, params)
            return pd.DataFrame(cur.fetchall())
    finally:
        conn.close()


@st.cache_data(ttl=60)
def revenue_report(start: date, end: date):
    """CALL sp_revenue_report and read both the result set and the OUT param."""
    conn = connect()
    try:
        with conn.cursor() as cur:
            cur.execute("CALL sp_revenue_report(%s, %s, @rev)", (start, end))
            rows = pd.DataFrame(cur.fetchall())
            while cur.nextset():  # drain the procedure's trailing result
                pass
            cur.execute("SELECT CAST(@rev AS DECIMAL(10, 2)) AS total")
            total = cur.fetchone()["total"] or 0
        return rows, float(total)
    finally:
        conn.close()


# ---------------------------------------------------------------------
# Layout
# ---------------------------------------------------------------------
st.title("Full Price Books")
st.caption("CS 3743 Database Systems, UTSA, Fall 2026. Live data from Azure Database for MySQL 8.")

try:
    totals = query(
        """SELECT (SELECT COUNT(*) FROM inventory)     AS books,
                  (SELECT COUNT(*) FROM customers)     AS customers,
                  (SELECT COUNT(*) FROM orders)        AS orders,
                  (SELECT COALESCE(SUM(stock), 0) FROM inventory) AS copies_in_stock"""
    ).iloc[0]
except Exception as exc:  # show a readable error instead of a stack trace
    st.error(f"Could not reach the database: {exc}")
    st.stop()

c1, c2, c3, c4 = st.columns(4)
c1.metric("Books", int(totals["books"]))
c2.metric("Customers", int(totals["customers"]))
c3.metric("Orders", int(totals["orders"]))
c4.metric("Copies in stock", int(totals["copies_in_stock"]))

tab_sales, tab_stock, tab_revenue, tab_prices = st.tabs(
    ["Book sales", "Stock levels", "Revenue report", "Price history"]
)

# --- Book sales (v_book_sales) ----------------------------------------
with tab_sales:
    st.subheader("Sales by book")
    st.caption("From the v_book_sales view: one row per book, joining 7 tables.")
    sales = query(
        """SELECT book_name, authors, genres, publisher_name, buy_price,
                  copies_sold, unique_customers, revenue, stock, average_rating
           FROM v_book_sales
           ORDER BY copies_sold DESC, revenue DESC"""
    )
    genre_filter = st.text_input("Filter by genre or author (optional)")
    if genre_filter:
        mask = sales["genres"].fillna("").str.contains(genre_filter, case=False) | sales[
            "authors"
        ].fillna("").str.contains(genre_filter, case=False)
        sales = sales[mask]
    top = sales.head(10)
    st.bar_chart(top.set_index("book_name")["copies_sold"], horizontal=True)
    st.dataframe(sales, use_container_width=True, hide_index=True)

# --- Stock levels -----------------------------------------------------
with tab_stock:
    st.subheader("Stock levels")
    threshold = st.slider("Low-stock threshold", 0, 20, 5)
    stock = query(
        """SELECT i.isbn, i.book_name, p.publisher_name, i.stock, i.buy_price
           FROM inventory i JOIN publishers p ON p.publisher_id = i.publisher_id
           ORDER BY i.stock, i.book_name"""
    )
    low = stock[stock["stock"] < threshold]
    st.metric(f"Books with fewer than {threshold} copies", len(low))
    st.dataframe(low, use_container_width=True, hide_index=True)
    with st.expander("All books"):
        st.dataframe(stock, use_container_width=True, hide_index=True)

# --- Revenue report (sp_revenue_report) -------------------------------
with tab_revenue:
    st.subheader("Revenue report")
    st.caption("Calls the stored procedure sp_revenue_report(start, end, @total).")
    col_a, col_b = st.columns(2)
    start = col_a.date_input("Start date", date.today() - timedelta(days=365))
    end = col_b.date_input("End date", date.today())
    if start > end:
        st.warning("Start date must be on or before end date.")
    else:
        rows, total = revenue_report(start, end)
        st.metric("Total revenue", f"${total:,.2f}")
        if rows.empty:
            st.info("No orders in this range.")
        else:
            st.dataframe(rows, use_container_width=True, hide_index=True)

# --- Price history ----------------------------------------------------
with tab_prices:
    st.subheader("Price history")
    st.caption("Rows are written by the trg_inventory_after_update trigger whenever buy_price changes.")
    history = query(
        """SELECT ph.changed_at, i.book_name, ph.old_price, ph.new_price
           FROM price_history ph JOIN inventory i ON i.isbn = ph.isbn
           ORDER BY ph.changed_at DESC, ph.history_id DESC"""
    )
    if history.empty:
        st.info("No price changes yet. The reset script clears this table.")
    else:
        st.dataframe(history, use_container_width=True, hide_index=True)
