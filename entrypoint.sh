
#!/bin/sh
set -eu

export HOME=/home/opencode
export USER=opencode
export LOGNAME=opencode

# --------------------------------------------------
# Verify execution identity
# --------------------------------------------------
if [ "$(id -u)" != "${OPENCODE_UID}" ] || \
   [ "$(id -g)" != "${OPENCODE_GID}" ]; then
    echo "ERROR: Invalid OpenCode execution identity." >&2
    echo "Expected: ${OPENCODE_UID}:${OPENCODE_GID}" >&2
    echo "Current:  $(id -u):$(id -g)" >&2
    exit 1
fi

# --------------------------------------------------
# Verify HOME
# --------------------------------------------------
if [ ! -d "$HOME" ] || [ ! -w "$HOME" ]; then
    echo "ERROR: HOME is not writable: $HOME" >&2
    exit 1
fi

exec "$@"
