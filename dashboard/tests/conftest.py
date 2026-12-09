"""Shared test setup: make dashboard/ importable and start each test with empty caches."""

import sys
from pathlib import Path

import pytest

DASHBOARD = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(DASHBOARD))

import db  # noqa: E402


@pytest.fixture(autouse=True)
def clear_caches():
    """st.cache_data persists across tests in one process, so reset it."""
    db.query.clear()
    db._cached_revenue_report.clear()
    yield
    db.query.clear()
    db._cached_revenue_report.clear()
