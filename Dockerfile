
FROM node:24.24.0-bookworm

ARG OPENCODE_VERSION=2.6.7
ARG OPENCODE_UID=1000
ARG OPENCODE_GID=1000

# --------------------------------------------------
# Validate UID/GID and check for collisions
# --------------------------------------------------
RUN set -eu; \
    for id in "${OPENCODE_UID}" "${OPENCODE_GID}"; do \
      case "$id" in \
        '' | *[!0-9]*) echo "ERROR: Invalid UID/GID: $id" >&2; exit 1 ;; \
      esac; \
      if [ "$id" -eq 0 ]; then \
        echo "ERROR: UID/GID 0 is not allowed" >&2; exit 1; \
      fi; \
    done; \
    if getent passwd "${OPENCODE_UID}" >/dev/null 2>&1 && \
       [ "$(getent passwd "${OPENCODE_UID}" | cut -d: -f1)" != "node" ]; then \
      echo "ERROR: UID ${OPENCODE_UID} is already in use" >&2; exit 1; \
    fi; \
    if getent group "${OPENCODE_GID}" >/dev/null 2>&1 && \
       [ "$(getent group "${OPENCODE_GID}" | cut -d: -f1)" != "node" ]; then \
      echo "ERROR: GID ${OPENCODE_GID} is already in use" >&2; exit 1; \
    fi

# --------------------------------------------------
# Install OpenCode
# --------------------------------------------------
# --------------------------------------------------
# Install OpenCode globally
# v1: opencode-ai
# v2+: @opencode/cli
# --------------------------------------------------
RUN set -eu; \
    case "${OPENCODE_VERSION}" in \
      0.* | 1.*) opencode_package="opencode-ai" ;; \
      latest | 2.* ) opencode_package="@opencode/cli" ;; \
      *) echo "Unsupported OpenCode version: ${OPENCODE_VERSION}" >&2; exit 1 ;; \
    esac; \
    npm install --global --no-audit --no-fund \
      --allow-scripts="${opencode_package}" \
      "${opencode_package}@${OPENCODE_VERSION}"; \
    installed_version_raw="$(opencode --version)"; \
    installed_version="$(printf '%s\n' "$installed_version_raw" \
      | sed -E 's/^opencode[[:space:]]+v?//')"; \
    echo "Installed OpenCode version: ${installed_version}"; \
    if [ "${OPENCODE_VERSION}" != "latest" ] && \
       [ "${installed_version}" != "${OPENCODE_VERSION}" ]; then \
      echo "Expected ${OPENCODE_VERSION}, got ${installed_version}" >&2; \
      exit 1; \
    fi

# --------------------------------------------------
# Configure dedicated user
# Rename existing node user/group (1000:1000)
# --------------------------------------------------
RUN groupmod --gid "${OPENCODE_GID}" node && \
    usermod --uid "${OPENCODE_UID}" node && \
    groupmod --new-name opencode node && \
    usermod --login opencode \
            --home /home/opencode \
            --move-home node

# --------------------------------------------------
# Create OpenCode directories
# --------------------------------------------------
RUN mkdir -p \
      /home/opencode/.local/share/opencode \
      /home/opencode/.local/state/opencode \
      /home/opencode/.config/opencode \
      /home/opencode/.cache/opencode \
      /workspaces && \
    chown -R "${OPENCODE_UID}:${OPENCODE_GID}" \
      /home/opencode /workspaces

# --------------------------------------------------
# Environment
# --------------------------------------------------
ENV HOME=/home/opencode \
    USER=opencode \
    LOGNAME=opencode \
    OPENCODE_UID=${OPENCODE_UID} \
    OPENCODE_GID=${OPENCODE_GID}

WORKDIR /workspaces

# --------------------------------------------------
# Entrypoint
# --------------------------------------------------
COPY --chmod=0755 entrypoint.sh /usr/local/bin/entrypoint.sh

USER ${OPENCODE_UID}:${OPENCODE_GID}

EXPOSE 4096

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]

CMD ["opencode", "serve", "--hostname", "0.0.0.0", "--port", "4096"]
