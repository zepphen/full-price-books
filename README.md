<div align="center">

# Full Price Books

**A MySQL backend for an online bookstore**
*CS 3743 Database Systems · UTSA · Fall 2026*

![MySQL](https://img.shields.io/badge/MySQL-8.0-4479A1?style=flat-square&logo=mysql&logoColor=white)
![Azure](https://img.shields.io/badge/Hosted_on-Azure_Database-0078D4?style=flat-square&logo=microsoftazure&logoColor=white)
![Python](https://img.shields.io/badge/Python-3-3776AB?style=flat-square&logo=python&logoColor=white)
![Google Books API](https://img.shields.io/badge/Data-Google_Books_API-4285F4?style=flat-square&logo=google&logoColor=white)
![Tables](https://img.shields.io/badge/tables-10-2bb673?style=flat-square)
![Triggers](https://img.shields.io/badge/triggers-3-2bb673?style=flat-square)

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
├── scripts/      ▸ data generator and submission packager
├── dashboard/    ▸ web dashboard connected to the database
└── docs/         ▸ ERD and other documents
```

## ◆ Getting started

**Option 1: restore the backup**

Import `backup/Full_Price_Books_Workbench_Export.sql` in MySQL Workbench (*Server → Data Import*) or run it from the command line. It recreates the schema, data, triggers, procedures, function and view in one step.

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

## ◆ Status

Demo video due 12/7, 11:59 PM. Final project (PDF + files) due 12/8, 11:59 PM.
