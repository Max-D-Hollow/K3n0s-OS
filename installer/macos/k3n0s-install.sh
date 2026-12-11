#!/usr/bin/env bash
# K3n0sOS para Mac Apple Silicon.
# Instala su propio runtime (UTM), descarga el sistema, registra la máquina
# virtual y la arranca. El usuario no instala nada ni configura nada.
#
#   curl -fsSL https://raw.githubusercontent.com/Max-D-Hollow/K3n0sOS/main/installer/macos/k3n0s-install.sh | bash
#
# K3n0sOS · Maxasum D.Hollow
set -Eeuo pipefail

VERSION="0.0.1"
REPO="Max-D-Hollow/K3n0sOS"
BASE="https://github.com/${REPO}/releases/download/v${VERSION}"
WORK="$HOME/Library/Application Support/K3n0sOS"
RT="$WORK/runtime"
UTM="$RT/UTM.app"
UTMCTL="$UTM/Contents/MacOS/utmctl"
UTM_DMG="https://github.com/utmapp/UTM/releases/latest/download/UTM.dmg"
STAGE="$HOME/K3n0sOS"
VM_NAME="K3n0sOS"
ASSUME_YES=0
[ "${1:-}" = "--yes" ] && ASSUME_YES=1
GUI=${K3N0S_GUI:-0}

B=$'\033[1m'; D=$'\033[2m'; C=$'\033[36m'; G=$'\033[32m'; Y=$'\033[33m'; R=$'\033[31m'; N=$'\033[0m'
if [ "$GUI" = 1 ]; then B=; D=; C=; G=; Y=; R=; N=; fi

STEP=0; TOTAL_PARTS=0; TOTAL=0
step() {
  STEP=$((STEP + 1))
  [ "$GUI" = 1 ] && printf 'PROGRESS %s %s\n' "$STEP" "$TOTAL"
  printf '%s== %s%s\n' "$C" "$*" "$N"
}
ok()   { printf '%s✓%s %s\n' "$G" "$N" "$*"; }
warn() { printf '%s!%s %s\n' "$Y" "$N" "$*"; }
die()  { printf '%s✗%s %s\n' "$R" "$N" "$*" >&2; exit 1; }
confirm() {
  [ "$ASSUME_YES" = 1 ] && return 0
  printf '%s [s/N]: ' "$1"; read -r a || true
  case "$a" in s|S|si|sí|y|Y) return 0 ;; *) return 1 ;; esac
}

banner() {
  [ "$GUI" = 1 ] && return 0
  printf '\033[2J\033[H%s' "$C"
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
  step "Comprobando el equipo"
  [ "$(uname -s)" = Darwin ] || die "Este instalador es para macOS."
  [ "$(uname -m)" = arm64 ] || die "K3n0sOS necesita un Mac con Apple Silicon (M1 o superior)."
  local major; major=$(sw_vers -productVersion | cut -d. -f1)
  [ "$major" -ge 13 ] || die "Necesitas macOS 13 o superior."
  local free; free=$(df -g "$HOME" | awk 'NR==2{print $4}')
  [ "${free:-0}" -ge 30 ] || die "Necesitas 30 GB libres en el disco. Tienes ${free:-0} GB."
  ok "macOS $(sw_vers -productVersion) · arm64 · ${free} GB libres"
}

ensure_runtime() {
  if [ -x "$UTMCTL" ] && [ -d "$UTM" ]; then ok "Runtime ya instalado"; return 0; fi
  if [ -d /Applications/UTM.app ]; then
    # Si ya tiene UTM, usar el suyo: nada de descargar 290 MB otra vez.
    UTM=/Applications/UTM.app; UTMCTL="$UTM/Contents/MacOS/utmctl"
    ok "Uso el UTM instalado en Aplicaciones"
    return 0
  fi
  step "Instalando el motor de la máquina virtual"
  local dmg="$WORK/UTM.dmg" mnt
  mkdir -p "$RT"
  curl -fL --retry 3 -o "$dmg" "$UTM_DMG" || die "No pude descargar el motor."
  mnt=$(hdiutil attach -nobrowse -readonly "$dmg" 2>/dev/null | awk '/\/Volumes\//{sub(/.*\/Volumes\//,"/Volumes/"); print; exit}')
  [ -n "$mnt" ] && [ -d "$mnt/UTM.app" ] || die "El paquete del motor no es válido."
  ditto "$mnt/UTM.app" "$UTM" || die "No pude colocar el motor."
  xattr -dr com.apple.quarantine "$UTM" 2>/dev/null || true
  hdiutil detach "$mnt" -quiet 2>/dev/null || true
  rm -f "$dmg"
  codesign --verify --deep --strict "$UTM" >/dev/null 2>&1 || warn "La firma del motor no valida; sigo."
  ok "Motor listo"
}

fetch_manifest() {
  mkdir -p "$WORK/parts"
  curl -fsSL -o "$WORK/parts.txt" "$BASE/parts.txt" || die "No encuentro el release v$VERSION."
  TOTAL_PARTS=$(grep -c '^part ' "$WORK/parts.txt" || true)
  TOTAL=$((TOTAL_PARTS + 6))
  ok "$TOTAL_PARTS trozos"
}

download_with_hash() { # url, destino, sha256
  local url=$1 out=$2 sha=$3
  if [ -f "$out" ] && [ "$(shasum -a 256 "$out" | awk '{print $1}')" = "$sha" ]; then
    ok "ya descargado: $(basename "$out")"; return 0
  fi
  if [ "$GUI" = 1 ]; then
    curl -fsSL --retry 3 -C - -o "$out" "$url" || die "Fallo al descargar $(basename "$out")"
  else
    curl -fL --retry 3 -C - --progress-bar -o "$out" "$url" || die "Fallo al descargar $(basename "$out")"
  fi
  [ "$(shasum -a 256 "$out" | awk '{print $1}')" = "$sha" ] || { rm -f "$out"; die "Hash incorrecto: $(basename "$out")"; }
}

fetch_zstd() {
  local sha; sha=$(awk '$1=="zstd"{print $3}' "$WORK/parts.txt")
  [ -n "$sha" ] || die "El manifiesto no trae el descompresor."
  download_with_hash "$BASE/zstd" "$WORK/zstd" "$sha"
  chmod +x "$WORK/zstd"
}

fetch_image() {
  local total sha name psha
  total=$(awk '$1=="total"{print $3}' "$WORK/parts.txt")
  sha=$(awk '$1=="total"{print $2}' "$WORK/parts.txt")
  step "Descargando K3n0sOS"
  while read -r tag name psha rest; do
    [ "$tag" = part ] || continue
    step "Descargando $name"
    download_with_hash "$BASE/$name" "$WORK/parts/$name" "$psha"
  done < "$WORK/parts.txt"

  [ -f "$WORK/image.img" ] && return 0
  step "Uniendo y descomprimiendo"
  rm -f "$WORK/image.img.zst"
  cat "$WORK"/parts/* > "$WORK/image.img.zst"
  [ "$(shasum -a 256 "$WORK/image.img.zst" | awk '{print $1}')" = "$sha" ] || die "La imagen no coincide con el hash."
  "$WORK/zstd" -d -q -f -o "$WORK/image.img" "$WORK/image.img.zst" || die "No pude descomprimir la imagen."
  rm -f "$WORK/image.img.zst"
  ok "Imagen lista ($(du -h "$WORK/image.img" | cut -f1))"
}

write_config() { # ruta, uuid, uuid disco, mac
  cat > "$1/config.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Backend</key><string>QEMU</string>
	<key>ConfigurationVersion</key><integer>4</integer>
	<key>Display</key>
	<array><dict>
		<key>DownscalingFilter</key><string>Linear</string>
		<key>DynamicResolution</key><true/>
		<key>Hardware</key><string>virtio-ramfb-gl</string>
		<key>NativeResolution</key><false/>
		<key>UpscalingFilter</key><string>Linear</string>
	</dict></array>
	<key>Drive</key>
	<array><dict>
		<key>Identifier</key><string>$3</string>
		<key>ImageName</key><string>$3.img</string>
		<key>ImageType</key><string>Disk</string>
		<key>Interface</key><string>VirtIO</string>
		<key>InterfaceVersion</key><integer>1</integer>
		<key>ReadOnly</key><false/>
	</dict></array>
	<key>Information</key>
	<dict>
		<key>Icon</key><string>arch-linux</string>
		<key>IconCustom</key><false/>
		<key>Name</key><string>$VM_NAME</string>
		<key>UUID</key><string>$2</string>
	</dict>
	<key>Input</key>
	<dict>
		<key>MaximumUsbShare</key><integer>6</integer>
		<key>UsbBusSupport</key><string>3.0</string>
		<key>UsbSharing</key><true/>
	</dict>
	<key>Network</key>
	<array><dict>
		<key>Hardware</key><string>virtio-net-pci</string>
		<key>IsolateFromHost</key><false/>
		<key>MacAddress</key><string>$4</string>
		<key>Mode</key><string>Shared</string>
		<key>PortForward</key><array/>
	</dict></array>
	<key>QEMU</key>
	<dict>
		<key>AdditionalArguments</key><array/>
		<key>BalloonDevice</key><false/>
		<key>DebugLog</key><false/>
		<key>Hypervisor</key><true/>
		<key>InterruptRemapping</key><true/>
		<key>MemoryLock</key><true/>
		<key>PS2Controller</key><false/>
		<key>RNGDevice</key><true/>
		<key>RTCLocalTime</key><false/>
		<key>TPMDevice</key><false/>
		<key>TSO</key><false/>
		<key>UEFIBoot</key><true/>
	</dict>
	<key>Serial</key>
	<array/>
	<key>Sharing</key>
	<dict>
		<key>ClipboardSharing</key><true/>
		<key>DirectoryShareMode</key><string>WebDAV</string>
		<key>DirectoryShareReadOnly</key><false/>
	</dict>
	<key>Sound</key>
	<array><dict><key>Hardware</key><string>intel-hda</string></dict></array>
	<key>System</key>
	<dict>
		<key>Architecture</key><string>aarch64</string>
		<key>CPU</key><string>default</string>
		<key>CPUCount</key><integer>4</integer>
		<key>CPUFlagsAdd</key><array/>
		<key>CPUFlagsRemove</key><array/>
		<key>ForceMulticore</key><false/>
		<key>JITCacheSize</key><integer>0</integer>
		<key>MemorySize</key><integer>8192</integer>
		<key>Target</key><string>virt</string>
	</dict>
</dict>
</plist>
PLIST
}

registered_vm() { # uuid de la VM si ya está en la biblioteca de UTM
  [ -x "$UTMCTL" ] || return 1
  "$UTMCTL" list 2>/dev/null | awk -v n="$VM_NAME" '$0 ~ n"$" {print $1}' | tail -1
}

create_vm() {
  local id
  id=$(registered_vm || true)
  if [ -n "$id" ]; then
    ok "La máquina ya estaba registrada"
    printf '%s' "$id" > "$WORK/vm-uuid"
    return 0
  fi
  [ -f "$WORK/image.img" ] || die "Falta la imagen del sistema."

  step "Creando la máquina virtual"
  local uuid disk mac
  uuid=$(uuidgen); disk=$(uuidgen)
  mac=$(printf '52:54:00:%02X:%02X:%02X' $((RANDOM % 256)) $((RANDOM % 256)) $((RANDOM % 256)))
  rm -rf "$STAGE/$VM_NAME.utm"
  mkdir -p "$STAGE/$VM_NAME.utm/Data"
  mv "$WORK/image.img" "$STAGE/$VM_NAME.utm/Data/$disk.img"
  write_config "$STAGE/$VM_NAME.utm" "$uuid" "$disk" "$mac"
  plutil -lint "$STAGE/$VM_NAME.utm/config.plist" >/dev/null || die "Configuración de máquina inválida."
  printf '%s' "$uuid" > "$WORK/vm-uuid"

  step "Registrando la máquina"
  open -a "$UTM" 2>/dev/null || true
  local out
  out=$(osascript -e "tell application id \"com.utmapp.UTM\" to import new virtual machine from POSIX file \"$STAGE/$VM_NAME.utm\"" 2>&1) \
    || die "No pude registrar la máquina: $out"
  rm -rf "$STAGE"
  id=$(printf '%s' "$out" | awk '{print $NF}')
  [ -n "$id" ] || id=$(registered_vm || true)
  [ -n "$id" ] || die "UTM no devolvió la máquina."
  printf '%s' "$id" > "$WORK/vm-uuid"
  ok "Máquina registrada"
}

start_vm() {
  local id; id=$(cat "$WORK/vm-uuid")
  step "Arrancando K3n0sOS"
  open -a "$UTM" 2>/dev/null || true
  for i in 1 2 3 4 5 6; do
    "$UTMCTL" start "$id" >/dev/null 2>&1 && { ok "En marcha"; return 0; }
    sleep 2
  done
  warn "No pude arrancarla automáticamente. Pulsa Play en la ventana de la máquina."
}

banner
preflight
ensure_runtime
fetch_manifest
fetch_zstd
fetch_image
create_vm
start_vm

printf '\n%sListo.%s La primera vez te pedirá usuario, contraseña y el nombre de tu agente.\n' "$B" "$N"
if [ "$GUI" != 1 ]; then
  printf '%sDespués entra directo a Hyprland.%s\n\n' "$D" "$N"
fi
