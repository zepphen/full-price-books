-- =====================================================================
-- 01_create_schema.sql
-- Full Price Books -- Step 1: Schema creation
--
-- Purpose:
--   Creates the database and its 10 tables for an online bookstore: the
--   books it sells (inventory) with their publishers, authors and genres,
--   and the customers who buy them through orders, plus a price_history log.
--
-- Tables are created parent-first so every FOREIGN KEY points at a table
-- that already exists:
--   publishers -> inventory -> customers -> orders -> authors -> genres
--   -> order_details -> book_authors -> book_genres -> price_history
--
-- Many-to-many relationships use associative tables with composite
-- primary keys: order_details (orders <-> books), book_authors
-- (authors <-> books) and book_genres (genres <-> books).
--
-- Note: this creates full_price_books_db when building from scratch on a
-- new server. Our hosted copy on Azure is named
-- fullpriceb_b2fa154212_database (the name Azure assigned), which is what
-- the MySQL Workbench export shows.
-- =====================================================================

CREATE DATABASE full_price_books_db;
USE full_price_books_db;

# Table #1: Publisher
-- Publishing companies. Each book in inventory has exactly one publisher.
CREATE TABLE IF NOT EXISTS publishers (
	publisher_id INT AUTO_INCREMENT,
    publisher_name VARCHAR(50) NOT NULL,
    PRIMARY KEY (publisher_id)
);

# Table #2: Inventory
-- The books the store sells, identified by ISBN-13. Holds the price a
-- customer pays (buy_price), copies in stock, and the average reader
-- rating with the number of reviews behind it. CHECK constraints keep
-- price, stock and review count non-negative and the rating between 1 and 5
-- (NULL when a book has no rating yet).
CREATE TABLE IF NOT EXISTS inventory (
    isbn VARCHAR(13),
    publisher_id INT NOT NULL,
    book_name VARCHAR(50) NOT NULL,
    release_date DATE NOT NULL,
    buy_price DECIMAL(6, 2) NOT NULL,
    stock INT NOT NULL DEFAULT 0,
    average_rating DECIMAL(10, 1) DEFAULT NULL,
    review_count INT NOT NULL DEFAULT 0,
    PRIMARY KEY (isbn),
    CONSTRAINT fk_inventory_publishers
		FOREIGN KEY (publisher_id)
		REFERENCES publishers (publisher_id),
	CONSTRAINT chk_inventory_buy_price
		CHECK (buy_price >= 0),
	CONSTRAINT chk_inventory_stock
		CHECK (stock >= 0),
	CONSTRAINT chk_inventory_average_rating
		CHECK (average_rating >= 1 AND average_rating <= 5),
	CONSTRAINT chk_inventory_review_count
		CHECK (review_count >= 0)
);

# Table #3: Customers
-- People with a store account. sign_up_date defaults to the day the row
-- is added; birth_date is optional.
CREATE TABLE IF NOT EXISTS customers (
	customer_id INT AUTO_INCREMENT,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    address VARCHAR(100) NOT NULL,
    country VARCHAR(50) NOT NULL,
    birth_date DATE,
    sign_up_date DATE NOT NULL DEFAULT (CURRENT_DATE()),
    PRIMARY KEY (customer_id)
);

# Table #4: Orders
-- One row per checkout. Each order belongs to one customer; the books in
-- it are listed in order_details. purchase_date defaults to today.
CREATE TABLE IF NOT EXISTS orders (
	order_id INT AUTO_INCREMENT,
    customer_id INT NOT NULL,
    purchase_date DATE NOT NULL DEFAULT (CURRENT_DATE()),
    PRIMARY KEY (order_id),
    CONSTRAINT fk_orders_customers
		FOREIGN KEY (customer_id)
        REFERENCES customers (customer_id)
);

# Table #5: Authors
-- Book authors, linked to their books through book_authors.
CREATE TABLE IF NOT EXISTS authors (
	author_id INT AUTO_INCREMENT,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    PRIMARY KEY (author_id)
);

# Table #6: Genres
-- The store's genre categories. Genre names must be unique.
CREATE TABLE IF NOT EXISTS genres (
	genre_id INT AUTO_INCREMENT,
    genre_name VARCHAR(50) NOT NULL,
    genre_description VARCHAR(200) NOT NULL,
    PRIMARY KEY (genre_id),
    CONSTRAINT uq_genres_genre_name
		UNIQUE (genre_name)
);

# Table #7: Order Details
-- Associative table between orders and inventory: one row per book in an
-- order, with the number of copies. Composite primary key
-- (order_id, isbn), so a book appears at most once per order; quantity
-- must be at least 1.
CREATE TABLE IF NOT EXISTS order_details (
	order_id INT,
    isbn VARCHAR(13),
    quantity INT NOT NULL,
    PRIMARY KEY (order_id, isbn),
    CONSTRAINT fk_order_details_orders
		FOREIGN KEY (order_id)
        REFERENCES orders (order_id),
	CONSTRAINT fk_order_details_inventory
		FOREIGN KEY (isbn)
        REFERENCES inventory (isbn),
	CONSTRAINT chk_order_details_quantity
		CHECK (quantity > 0)
);

# Table #8: Book Authors
-- Associative table between authors and inventory: which author(s) wrote
-- each book. Composite primary key (author_id, isbn).
CREATE TABLE IF NOT EXISTS book_authors (
	author_id INT,
    isbn VARCHAR(13),
    PRIMARY KEY(author_id, isbn),
    CONSTRAINT fk_book_authors_authors
		FOREIGN KEY (author_id)
        REFERENCES authors (author_id),
	CONSTRAINT fk_book_authors_inventory
		FOREIGN KEY (isbn)
        REFERENCES inventory (isbn)
);

# Table #9: Book Genres
-- Associative table between genres and inventory: which genre(s) each book
-- is filed under. Composite primary key (genre_id, isbn).
CREATE TABLE IF NOT EXISTS book_genres (
	genre_id INT,
    isbn VARCHAR(13),
    PRIMARY KEY(genre_id, isbn),
    CONSTRAINT fk_book_genres_genres
		FOREIGN KEY (genre_id)
        REFERENCES genres (genre_id),
	CONSTRAINT fk_book_genres_inventory
		FOREIGN KEY (isbn)
        REFERENCES inventory (isbn)
);

# Table #10: Price History
-- One row per price change, written automatically by the UPDATE trigger
-- trg_inventory_after_update (04). Nothing writes to it directly.
CREATE TABLE IF NOT EXISTS price_history (
    history_id INT AUTO_INCREMENT,
    isbn VARCHAR(13) NOT NULL,
    old_price DECIMAL(6, 2) NOT NULL,
    new_price DECIMAL(6, 2) NOT NULL,
    changed_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (history_id),
    CONSTRAINT fk_price_history_inventory
        FOREIGN KEY (isbn)
        REFERENCES inventory (isbn)
        ON DELETE CASCADE   -- if a book is removed, its history goes with it
);
