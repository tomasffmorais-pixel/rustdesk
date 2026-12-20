#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

FLUTTER_VERSION="${FLUTTER_VERSION:-3.24.5}"
FLUTTER_SHA256="${FLUTTER_SHA256:-a7c82f551a9eae018e078f6bb186171e5a77920d35a3d75a61d9a593d0a9e4ae}"
WEB_SOURCE_REF="${WEB_SOURCE_REF:-18e048b783bc4d7fc4b3ec69c794c27d30f050f1}"

echo "Installing Flutter ${FLUTTER_VERSION}..."
curl -fsSL -o "$WORK/flutter.tar.xz" \
  "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz"
echo "${FLUTTER_SHA256}  $WORK/flutter.tar.xz" | sha256sum -c -
tar -xf "$WORK/flutter.tar.xz" -C "$WORK"
export PATH="$WORK/flutter/bin:$PATH"
flutter --version

echo "Fetching the pinned RustDesk Web V2 browser core..."
git clone https://github.com/temandroid/rustdesk-web.git "$WORK/rustdesk-web"
git -C "$WORK/rustdesk-web" checkout --detach "$WEB_SOURCE_REF"
cp "$ROOT/patches/rustdesk-web-shell.patch" "$WORK/rustdesk-web/patches/rustdesk-web-shell.patch"

cd "$WORK/rustdesk-web"
flutter config --no-analytics >/dev/null 2>&1 || true
BASE_HREF=/ \
  SOURCE_URL="https://github.com/temandroid/rustdesk-web/tree/${WEB_SOURCE_REF}" \
  bash scripts/build-release.sh

rm -rf "$ROOT/public"
mkdir -p "$ROOT/public"
cp -a "$WORK/rustdesk-web/dist-web/." "$ROOT/public/"

# Link the custom Flutter-shell patch next to the protocol-core source link.
PUBLIC_SOURCE="https://github.com/tomasffmorais-pixel/rustdesk/tree/web-client-deploy/patches/rustdesk-web-shell.patch"
node - "$ROOT/public/index.html" "$PUBLIC_SOURCE" <<'NODE'
const fs = require("node:fs");
const file = process.argv[2];
const source = process.argv[3].replace(/&/g, "&amp;").replace(/"/g, "&quot;");
let html = fs.readFileSync(file, "utf8");
html = html.replace(
  "</body>",
  '<a id="rd-shell-source" href="' + source + '" target="_blank" rel="noopener" ' +
  'style="position:fixed;left:6px;bottom:22px;z-index:10;font:11px sans-serif;color:#888;opacity:.7;text-decoration:none">Web UI patch (AGPL-3.0)</a>\n</body>'
);
fs.writeFileSync(file, html);
NODE

echo "Static RustDesk Web client prepared in $ROOT/public"
