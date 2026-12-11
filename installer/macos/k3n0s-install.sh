#!/usr/bin/env bash
# K3n0sOS para Mac Apple Silicon.
# Instala UTM, descarga la imagen del sistema y te deja la VM arrancando.
#
#   curl -fsSL https://raw.githubusercontent.com/Max-D-Hollow/K3n0sOS/main/installer/macos/k3n0s-install.sh | bash
#
# K3n0sOS · Maxasum D.Hollow
set -Eeuo pipefail

VERSION="0.0.1"
BASE="https://github.com/Max-D-Hollow/K3n0sOS/releases/download/v${VERSION}"
WORK="$HOME/Library/Application Support/K3n0sOS"
VM_DIR="$HOME/K3n0sOS"
VM="$VM_DIR/K3n0sOS.utm"
UTM_DMG="https://github.com/utmapp/UTM/releases/latest/download/UTM.dmg"
ASSUME_YES=0
[ "${1:-}" = "--yes" ] && ASSUME_YES=1

B=$'\033[1m'; D=$'\033[2m'; C=$'\033[36m'; G=$'\033[32m'; Y=$'\033[33m'; R=$'\033[31m'; N=$'\033[0m'
step() { printf '\n%s▸ %s%s\n' "$C" "$*" "$N"; }
ok()   { printf '%s✓%s %s\n' "$G" "$N" "$*"; }
warn() { printf '%s!%s %s\n' "$Y" "$N" "$*"; }
die()  { printf '%s✗%s %s\n' "$R" "$N" "$*" >&2; exit 1; }
confirm() {
  [ "$ASSUME_YES" = 1 ] && return 0
  printf '%s [s/N]: ' "$1"; read -r a || true
  case "$a" in s|S|si|sí|y|Y) return 0 ;; *) return 1 ;; esac
}

banner() {
  printf '\033[2J\033[H'
  printf '%s' "$C"
  cat <<'EOF'
   ██╗  ██╗██████╗ ███╗   ██╗ ██████╗ ███████╗
   ██║ ██╔╝╚════██╗████╗  ██║██╔═████╗██╔════╝
   █████╔╝  █████╔╝██╔██╗ ██║██║██╔██║███████╗
   ██╔═██╗  ╚═══██╗██║╚██╗██║████╔╝██║╚════██║
   ██║  ██╗██████╔╝██║ ╚████║╚██████╔╝███████║
   ╚═╝  ╚═╝╚═════╝ ╚═╝  ╚═══╝ ╚═════╝ ╚══════╝
EOF
  printf '%s' "$N"
  printf '   %sK3n0sOS %s · instalador para Mac Apple Silicon%s\n' "$D" "$VERSION" "$N"
  printf '   %sdesarrollado por Maxasum D.Hollow%s\n\n' "$D" "$N"
}

preflight() {
  [ "$(uname -s)" = Darwin ] || die "Este instalador es para macOS."
  [ "$(uname -m)" = arm64 ] || die "K3n0sOS necesita un Mac con Apple Silicon (M1 o superior)."
  local major; major=$(sw_vers -productVersion | cut -d. -f1)
  [ "$major" -ge 13 ] || die "Necesitas macOS 13 o superior."
  local free; free=$(df -g "$HOME" | awk 'NR==2{print $4}')
  [ "${free:-0}" -ge 30 ] || die "Necesitas 30 GB libres en el disco. Tienes ${free} GB."
  ok "macOS $(sw_vers -productVersion) · arm64 · ${free} GB libres"
}

ensure_utm() {
  if [ -d /Applications/UTM.app ]; then ok "UTM ya instalado"; return 0; fi
  step "Instalando UTM"
  curl -fL --progress-bar -o /tmp/UTM.dmg "$UTM_DMG" || die "No pude descargar UTM."
  local mnt; mnt=$(hdiutil attach -nobrowse -readonly /tmp/UTM.dmg | awk '/\/Volumes\//{print $NF; exit}')
  [ -d "$mnt/UTM.app" ] || die "El DMG de UTM no contiene UTM.app"
  osascript -e "do shell script \"ditto '$mnt/UTM.app' /Applications/UTM.app && xattr -dr com.apple.quarantine /Applications/UTM.app\" with administrator privileges" \
    || die "No se pudo copiar UTM a /Applications."
  hdiutil detach "$mnt" -quiet || true
  rm -f /tmp/UTM.dmg
  ok "UTM instalado"
}

fetch_manifest() {
  step "Leyendo la lista del release"
  mkdir -p "$WORK"
  curl -fsSL -o "$WORK/parts.txt" "$BASE/parts.txt" || die "No encuentro el release v$VERSION."
  ok "$(grep -c '^part ' "$WORK/parts.txt") trozos"
}

download_with_hash() { # url, destino, sha256
  local url=$1 out=$2 sha=$3
  if [ -f "$out" ] && [ "$(shasum -a 256 "$out" | awk '{print $1}')" = "$sha" ]; then
    ok "ya descargado: $(basename "$out")"; return 0
  fi
  curl -fL --retry 3 -C - --progress-bar -o "$out" "$url" || die "Fallo al descargar $(basename "$out")"
  [ "$(shasum -a 256 "$out" | awk '{print $1}')" = "$sha" ] || { rm -f "$out"; die "Hash incorrecto: $(basename "$out")"; }
}

fetch_zstd() {
  local sha; sha=$(awk '$1=="zstd"{print $3}' "$WORK/parts.txt")
  download_with_hash "$BASE/zstd" "$WORK/zstd" "$sha"
  chmod +x "$WORK/zstd"
}

fetch_image() {
  mkdir -p "$WORK/parts"
  local total sha name psha
  total=$(awk '$1=="total"{print $3}' "$WORK/parts.txt")
  sha=$(awk '$1=="total"{print $2}' "$WORK/parts.txt")
  step "Descargando K3n0sOS"
  while read -r tag name psha rest; do
    [ "$tag" = part ] || continue
    download_with_hash "$BASE/$name" "$WORK/parts/$name" "$psha"
  done < "$WORK/parts.txt"

  if [ ! -f "$WORK/image.img" ]; then
    step "Uniendo y descomprimiendo"
    rm -f "$WORK/image.img.zst"
    cat "$WORK"/parts/* > "$WORK/image.img.zst"
    local got; got=$(shasum -a 256 "$WORK/image.img.zst" | awk '{print $1}')
    [ "$got" = "$sha" ] || die "La imagen no coincide con el hash. Vuelve a intentarlo."
    "$WORK/zstd" -d -q -o "$WORK/image.img" "$WORK/image.img.zst"
    rm -f "$WORK/image.img.zst"
  fi
  ok "Imagen lista ($(du -h "$WORK/image.img" | cut -f1))"
}

create_vm() {
  step "Creando la máquina virtual"
  if [ -d "$VM" ]; then
    warn "Ya existe $VM"
    confirm "¿Reemplazarla? Se perderá su contenido" || die "Cancelado."
    rm -rf "$VM"
  fi
  mkdir -p "$VM/Data"
  local uuid disk_uuid mac
  uuid=$(uuidgen); disk_uuid=$(uuidgen)
  mac=$(printf '52:54:00:%02X:%02X:%02X' $((RANDOM%256)) $((RANDOM%256)) $((RANDOM%256)))
  mv "$WORK/image.img" "$VM/Data/$disk_uuid.img"
  sed -e "s/__UUID__/$uuid/" -e "s/__DISK_UUID__/$disk_uuid/" \
      -e "s/__MAC__/$mac/" -e "s/__NAME__/K3n0sOS/" \
      "${TEMPLATE:-$WORK/config.template.plist}" > "$VM/config.plist"
  plutil -lint "$VM/config.plist" >/dev/null || die "Plantilla de VM inválida."
  printf '%s' "$uuid" > "$WORK/vm-uuid"
  ok "VM creada"
}

start_vm() {
  step "Arrancando K3n0sOS"
  open -a UTM "$VM" || die "No pude abrir UTM."
  sleep 4
  "/Applications/UTM.app/Contents/MacOS/utmctl" start "$(cat "$WORK/vm-uuid")" >/dev/null 2>&1 || \
    warn "Pulsa Play en UTM si no arrancó sola."
  ok "Primer arranque: te pedirá usuario, contraseña y el nombre de tu agente."
}

banner
preflight
[ -n "${TEMPLATE:-}" ] || TEMPLATE="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)/config.template.plist"
export TEMPLATE
fetch_manifest
ensure_utm
fetch_zstd
fetch_image
create_vm
start_vm

printf '\n%sListo.%s La VM queda en %s\n' "$B" "$N" "$VM"
printf '%sSiguiente: elige usuario y contraseña dentro de la máquina. Después entra directo a Hyprland.%s\n\n' "$D" "$N"
