#!/usr/bin/env bash
# Escáner de secretos. Aborta si el export contiene material sensible.
# Uso: bash build/secret-scan.sh <directorio-del-export>
set -uo pipefail

DIR=${1:-}
[ -d "$DIR" ] || { echo "Uso: $0 <directorio>" >&2; exit 2; }

fail=0
hit() { printf '  ✗ %s\n' "$*"; fail=1; }

echo "== Escaneando $DIR"

# 1) Nombres de archivo que no deben existir
while IFS= read -r f; do
  hit "archivo sensible: $f"
done < <(find "$DIR" -type f \
  \( -name 'id_rsa*' -o -name 'id_ed25519*' -o -name 'id_ecdsa*' \
     -o -name '*.pem' -o -name '*.key' -o -name '.netrc' \
     -o -name 'credentials*' -o -name '*token*' -o -name '.env' \
     -o -name 'known_hosts' -o -name 'authorized_keys' \) 2>/dev/null)

# 2) Contenido: claves y tokens conocidos
PATTERNS='BEGIN (OPENSSH|RSA|EC|DSA|PGP) PRIVATE KEY|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|sk-[A-Za-z0-9]{20,}|AKIA[0-9A-Z]{16}|xox[baprs]-[A-Za-z0-9-]{10,}|AIza[0-9A-Za-z_-]{30,}|shpat_[0-9a-f]{32}|"(password|passwd|secret|token|api[_-]?key|private[_-]?key|auth[_-]?token)"[[:space:]]*:[[:space:]]*"[^"]{6,}"|-----BEGIN'

while IFS= read -r line; do
  hit "posible secreto -> $line"
done < <(grep -rIE --binary-files=without-match -n "$PATTERNS" "$DIR" 2>/dev/null \
  | grep -v '/wallpaper/' \
  | head -50)

# 3) machine-id / host keys
grep -rqs '^[0-9a-f]\{32\}$' "$DIR" && hit "posible machine-id"

if [ "$fail" = 1 ]; then
  echo "== RESULTADO: FALLIDO. No empaquetes esto."
  exit 1
fi
echo "== RESULTADO: limpio."
