# RSCode binaries need glibc 2.39+ (bookworm has 2.36); ubuntu 24.04 matches.
ARG BUILD_FROM=ubuntu:24.04
FROM ${BUILD_FROM}

ENV DEBIAN_FRONTEND=noninteractive

# Runtime deps: X server + VNC + noVNC web client, and RSCode's Linux libs
# (WebKitGTK 4.1, GTK 3, OpenSSL 3 — see rscode README).
RUN apt-get update && apt-get install -y --no-install-recommends \
    xvfb x11vnc novnc websockify \
    libwebkit2gtk-4.1-0 libgtk-3-0 libssl3 libxkbcommon-x11-0 \
    ca-certificates curl dpkg xz-utils file jq \
    && rm -rf /var/lib/apt/lists/*

COPY run.sh /run.sh
RUN chmod a+x /run.sh

# noVNC web client answers on 8080; a hang or dead websockify fails this.
HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
    CMD curl --fail -s http://127.0.0.1:8080/ || exit 1

CMD [ "/run.sh" ]