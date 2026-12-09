#!/bin/sh
# Start the Full Price Books dashboard in a container.
# Secrets are never baked into the image. Supply them at runtime, one of:
#   1. A file at /etc/secrets/secrets.toml (Render secret file named "secrets.toml",
#      or `docker run -v "$PWD/.streamlit/secrets.toml:/etc/secrets/secrets.toml:ro"`).
#   2. The whole TOML in the env var STREAMLIT_SECRETS_TOML.
# Either way it ends up at ~/.streamlit/secrets.toml, one of the paths Streamlit reads.
set -eu

secrets_dir="$HOME/.streamlit"
mkdir -p "$secrets_dir"

if [ -f /etc/secrets/secrets.toml ]; then
    [ -r /etc/secrets/secrets.toml ] || echo "warning: /etc/secrets/secrets.toml is not readable by $(id -u); try chmod 644 on the host file" >&2
    ln -sf /etc/secrets/secrets.toml "$secrets_dir/secrets.toml"
elif [ -n "${STREAMLIT_SECRETS_TOML:-}" ]; then
    umask 077
    printf '%s\n' "$STREAMLIT_SECRETS_TOML" > "$secrets_dir/secrets.toml"
else
    echo "warning: no secrets found (/etc/secrets/secrets.toml or STREAMLIT_SECRETS_TOML); the app will not reach the database" >&2
fi

exec streamlit run dashboard/app.py \
    --server.port="${PORT:-8501}" \
    --server.address=0.0.0.0 \
    --server.headless=true \
    "$@"
