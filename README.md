<div align="center">

# Full Price Books

**A MySQL backend for an online bookstore**
*CS 3743 Database Systems · UTSA · Fall 2026*

**Live dashboard: [fullpricebooks.com](https://fullpricebooks.com)**

![MySQL](https://img.shields.io/badge/MySQL-8.0-4479A1?style=flat-square&logo=mysql&logoColor=white)
![Azure](https://img.shields.io/badge/Hosted_on-Azure_Database-0078D4?style=flat-square&logo=microsoftazure&logoColor=white)
![Python](https://img.shields.io/badge/Python-3-3776AB?style=flat-square&logo=python&logoColor=white)
![Google Books API](https://img.shields.io/badge/Data-Google_Books_API-4285F4?style=flat-square&logo=google&logoColor=white)
![Tables](https://img.shields.io/badge/tables-10-2bb673?style=flat-square)
![Triggers](https://img.shields.io/badge/triggers-3-2bb673?style=flat-square)
![Streamlit](https://img.shields.io/badge/Dashboard-Streamlit-FF4B4B?style=flat-square&logo=streamlit&logoColor=white)
![Render](https://img.shields.io/badge/Deployed_on-Render-46E3B7?style=flat-square&logo=render&logoColor=white)
[![dashboard-ci](https://github.com/zepphen/full-price-books/actions/workflows/dashboard-ci.yml/badge.svg)](https://github.com/zepphen/full-price-books/actions/workflows/dashboard-ci.yml)

</div>

---

## ◆ Overview

Full Price Books tracks everything an online bookstore needs behind the scenes: the catalog, who wrote and published each book, which genres it belongs to, who the customers are, what they ordered, and how prices change over time.

Triggers keep the data consistent on their own. Selling a book lowers its stock, cancelling an order line puts the copies back, and every price change is logged.

## ◆ Schema

<div align="center">
<img src="docs/erd.png" alt="Full Price Books ERD" width="640">
</div>

| Table | Holds |
|---|---|
| `inventory` | One row per book, keyed by ISBN-13: title, release date, price, stock, rating |
| `publishers` · `authors` · `genres` | Lookup tables for each book's publisher, authors and genres |
| `book_authors` · `book_genres` | Many-to-many links between books and their authors and genres |
| `customers` | Customer profile, country and sign-up date |
| `orders` · `order_details` | Each order and the books (with quantities) it contains |
| `price_history` | Old and new price for every price change, filled by a trigger |

## ◆ Automation

| Object | Type | What it does |
|---|---|---|
| `trg_order_details_before_insert` | Trigger · INSERT | Lowers stock when a book is ordered, and blocks orders larger than the stock |
| `trg_inventory_after_update` | Trigger · UPDATE | Logs every price change to `price_history` |
| `trg_order_details_after_delete` | Trigger · DELETE | Returns copies to stock when an order line is removed |
| `fn_order_total` | Function | Dollar total of one order |
| `sp_revenue_report` | Procedure | Revenue report for any date range |
| `sp_add_order` | Procedure | Places an order for several books in one all-or-nothing call |
| `v_book_sales` | View | One-row-per-book sales summary across 7 tables |

## ◆ Queries

`sql/03_queries.sql` holds ten queries a store manager would actually ask: best sellers and revenue, genre and publisher performance, the full catalog, author and customer activity, order history, and stock levels. Together they use joins, aggregates, `DISTINCT`, subqueries, a CTE, a window function, string concatenation and `ORDER BY`.

## ◆ Dashboard

A read-only web dashboard runs on top of the live database at **[fullpricebooks.com](https://fullpricebooks.com)**. Every page is built on one of the database objects above:

| Page | Database object |
|---|---|
| Summary | Counts of books, customers, orders and copies in stock |
| Book sales | The `v_book_sales` view, with genre and title/author filters |
| Stock levels | `inventory` joined to `publishers`, with a low-stock threshold |
| Revenue report | `CALL sp_revenue_report(start, end, @total)` for any date range |
| Price history | The `price_history` table filled by `trg_inventory_after_update` |

It connects as a read-only MySQL user (SELECT, plus EXECUTE on `sp_revenue_report` and `fn_order_total` only) over TLS, so nothing on the site can change the data. GitHub Actions tests the app and builds its Docker image on every change, and Render deploys `main` only after those checks pass. Setup and local run instructions are in [`dashboard/README.md`](dashboard/README.md).

## ◆ Repository layout

```
full-price-books/
├── sql/          ▸ run in numbered order
│   ├── 01_create_schema.sql
│   ├── 02a_insert_books.sql
│   ├── 02b_insert_customers_orders.sql
│   ├── 03_queries.sql
│   ├── 04_triggers_procedure_function.sql
│   └── 05_reset_data.sql
├── backup/       ▸ MySQL Workbench export of the full database
├── data/         ▸ raw book data pulled from Google Books
├── scripts/      ▸ data generator (Google Books)
├── dashboard/    ▸ Streamlit dashboard, its tests and setup guide
├── docs/         ▸ ERD and other documents
├── .github/      ▸ CI workflow (tests and Docker build)
├── .streamlit/   ▸ dashboard theme and settings (no secrets)
├── Dockerfile    ▸ container image for the dashboard
└── render.yaml   ▸ Render deployment settings
```

## ◆ Getting started

**Option 1: restore the backup**

Import `backup/Full_Price_Books_Workbench_Export.sql` in MySQL Workbench (*Server → Data Import*) or run it from the command line. It creates the `full_price_books_db` database and recreates the schema, data, triggers, procedures, function and view in one step.

**Option 2: build it from the SQL files**

Run the files in `sql/` in order on MySQL 8:

1. `01_create_schema.sql` creates the tables, keys and constraints
2. `02a_insert_books.sql` and `02b_insert_customers_orders.sql` load the sample data
3. `03_queries.sql` runs the example queries (read-only, safe to run any time)
4. `04_triggers_procedure_function.sql` installs the automation

> **Run `04` last.** If the triggers exist while the order history loads, the INSERT trigger subtracts those sales from stock a second time.

**Resetting the data**

`05_reset_data.sql` empties every table and reloads the final dataset, then puts the starting stock values back. Run it before a demo to start from a clean state.

## ◆ Regenerating the data

`scripts/02_fetch_books.py` looks up each book on Google Books and writes the `02a` and `02b` SQL files. It uses only the Python standard library and reads your API key from the environment:

```bash
export GOOGLE_BOOKS_API_KEY="your-key"
python3 scripts/02_fetch_books.py
```

The key is never stored in this repository.

## ◆ Team

| | |
|---|---|
| ● Aaban Moiz | ● Chris Guzman |
| ● David Hershey | ● Nicolas Giot |

## ◆ Data attribution

Book information was retrieved through the Google Books API and is used for non-commercial coursework. Customers, orders and stock levels are generated sample data, and no real people are represented.

## ◆ LLM/AI Disclosure

### To ensure the ethical use of AI tools, we'd like to disclose the following:

The following LLM/AI models were used for hands-on agentic development:
- Claude Opus 5.5 (Anthropic)

The following tools were used: 
- Claude Code
- Parley Claude Connector for Discord

These tools were used for:
- Repository creation assistance and organization
- Streamlit Web-Dashboard Development
- Small fixes to overall project

All fixes were agreed upon via Discord before being pushed to GitHub. All LLM/AI output was reviewed and tested before being pushed to GitHub. These tools were used purely to enhance/assist in our learning and collaboration during this project.
