#!/usr/bin/env bash
set -eo pipefail

# ensure /app/data/logs and /app/data/ext directories exist
mkdir -p /app/data/{logs,ext}

# ensure /app/dist/bin is in PATH
if [[ ":$PATH:" != *":/app/dist/bin:"* ]]; then
  export PATH="/app/dist/bin:${PATH}"
fi

# if there's a genieacs.env in /app/data, source it to set extra environment variables
if [[ -f "/app/data/genieacs.env" ]]; then
  # shellcheck disable=SC1091
  source /app/data/genieacs.env
fi

# execute the command passed as arguments to the entrypoint
exec "$@"
