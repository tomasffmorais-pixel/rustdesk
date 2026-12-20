FROM node:22-bookworm-slim AS build

ARG WEB_SOURCE_REF=18e048b783bc4d7fc4b3ec69c794c27d30f050f1
ARG FLUTTER_VERSION=3.24.5
ARG FLUTTER_SHA256=a7c82f551a9eae018e078f6bb186171e5a77920d35a3d75a61d9a593d0a9e4ae

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl git wget xz-utils unzip libglu1-mesa \
 && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL -o /tmp/flutter.tar.xz \
      "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" \
 && echo "${FLUTTER_SHA256}  /tmp/flutter.tar.xz" | sha256sum -c - \
 && mkdir -p /opt \
 && tar -xf /tmp/flutter.tar.xz -C /opt \
 && rm /tmp/flutter.tar.xz

ENV PATH="/opt/flutter/bin:${PATH}"
WORKDIR /src

# The RustDesk Web V2 Dart shell is public in rustdesk/rustdesk, but its JS
# protocol core is not. This pinned community implementation supplies that core.
RUN git clone https://github.com/temandroid/rustdesk-web.git rustdesk-web \
 && git -C rustdesk-web checkout --detach "${WEB_SOURCE_REF}"

WORKDIR /src/rustdesk-web
COPY patches/rustdesk-web-shell.patch /tmp/rustdesk-web-shell.patch
RUN cp /tmp/rustdesk-web-shell.patch patches/rustdesk-web-shell.patch \
 && (flutter config --no-analytics >/dev/null 2>&1 || true)
RUN BASE_HREF=/web/ \
    SOURCE_URL="https://github.com/temandroid/rustdesk-web/tree/${WEB_SOURCE_REF}" \
    bash scripts/build-release.sh

FROM caddy:2-alpine
RUN apk add --no-cache jq
COPY --from=build /src/rustdesk-web/dist-web /srv/web
COPY web-client/deploy/Caddyfile /etc/caddy/Caddyfile
COPY web-client/deploy/entrypoint.sh /usr/local/bin/rustdesk-web-entrypoint
RUN chmod +x /usr/local/bin/rustdesk-web-entrypoint

ENTRYPOINT ["/usr/local/bin/rustdesk-web-entrypoint"]
