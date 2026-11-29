FROM node:24-bookworm

ARG OPENCODE_VERSION=2.2.4

RUN npm i -g "@opencode/cli@${OPENCODE_VERSION}"  && \
   installed_version_raw="$(opencode --version)" && \
   installed_version="${installed_version_raw#opencode v}" && \
   echo "Installed opencode version: ${installed_version}" && \
   if [ "${OPENCODE_VERSION}" != "latest" ] && [ "${installed_version}" != "${OPENCODE_VERSION}" ]; then \
   echo "Expected opencode version ${OPENCODE_VERSION}, got ${installed_version}" >&2; \
   exit 1; \
   fi

RUN userdel -r node && \
    groupadd -g 1000 opencode && \
    useradd -m -u 1000 -g opencode -s /bin/bash opencode && \
    mkdir -p /home/opencode/.local/share/opencode \
             /home/opencode/.local/state/opencode \
             /home/opencode/.config/opencode \
             /home/opencode/.cache/opencode \
             /workspace && \
    chown -R opencode:opencode /home/opencode /workspace

WORKDIR /workspace

COPY --chmod=0755 entrypoint.sh /usr/local/bin/entrypoint.sh
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["opencode", "serve", "--hostname", "0.0.0.0", "--port", "4096"]