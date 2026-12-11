#!/usr/bin/env bash
# Empaqueta la imagen y publica el release en GitHub.
#
#   build/make-release.sh /Volumes/VM/k3n0s.img 0.0.1 [--publish]
set -Eeuo pipefail

IMG=${1:?uso: build/make-release.sh <imagen.img> <version> [--publish]}
VER=${2:?falta la versión}
PUBLISH=0
[ "${3:-}" = "--publish" ] && PUBLISH=1

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
OUT="$ROOT/dist/release-v$VER"
BASE="k3n0sos-v$VER-aarch64.img.gz"

say() { printf '\033[1;36m== %s\033[0m\n' "$*"; }

[ -f "$IMG" ] || { echo "No existe $IMG" >&2; exit 1; }
rm -rf "$OUT"; mkdir -p "$OUT"

case "$IMG" in
  *.gz) say "Ya viene comprimida: $(du -h "$IMG" | cut -f1)"; cp "$IMG" "$OUT/$BASE" ;;
  *)    say "Comprimiendo ($(du -h "$IMG" | cut -f1))"
        gzip -9 -c "$IMG" > "$OUT/$BASE" ;;
esac
TOTAL_SHA=$(shasum -a 256 "$OUT/$BASE" | awk '{print $1}')
TOTAL_BYTES=$(stat -f%z "$OUT/$BASE")

say "Partiendo en trozos de 1 GB"
split -b 1024m "$OUT/$BASE" "$OUT/$BASE."
rm -f "$OUT/$BASE"

{
  printf 'total %s %s\n' "$TOTAL_SHA" "$TOTAL_BYTES"
  for p in "$OUT/$BASE".*; do
    printf 'part %s %s %s\n' "$(basename "$p")" "$(shasum -a 256 "$p" | awk '{print $1}')" "$(stat -f%z "$p")"
  done
} > "$OUT/parts.txt"

cat "$OUT/parts.txt"

if [ "$PUBLISH" = 1 ]; then
  say "Publicando v$VER"
  for d in "$ROOT"/dist/K3n0sOS-"$VER"-arm64.dmg; do
    [ -f "$d" ] && cp "$d" "$OUT/"
  done
  cd "$OUT"
  gh release create "v$VER" \
    --repo Max-D-Hollow/K3n0sOS \
    --title "K3n0sOS v$VER" \
    --notes-file "$ROOT/docs/RELEASE-v$VER.md" \
    $BASE.* parts.txt K3n0sOS-*.dmg 2>&1 | tail -3
  say "Assets subidos"
fi
