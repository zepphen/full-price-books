# Full Price Books

A MySQL database for an online bookstore, built for CS 3743 Database Systems at UTSA (Fall 2026).

It tracks books, authors, publishers, genres, customers, orders and price changes. Triggers keep stock in sync with orders and log every price change.

## Team

- Aaban Moiz
- Chris Guzman
- David Hershey
- Nicolas Giot

## Repository layout

| Folder | Contents |
|---|---|
| `sql/` | SQL files, numbered in the order to run them |
| `data/` | Raw book data pulled from the Google Books API |
| `scripts/` | `02_fetch_books.py` (builds the data), `package_submission.py` (packages a Canvas submission) |
| `dashboard/` | Web dashboard connected to the database (extra credit) |
| `backup/` | MySQL Workbench export of the full database (schema, data, triggers, procedures, function, view) |

## Recreating the database

Run the files in `sql/` in order on MySQL 8:

1. `01_create_schema.sql`: tables, keys and constraints
2. `02a_insert_books.sql` and `02b_insert_customers_orders.sql`: sample data
3. `03_queries.sql`: example queries
4. `04_triggers_procedure_function.sql`: triggers, function, procedures and view. Run this **last**, after the data, or the INSERT trigger subtracts the order history from stock a second time.

`05_reset_data.sql` wipes every table and reloads the final dataset. Run it to return the database to a clean state, for example before recording the demo.

## Regenerating the data

`scripts/02_fetch_books.py` looks up each book on Google Books and writes the 02a/02b SQL files. It needs a Google Books API key in an environment variable:

```bash
export GOOGLE_BOOKS_API_KEY="your-key"
python3 scripts/02_fetch_books.py
```

The key is read from the environment and is never stored in this repository.

## Data attribution

Book information was retrieved through the Google Books API and is used for non-commercial coursework. Customers, orders and stock levels are generated sample data.
