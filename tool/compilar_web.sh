#!/usr/bin/env bash
# Compila la versión web lista para publicar (equivalente a COMPILAR_WEB.ps1).
# Uso: tool/compilar_web.sh [--base-href /ruta/]  (otros argumentos pasan a flutter build web)
set -euo pipefail
cd "$(dirname "$0")/.."
flutter build web --release --no-web-resources-cdn "$@"
raiz=build/web
( cd "$raiz" && find . -type f \
    ! -name offline-assets.json ! -name offline-worker.js ! -name flutter_service_worker.js \
    ! -name '.*' ! -name _headers ! -name _redirects ! -path './bodega3d/*' ! -name '*.map' ! -name '*.symbols' | sed 's|^\./||' | sort ) \
  | python3 -c 'import json,sys; print(json.dumps([l.strip() for l in sys.stdin], indent=1))' \
  > "$raiz/offline-assets.json"
version=$(date -u +%Y%m%d%H%M%S)
sed "s/__BUILD_VERSION__/$version/" web/offline-worker.js > "$raiz/offline-worker.js"
echo "Web lista en $raiz ($(wc -l < "$raiz/offline-assets.json") recursos para uso sin conexión)."
