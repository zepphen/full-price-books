#!/usr/bin/env python3
"""
02_fetch_books.py -- Full Price Books: build the sample data for our database.

What it produces (in ./books_output/):
  02a_insert_books.sql   INSERTs for publishers, genres, authors, inventory,
                         book_authors, book_genres (in foreign-key order)
  02b_insert_customers_orders.sql
                         generated customers, orders and order_details that
                         only reference the books above
  02_books_raw.csv          one row per book, with the real data pulled from the
                         Google Books API (the assignment asks us to include
                         imported data files)

How the books are chosen:
  We keep a hand-picked list of well-known books (BOOKS below), each with the
  genre(s) our store files it under and its author(s). For every entry the
  script looks the book up in the Google Books API and takes a real edition's
  ISBN-13, publisher and publication date (and rating / list price when Google
  has them). Searching by subject instead pulled in textbooks and essays
  *about* a genre, so we pick the books and let Google supply the facts.

What is REAL vs GENERATED:
  real      -> ISBN, publisher, release date (Google Books); title and author
               names (our list, matched to the Google edition)
  generated -> customers, orders, stock (our store's own data, which no
               public API has); buy price when Google has no list price;
               rating + review count when Google has fewer than
               MIN_GOOGLE_RATINGS ratings (flagged rating_source = generated
               in the CSV). Values come from a fixed random seed, but Google's
               results can change over time, so the team should all use the
               ONE generated output, not each re-run the script.

Usage:
  export GOOGLE_BOOKS_API_KEY="your-key-here"     (macOS/Linux)
  python3 02_fetch_books.py

Only the Python standard library is used -- nothing to pip install.
"""

import csv
import json
import math
import os
import random
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from datetime import date, timedelta

# ----------------------------------------------------------------------
# SETTINGS
# ----------------------------------------------------------------------

GENRES = {
    "Science Fiction":
        "Speculative stories built on science and technology, from space travel to artificial intelligence.",
    "Fantasy":
        "Stories set in imagined worlds with magic, mythical creatures, and epic quests.",
    "Mystery":
        "Crime and detective fiction centered on solving a puzzle, usually a murder.",
    "Thriller":
        "Fast-paced, high-stakes fiction built around danger, suspense, and conspiracy.",
    "Romance":
        "Fiction focused on a central love story with an emotionally satisfying ending.",
    "Historical Fiction":
        "Novels set in a real past era, blending historical events with invented characters.",
    "Biography":
        "True accounts of real people's lives, written by themselves or others.",
    "Self-Help":
        "Practical nonfiction aimed at personal growth, habits, productivity, and wellbeing.",
}

# (title as stored in our database, [(first name, last name), ...], [genres])
BOOKS = [
    # Science Fiction
    ("Dune", [("Frank", "Herbert")], ["Science Fiction"]),
    ("The Martian", [("Andy", "Weir")], ["Science Fiction"]),
    ("Project Hail Mary", [("Andy", "Weir")], ["Science Fiction"]),
    ("Ender's Game", [("Orson Scott", "Card")], ["Science Fiction"]),
    ("The Left Hand of Darkness", [("Ursula K.", "Le Guin")], ["Science Fiction"]),
    ("Foundation", [("Isaac", "Asimov")], ["Science Fiction"]),
    ("Ready Player One", [("Ernest", "Cline")], ["Science Fiction", "Thriller"]),
    # Fantasy
    ("The Hobbit", [("J. R. R.", "Tolkien")], ["Fantasy"]),
    ("A Wizard of Earthsea", [("Ursula K.", "Le Guin")], ["Fantasy"]),
    ("Mistborn: The Final Empire", [("Brandon", "Sanderson")], ["Fantasy"]),
    ("The Way of Kings", [("Brandon", "Sanderson")], ["Fantasy"]),
    ("The Name of the Wind", [("Patrick", "Rothfuss")], ["Fantasy"]),
    ("Throne of Glass", [("Sarah J.", "Maas")], ["Fantasy"]),
    ("Crown of Midnight", [("Sarah J.", "Maas")], ["Fantasy", "Romance"]),
    ("Good Omens", [("Terry", "Pratchett"), ("Neil", "Gaiman")], ["Fantasy"]),
    # Mystery
    ("The ABC Murders", [("Agatha", "Christie")], ["Mystery"]),
    ("Murder on the Orient Express", [("Agatha", "Christie")], ["Mystery"]),
    ("And Then There Were None", [("Agatha", "Christie")], ["Mystery"]),
    ("The Girl with the Dragon Tattoo", [("Stieg", "Larsson")], ["Mystery", "Thriller"]),
    ("The Lincoln Lawyer", [("Michael", "Connelly")], ["Mystery", "Thriller"]),
    ("The Black Echo", [("Michael", "Connelly")], ["Mystery"]),
    # Thriller
    ("Gone Girl", [("Gillian", "Flynn")], ["Thriller", "Mystery"]),
    ("The Silent Patient", [("Alex", "Michaelides")], ["Thriller", "Mystery"]),
    ("The Da Vinci Code", [("Dan", "Brown")], ["Thriller", "Mystery"]),
    ("Angels & Demons", [("Dan", "Brown")], ["Thriller"]),
    ("The Firm", [("John", "Grisham")], ["Thriller"]),
    ("The Runaway Jury", [("John", "Grisham")], ["Thriller"]),
    # Romance
    ("Pride and Prejudice", [("Jane", "Austen")], ["Romance"]),
    ("Emma", [("Jane", "Austen")], ["Romance"]),
    ("It Ends with Us", [("Colleen", "Hoover")], ["Romance"]),
    ("November 9", [("Colleen", "Hoover")], ["Romance"]),
    ("The Notebook", [("Nicholas", "Sparks")], ["Romance"]),
    ("Me Before You", [("Jojo", "Moyes")], ["Romance"]),
    ("Outlander", [("Diana", "Gabaldon")], ["Romance", "Historical Fiction"]),
    # Historical Fiction
    ("The Book Thief", [("Markus", "Zusak")], ["Historical Fiction"]),
    ("All the Light We Cannot See", [("Anthony", "Doerr")], ["Historical Fiction"]),
    ("The Nightingale", [("Kristin", "Hannah")], ["Historical Fiction"]),
    ("The Pillars of the Earth", [("Ken", "Follett")], ["Historical Fiction"]),
    ("Lessons in Chemistry", [("Bonnie", "Garmus")], ["Historical Fiction"]),
    ("The Kite Runner", [("Khaled", "Hosseini")], ["Historical Fiction"]),
    # Biography
    ("Steve Jobs", [("Walter", "Isaacson")], ["Biography"]),
    ("Einstein: His Life and Universe", [("Walter", "Isaacson")], ["Biography"]),
    ("The Wright Brothers", [("David", "McCullough")], ["Biography"]),
    ("Educated", [("Tara", "Westover")], ["Biography"]),
    ("Becoming", [("Michelle", "Obama")], ["Biography"]),
    ("I'm Glad My Mom Died", [("Jennette", "McCurdy")], ["Biography"]),
    # Self-Help
    ("Atomic Habits", [("James", "Clear")], ["Self-Help"]),
    ("The 7 Habits of Highly Effective People", [("Stephen R.", "Covey")], ["Self-Help"]),
    ("How to Win Friends and Influence People", [("Dale", "Carnegie")], ["Self-Help"]),
    ("Mindset", [("Carol S.", "Dweck")], ["Self-Help"]),
    ("Deep Work", [("Cal", "Newport")], ["Self-Help"]),
    ("The Power of Habit", [("Charles", "Duhigg")], ["Self-Help"]),
]

# Publisher name variants Google returns for the same company -> one name.
PUBLISHER_ALIASES = {
    "harpercollins": "HarperCollins", "harper collins": "HarperCollins",
    "harper": "HarperCollins", "harperluxe": "HarperCollins",
    "harper perennial": "HarperCollins",
    "w. w. norton": "W. W. Norton", "w.w. norton": "W. W. Norton",
    "simon and schuster": "Simon & Schuster", "simon & schuster": "Simon & Schuster",
    "penguin": "Penguin", "penguin books": "Penguin", "penguin uk": "Penguin",
    "random house": "Random House", "random house trade paperbacks": "Random House",
    "macmillan": "Macmillan", "st. martin's press": "St. Martin's Press",
    "houghton mifflin harcourt": "Houghton Mifflin Harcourt",
    "little, brown": "Little, Brown", "little brown": "Little, Brown",
    "little, brown and company": "Little, Brown",
}
# Legal-form suffixes only, so real imprint names like "Tor Books" or
# "Grand Central Publishing" stay as they are.
PUBLISHER_SUFFIXES = (" publishers", ", inc.", " inc.", " inc", ", incorporated",
                      " incorporated", " & company", " and company", ", usa", " usa",
                      " llc", " ltd", " limited")

# typical average rating per genre, used when a rating has to be generated
GENRE_RATING_CENTER = {
    "Science Fiction": 4.15, "Fantasy": 4.25, "Mystery": 4.0, "Thriller": 3.85,
    "Romance": 3.95, "Historical Fiction": 4.3, "Biography": 4.2, "Self-Help": 3.9,
}

# Reprint / self-publishing / stage-play imprints whose editions we skip
SKIP_PUBLISHERS = {"lulu.com", "createspace", "createspace independent publishing platform",
                   "independently published", "arkenza books", "samuel french",
                   "digireads.com", "general press",
                   # Google uses this as a placeholder for many distributed titles
                   "national geographic books",
                   # a person's name in the publisher field (foreign reprint)
                   "valerio massimo de angelis"}

# Only English-language ISBN groups (978-0 / 978-1). Bloomsbury's 978-1-350
# block is its academic / Methuen Drama list (stage-play scripts), so skip it.
ENGLISH_ISBN_PREFIXES = ("9780", "9781")
SKIP_ISBN_PREFIXES = ("9781350",)

# When Google has several good editions, prefer the book's usual US publisher
PREFERRED_PUBLISHERS = {
    "Outlander": ["Dell", "Delacorte", "Random House", "Bantam"],
    "The Kite Runner": ["Riverhead"],
    "The Name of the Wind": ["DAW", "Penguin"],
    "Murder on the Orient Express": ["William Morrow", "HarperCollins"],
    "And Then There Were None": ["William Morrow", "HarperCollins"],
    "The ABC Murders": ["William Morrow", "HarperCollins"],
    "Lessons in Chemistry": ["Doubleday"],
    "The Book Thief": ["Knopf", "Alfred A. Knopf", "Random House"],
}

# Other titles Google uses for the same book (lowercase)
TITLE_ALIASES = {"November 9": ["9-nov", "november nine"]}

MIN_GOOGLE_RATINGS = 10      # trust Google's rating only with this many ratings
MAX_TITLE_LEN = 50           # inventory.book_name is VARCHAR(50)
MAX_NAME_LEN = 50            # publisher_name / author names are VARCHAR(50)
RANDOM_SEED = 4321           # same seed -> same generated values for the team
OUT_DIR = "books_output"
API_URL = "https://www.googleapis.com/books/v1/volumes"

NUM_CUSTOMERS = 40
FIRST_ORDER_DATE = "2023-01-15"
TODAY = "2026-11-20"         # fixed so the output is reproducible


# ----------------------------------------------------------------------
# GOOGLE BOOKS LOOKUP
# ----------------------------------------------------------------------

def search(query, api_key):
    params = {"q": query, "printType": "books", "langRestrict": "en",
              "maxResults": 40, "key": api_key}
    url = API_URL + "?" + urllib.parse.urlencode(params)
    for attempt in range(3):
        try:
            with urllib.request.urlopen(url, timeout=10) as resp:
                return json.load(resp).get("items", [])
        except (urllib.error.URLError, TimeoutError) as e:
            if not isinstance(e, urllib.error.HTTPError):
                if attempt < 2:
                    continue
                sys.exit(f"Could not reach Google Books: {e}")
            if e.code in (429, 500, 503) and attempt < 2:
                print(f"(Google busy, retrying)", end=" ", flush=True)
                time.sleep(2 * (attempt + 1))
                continue
            body = e.read().decode(errors="replace")
            sys.exit(f"Google Books returned HTTP {e.code}:\n{body[:500]}")
    return []


def isbn13(info):
    for ident in info.get("industryIdentifiers", []):
        if ident.get("type") == "ISBN_13" and len(ident["identifier"]) == 13:
            return ident["identifier"]
    return None


def to_date(published):
    """'2021-05-04' / '2021-05' / '2021' -> valid 'YYYY-MM-DD', else None."""
    if not published:
        return None
    parts = published.split("-")
    try:
        year = int(parts[0])
        month = int(parts[1]) if len(parts) > 1 else 1
        day = int(parts[2][:2]) if len(parts) > 2 else 1
        return date(year, month, day).isoformat()
    except (ValueError, IndexError):
        return None


def normalize_publisher(name):
    name = " ".join(name.split())
    key = name.lower()
    if key in PUBLISHER_ALIASES:
        return PUBLISHER_ALIASES[key]
    for suffix in PUBLISHER_SUFFIXES:
        if key.endswith(suffix) and len(key) > len(suffix) + 2:
            trimmed = name[: -len(suffix)].rstrip(" ,")
            return PUBLISHER_ALIASES.get(trimmed.lower(), trimmed)
    return name


def fits_charset(text):
    """The team's Azure tables use utf8mb3, which can't store 4-byte characters."""
    return all(ord(ch) <= 0xFFFF for ch in text)


def _norm(text):
    """lowercase, '&' -> 'and', drop punctuation and extra spaces"""
    text = (text or "").lower().replace("&", " and ")
    return " ".join("".join(ch if ch.isalnum() else " " for ch in text).split())


def same_title(ours, info):
    """True when Google's edition is the book on our list: the title (plus
    subtitle) must equal our title, or be our title followed only by a
    subtitle. Rejects other books in a series ("An Echo in the Bone" for
    "Outlander"), box sets ("Me Before You & After You") and special
    editions ("Dune (Movie Tie-In)", "Atomic Habits (Tamil)")."""
    title = info.get("title") or ""
    # "The Book Thief (Anniversary Edition)" -> "The Book Thief"; but tie-ins,
    # translations etc. in parentheses are caught by bad_edition() first
    if "(" in title and title.rstrip().endswith(")"):
        title = title[: title.index("(")].strip()
    full = _norm(title + " " + (info.get("subtitle") or ""))
    want = _norm(ours)
    if _norm(title) in [_norm(a) for a in TITLE_ALIASES.get(ours, [])] + [want]:
        return True
    if full == want:
        return True
    # "Mistborn" + subtitle "The Final Empire" == "Mistborn: The Final Empire"
    if _norm(title) == want.split(" ", 1)[0] and full == want:
        return True
    # our title followed by a real subtitle (Google gives it after a colon)
    raw = title.lower()
    return raw.startswith(ours.lower() + ":") and not any(
        w in raw for w in ("tie-in", "summary", "study guide", "box set", "collection"))


BAD_EDITION_WORDS = ("large print", "lp", "summary", "study guide", "tie-in", "tie in",
                     "sparknotes", "cliffsnotes", "workbook", "analysis of", "box set",
                     "boxed set", "illustrated edition", "a play", "graphic novel",
                     "adapted by", "retold", "abridged", "tamil", "hindi", "spanish edition")


def bad_edition(info):
    """Editions we don't want on the shelf (matched as whole words, so
    "unabridged" or "a playful" are NOT rejected)."""
    import re
    t = ((info.get("title") or "") + " " + (info.get("subtitle") or "")).lower()
    if any(re.search(r"(?<![a-z])" + re.escape(w) + r"(?![a-z])", t)
           for w in BAD_EDITION_WORDS):
        return True
    if (info.get("language") or "en") != "en":
        return True
    return False


def lookup(title, authors):
    """Find a real edition of this book. Returns a dict or None."""
    surname = authors[0][1]
    items = search(f'intitle:"{title}" inauthor:"{surname}"', API_KEY)
    candidates = []
    for item in items:
        info = item.get("volumeInfo", {})
        isbn = isbn13(info)
        publisher = normalize_publisher((info.get("publisher") or "").strip())
        release = to_date(info.get("publishedDate"))
        if not isbn or not publisher or not release or release > TODAY or bad_edition(info):
            continue
        if not isbn.startswith(ENGLISH_ISBN_PREFIXES) or isbn.startswith(SKIP_ISBN_PREFIXES):
            continue
        if len(publisher) > MAX_NAME_LEN or not fits_charset(publisher):
            continue
        if not any(surname.lower() in a.lower() for a in info.get("authors", [])):
            continue
        if publisher.lower() in SKIP_PUBLISHERS or not same_title(title, info):
            continue
        candidates.append({
            "isbn": isbn,
            "googleTitle": info.get("title"),
            "publisher": publisher,
            "releaseDate": release,
            "googleRating": info.get("averageRating"),
            "googleRatingsCount": info.get("ratingsCount", 0) or 0,
            "listPrice": (item.get("saleInfo", {}).get("listPrice") or {}),
        })
    if not candidates:
        return None
    # 1. the book's usual publisher, if we listed one and Google has it
    hints = [h.lower() for h in PREFERRED_PUBLISHERS.get(title, [])]
    preferred = [c for c in candidates if any(h in c["publisher"].lower() for h in hints)]
    if preferred:
        candidates = preferred
    # 2. an edition with enough real ratings, else 3. the earliest edition
    #    (avoids recent reprints dated years after the book came out)
    rated = [c for c in candidates if c["googleRatingsCount"] >= MIN_GOOGLE_RATINGS]
    if rated:
        return rated[0]
    return sorted(candidates, key=lambda c: c["releaseDate"])[0]


# ----------------------------------------------------------------------
# SQL OUTPUT
# ----------------------------------------------------------------------

def q(value):
    """SQL literal: strings quoted with ' and \\ escaped, None -> NULL."""
    if value is None:
        return "NULL"
    if isinstance(value, (int, float)):
        return str(value)
    return "'" + str(value).replace("\\", "\\\\").replace("'", "''") + "'"


def insert(table, columns, rows):
    if not rows:
        return ""
    values = ",\n".join("    (" + ", ".join(q(v) for v in r) + ")" for r in rows)
    return f"INSERT INTO {table} ({', '.join(columns)}) VALUES\n{values};\n\n"


CHARSET_LINE = "SET NAMES utf8mb4;\n\n"

RUN_ONCE_NOTE = (
    "-- Run each data file ONCE, in order: 02a, 02b, then\n"
    "-- 04_triggers_procedure_function.sql. Running a data file again fails\n"
    "-- with 'Duplicate entry' errors (the rows already exist). Running 02b\n"
    "-- after 04 would make the triggers subtract the sales from stock twice.\n"
)


# ----------------------------------------------------------------------
# GENERATED CUSTOMERS + ORDERS (no public source exists for these)
# ----------------------------------------------------------------------

FIRST = ["Maria", "James", "Aisha", "Daniel", "Sofia", "Marcus", "Priya", "Ethan",
         "Camila", "Noah", "Hannah", "Diego", "Leah", "Omar", "Grace", "Lucas",
         "Fatima", "Tyler", "Mei", "Isaiah", "Chloe", "Andre", "Nadia", "Owen",
         "Valeria", "Samuel", "Emily", "Kenji", "Rachel", "Mateo", "Zoe", "Hassan",
         "Olivia", "Ryan", "Elena", "Jamal", "Sara", "Victor", "Lily", "Aaron"]
LAST = ["Gonzalez", "Okafor", "Patel", "Nguyen", "Martinez", "Johnson", "Kim",
        "Rodriguez", "Williams", "Hernandez", "Brown", "Ali", "Garcia", "Chen",
        "Davis", "Lopez", "Thompson", "Reyes", "Wilson", "Khan", "Moore", "Flores",
        "Anderson", "Ramirez", "Taylor", "Sato", "Clark", "Torres", "Walker", "Shah",
        "Bennett", "Morales", "Singh", "Murphy", "Castillo", "Wright"]

# (country, weight, city line, max house number, [(street, postal code), ...])
# Each street is paired with a postal code in that part of the city.
PLACES = [
    ("USA", 9, "San Antonio, TX", 9899, [("Main Ave", "78205"), ("Broadway", "78209"),
                                         ("McCullough Ave", "78212"), ("Babcock Rd", "78249")]),
    ("USA", 5, "Austin, TX", 9899, [("Congress Ave", "78701"), ("S Lamar Blvd", "78704"),
                                    ("W William Cannon Dr", "78745")]),
    ("USA", 5, "Houston, TX", 9899, [("Westheimer Rd", "77006"), ("Kirby Dr", "77098"),
                                     ("Montrose Blvd", "77019")]),
    ("USA", 3, "Dallas, TX", 9899, [("Ross Ave", "75201"), ("Maple Ave", "75204"),
                                    ("Greenville Ave", "75206")]),
    ("USA", 1, "Phoenix, AZ", 9899, [("E Camelback Rd", "85016"), ("N Central Ave", "85012")]),
    ("USA", 1, "Denver, CO", 9899, [("E Colfax Ave", "80218"), ("Broadway", "80203")]),
    ("USA", 1, "Chicago, IL", 3999, [("N Clark St", "60614"), ("N Halsted St", "60657")]),
    ("USA", 1, "Atlanta, GA", 1999, [("Peachtree St NE", "30308"),
                                     ("Ponce de Leon Ave NE", "30308")]),
    ("Canada", 2, "Toronto, ON", 999, [("Queen St W", "M5V 2A9"), ("Yonge St", "M4Y 1X5"),
                                       ("King St W", "M5H 1A1")]),
    ("Canada", 2, "Vancouver, BC", 1999, [("Robson St", "V6E 1C3"), ("Granville St", "V6Z 1L2"),
                                          ("W Broadway", "V5Z 1J8")]),
    ("Mexico", 2, "Monterrey, NL", 999, [("Av. Constitucion", "64000"),
                                         ("Av. Eugenio Garza Sada", "64849")]),
    ("United Kingdom", 2, "London", 250, [("Camden Road", "NW1 9LS"),
                                          ("Marylebone High Street", "W1U 4QZ"),
                                          ("Upper Street", "N1 0PN")]),
]


def rand_date(rng, start, end):
    a, b = date.fromisoformat(start), date.fromisoformat(end)
    if b < a:
        return None
    return (a + timedelta(days=rng.randint(0, (b - a).days))).isoformat()


def make_customers(rng):
    customers, surname_uses = [], {}
    places = [p for p in PLACES for _ in range(p[1])]
    firsts = rng.sample(FIRST, NUM_CUSTOMERS)              # every first name once
    for first in firsts:
        last = rng.choice([l for l in LAST if surname_uses.get(l, 0) < 2])
        surname_uses[last] = surname_uses.get(last, 0) + 1
        country, _w, city, max_no, streets = rng.choice(places)
        street, code = rng.choice(streets)
        address = f"{rng.randint(1, max_no)} {street}, {city} {code}"
        birth = None if rng.random() < 0.15 else rand_date(rng, "1955-01-01", "2006-12-31")
        signup = rand_date(rng, FIRST_ORDER_DATE, "2026-10-31")
        customers.append([None, first, last, address, country, birth, signup])
    customers.sort(key=lambda c: (c[6], c[2], c[1]))      # ids follow sign-up order
    for i, c in enumerate(customers, start=1):
        c[0] = i
    return [tuple(c) for c in customers]


def make_orders(rng, customers, books):
    """Generate order history, selling from each book's starting stock.
    Returns orders, order lines and the stock LEFT after those sales."""
    remaining = {isbn: b["startStock"] for isbn, b in books.items()}
    popularity = {isbn: rng.choice([1, 1, 2, 3, 3, 5, 8]) for isbn in books}
    release = {isbn: b["releaseDate"] for isbn, b in books.items()}
    raw_orders = []                                        # (date, customer, lines)
    for cust in customers:
        n_orders = rng.choices([0, 1, 2, 3, 4, 6], weights=[1, 4, 5, 4, 2, 1])[0]
        # first purchase soon after signing up, later ones months apart, so
        # sales are spread across the years instead of bunching near today
        dates, d = [], date.fromisoformat(cust[6]) + timedelta(days=rng.randint(0, 45))
        for _ in range(n_orders):
            if d.isoformat() > TODAY:
                break
            dates.append(d.isoformat())
            d += timedelta(days=int(rng.expovariate(1 / 140)) + 7)
        for d in dates:
            # a book can only be bought after it was released and while in stock
            choices = [i for i, left in remaining.items() if left > 0 and release[i] <= d]
            if not choices:
                continue
            k = min(len(choices), rng.choices([1, 2, 3, 4], weights=[5, 4, 2, 1])[0])
            picks = set()
            while len(picks) < k:
                picks.add(rng.choices(choices, [popularity[i] for i in choices])[0])
            lines = []
            for isbn in sorted(picks):
                qty = min(remaining[isbn], rng.choices([1, 2, 3], weights=[8, 3, 1])[0])
                remaining[isbn] -= qty
                lines.append((isbn, qty))
            raw_orders.append((d, cust[0], lines))
    # order ids increase with purchase date, like a real AUTO_INCREMENT table
    raw_orders.sort(key=lambda o: (o[0], o[1]))
    orders, details = [], []
    for oid, (d, cid, lines) in enumerate(raw_orders, start=1):
        orders.append((oid, cid, d))
        details.extend((oid, isbn, qty) for isbn, qty in lines)
    return orders, details, remaining


def make_rating(rng, b):
    """Google's rating when it rests on enough ratings, else a realistic one."""
    if b["googleRating"] is not None and b["googleRatingsCount"] >= MIN_GOOGLE_RATINGS \
            and 1 <= b["googleRating"] <= 5:
        return round(float(b["googleRating"]), 1), int(b["googleRatingsCount"]), "google"
    center = GENRE_RATING_CENTER.get(b["genres"][0], 4.0)
    rating = min(4.9, max(2.8, round(rng.gauss(center, 0.25), 1)))
    reviews = int(min(5000, max(3, rng.lognormvariate(4.6, 1.1))))
    return rating, reviews, "generated"


# ----------------------------------------------------------------------
# MAIN
# ----------------------------------------------------------------------

API_KEY = None


def main():
    global API_KEY
    API_KEY = os.environ.get("GOOGLE_BOOKS_API_KEY")
    if not API_KEY:
        sys.exit("Set GOOGLE_BOOKS_API_KEY first (see the top of this file).")

    rng = random.Random(RANDOM_SEED)
    books, missing = {}, []
    print(f"Looking up {len(BOOKS)} books on Google Books (about a minute)...")
    for n, (title, authors, genres) in enumerate(BOOKS, start=1):
        if len(title) > MAX_TITLE_LEN:
            sys.exit(f"Title too long for the schema: {title}")
        print(f"  [{n:2d}/{len(BOOKS)}] {title}", end=" ... ", flush=True)
        found = lookup(title, authors)
        time.sleep(0.1)                                    # be polite to the API
        if found is None:
            print("not found, skipped", flush=True)
            missing.append(title)
            continue
        print("ok", flush=True)
        if found["isbn"] in books:                          # same edition twice
            missing.append(title)
            continue
        found.update(title=title, authors=authors, genres=genres)
        books[found["isbn"]] = found
    print(f"Found {len(books)} of {len(BOOKS)} books")
    if missing:
        print("Not found on Google (skipped):", "; ".join(missing))

    ordered = sorted(books.values(), key=lambda b: b["isbn"])

    # ---- prices, ratings, starting stock ---------------------------------
    for b in ordered:
        brng = random.Random(f"{RANDOM_SEED}-{b['isbn']}")   # per-book: stable values
        lp = b["listPrice"]
        if lp.get("currencyCode") == "USD" and lp.get("amount") and 3 <= lp["amount"] <= 60:
            b["buyPrice"] = round(float(lp["amount"]), 2)
        else:
            b["buyPrice"] = brng.choice([9.99, 12.99, 14.99, 16.99, 17.99, 18.99,
                                        19.99, 22.99, 24.99, 27.99, 29.99])
        b["rating"], b["reviews"], b["ratingSource"] = make_rating(brng, b)
        # a few titles start with only a handful of copies, so the best
        # sellers among them sell out through the generated orders
        b["startStock"] = brng.randint(3, 5) if brng.random() < 0.06 else brng.randint(15, 60)

    customers = make_customers(rng)
    orders, details, remaining = make_orders(rng, customers, books)
    for b in ordered:
        b["stock"] = remaining[b["isbn"]]                   # stock AFTER past sales
        b["sold"] = b["startStock"] - b["stock"]

    # ---- ids ------------------------------------------------------------
    publisher_ids, author_ids = {}, {}
    for b in ordered:
        publisher_ids.setdefault(b["publisher"], len(publisher_ids) + 1)
        for name in b["authors"]:
            author_ids.setdefault(name, len(author_ids) + 1)
    genre_ids = {g: i for i, g in enumerate(GENRES, start=1)}

    inventory_rows = [(b["isbn"], publisher_ids[b["publisher"]], b["title"], b["releaseDate"],
                       b["buyPrice"], b["stock"], b["rating"], b["reviews"]) for b in ordered]
    book_author_rows = sorted({(author_ids[n], b["isbn"]) for b in ordered for n in b["authors"]})
    book_genre_rows = sorted({(genre_ids[g], b["isbn"]) for b in ordered for g in b["genres"]})

    os.makedirs(OUT_DIR, exist_ok=True)
    with open(os.path.join(OUT_DIR, "02a_insert_books.sql"), "w", encoding="utf-8") as f:
        f.write(
            "-- =====================================================================\n"
            "-- 02a_insert_books.sql  (generated by 02_fetch_books.py)\n"
            "-- Real books: ISBN, publisher and release date come from the Google\n"
            "-- Books API for each title on our hand-picked list. release_date is\n"
            "-- the date of the edition we stock, not the book's first publication.\n"
            "-- Stock is what is\n"
            "-- left after the order history in 02b. Ratings are Google's when it\n"
            "-- has enough of them, otherwise generated (see 02_books_raw.csv).\n"
            "-- Genre names/descriptions are our store's own categories.\n"
            + RUN_ONCE_NOTE +
            "-- =====================================================================\n\n"
            + CHARSET_LINE +
            "-- Publishers of the books below\n"
            + insert("publishers", ["publisher_id", "publisher_name"],
                     [(i, n) for n, i in publisher_ids.items()])
            + "-- Store genres (our own categories)\n"
            + insert("genres", ["genre_id", "genre_name", "genre_description"],
                     [(i, g, GENRES[g]) for g, i in genre_ids.items()])
            + "-- Authors\n"
            + insert("authors", ["author_id", "first_name", "last_name"],
                     [(i, f_, l) for (f_, l), i in author_ids.items()])
            + "-- Books in stock (stock = copies left after the orders in 02b)\n"
            + insert("inventory", ["isbn", "publisher_id", "book_name", "release_date",
                                   "buy_price", "stock", "average_rating", "review_count"],
                     inventory_rows)
            + "-- Which author(s) wrote each book\n"
            + insert("book_authors", ["author_id", "isbn"], book_author_rows)
            + "-- Which genre(s) each book is filed under (some books are in two)\n"
            + insert("book_genres", ["genre_id", "isbn"], book_genre_rows))

    with open(os.path.join(OUT_DIR, "02b_insert_customers_orders.sql"), "w",
              encoding="utf-8") as f:
        f.write(
            "-- =====================================================================\n"
            "-- 02b_insert_customers_orders.sql  (generated by 02_fetch_books.py)\n"
            "-- Generated customers and their order history. Every order line uses\n"
            "-- a book from 02a, is dated on or after the customer's sign-up date and\n"
            "-- the book's release date, and order ids increase with purchase date.\n"
            "-- The stock values in 02a already account for these sales.\n"
            + RUN_ONCE_NOTE +
            "-- =====================================================================\n\n"
            + CHARSET_LINE +
            "-- Customers\n"
            + insert("customers", ["customer_id", "first_name", "last_name", "address",
                                   "country", "birth_date", "sign_up_date"], customers)
            + "-- Orders (one row per checkout)\n"
            + insert("orders", ["order_id", "customer_id", "purchase_date"], orders)
            + "-- Order details (one row per book in each order)\n"
            + insert("order_details", ["order_id", "isbn", "quantity"], details))

    with open(os.path.join(OUT_DIR, "02_books_raw.csv"), "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["isbn", "title", "google_title", "authors", "publisher", "release_date",
                    "genres", "average_rating", "review_count", "rating_source",
                    "buy_price", "starting_stock", "copies_sold", "stock"])
        for b in ordered:
            w.writerow([b["isbn"], b["title"], b["googleTitle"],
                        "; ".join(f"{fn} {ln}" for fn, ln in b["authors"]),
                        b["publisher"], b["releaseDate"], "; ".join(b["genres"]),
                        b["rating"], b["reviews"], b["ratingSource"], b["buyPrice"],
                        b["startStock"], b["sold"], b["stock"]])

    sold_out = sum(1 for b in ordered if b["stock"] == 0)
    print(f"{len(books)} books, {len(publisher_ids)} publishers, {len(author_ids)} authors, "
          f"{sold_out} sold out")
    print(f"{len(customers)} customers, {len(orders)} orders, {len(details)} order lines")
    print(f"Wrote {OUT_DIR}/02a_insert_books.sql, 02b_insert_customers_orders.sql "
          f"and 02_books_raw.csv")


if __name__ == "__main__":
    main()
