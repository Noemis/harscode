ARG BUILD_FROM=debian:bookworm-slim
FROM ${BUILD_FROM}

ENV DEBIAN_FRONTEND=noninteractive

# Runtime deps: X server + VNC + noVNC web client, and RSCode's Linux libs
# (WebKitGTK 4.1, GTK 3, OpenSSL 3 — see rscode README).
RUN apt-get update && apt-get install -y --no-install-recommends \
    xvfb x11vnc novnc websockify \
    libwebkit2gtk-4.1-0 libgtk-3-0 libssl3 \
    ca-certificates curl dpkg xz-utils file jq \
    && rm -rf /var/lib/apt/lists/*

COPY run.sh /run.sh
RUN chmod a+x /run.sh

CMD [ "/run.sh" ]