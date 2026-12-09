# Full Price Books dashboard (read-only Streamlit app).
# Build:  docker build -t fpb-dashboard .
# Run:    docker run --rm -p 8501:8501 \
#           -v "$PWD/.streamlit/secrets.toml:/etc/secrets/secrets.toml:ro" fpb-dashboard
# Secrets are supplied at runtime only (see dashboard/docker-entrypoint.sh).
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

RUN useradd --create-home --uid 10001 app
WORKDIR /app

# Dependencies first so this layer is cached when only app code changes.
COPY dashboard/requirements.txt dashboard/requirements.txt
RUN pip install -r dashboard/requirements.txt

# Only what the app needs at runtime.
COPY .streamlit/config.toml .streamlit/config.toml
COPY dashboard/ dashboard/
RUN chmod 0755 dashboard/docker-entrypoint.sh

USER app

EXPOSE 8501

HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
    CMD python -c "import os, urllib.request; urllib.request.urlopen('http://127.0.0.1:%s/_stcore/health' % os.environ.get('PORT', '8501'), timeout=4)" || exit 1

ENTRYPOINT ["/app/dashboard/docker-entrypoint.sh"]
