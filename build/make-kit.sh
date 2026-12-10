#!/usr/bin/env bash
# Construye el kit de instalación a partir del export de collect.sh
# o, si no hay export, de los perfiles por defecto.
#
#   build/make-kit.sh --default                 kit desde profiles/
#   build/make-kit.sh --export export.tar.zst    kit con tu setup real
#   build/make-kit.sh --export ... --run         además, un .run de un solo fichero
set -Eeuo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
EXPORT=""; OUT="$ROOT/kit"; MAKE_RUN=0

while [ $# -gt 0 ]; do
  case $1 in
    --export) EXPORT=$2; shift 2 ;;
    --default) EXPORT=""; shift ;;
    --out) OUT=$2; shift 2 ;;
    --run) MAKE_RUN=1; shift ;;
    *) echo "Opción desconocida: $1" >&2; exit 2 ;;
  esac
done

say() { printf '\033[1;36m== %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m!  %s\033[0m\n' "$*"; }

rm -rf "$OUT" "$OUT.tmp"
mkdir -p "$OUT"

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

#################################################################### origen
if [ -n "$EXPORT" ]; then
  [ -f "$EXPORT" ] || { echo "No existe: $EXPORT" >&2; exit 1; }
  say "Extrayendo $EXPORT"
  tar --zstd -xf "$EXPORT" -C "$TMP"
  SRC="$TMP/k3n0s-export"
  [ -d "$SRC" ] || { echo "El export no contiene k3n0s-export/" >&2; exit 1; }

  # Dotfiles y configs del sistema
  if [ -f "$SRC/dotfiles.tar.zst" ]; then cp "$SRC/dotfiles.tar.zst" "$OUT/"; say "dotfiles incluidos"; fi
  # Ghostty no está en ALARM: el binario aarch64 ya compilado viaja en el kit
  if [ -f "$ROOT/assets/ghostty/ghostty" ]; then
    mkdir -p "$OUT/ghostty"
    cp "$ROOT/assets/ghostty/ghostty" "$OUT/ghostty/ghostty"
    say "Ghostty incluido"
  fi
  if [ -f "$SRC/etc-limited.tar.gz" ]; then cp "$SRC/etc-limited.tar.gz" "$OUT/"; fi
  if [ -d "$SRC/wallpaper" ]; then
    cp -R "$SRC/wallpaper" "$OUT/"
    WFILE=$(ls "$OUT/wallpaper"/default.* "$OUT/wallpaper"/hllw.* 2>/dev/null | head -1 || true)
    if [ -n "$WFILE" ] && ! grep -q '^WALLPAPER_HOME=' "$OUT/wallpaper/info.txt" 2>/dev/null; then
      SRCW=$(sed -n 's/^WALLPAPER_SOURCE=//p' "$OUT/wallpaper/info.txt" 2>/dev/null || true)
      WHOME=""
      case $SRCW in /home/*/*) WHOME=${SRCW#/home/*/} ;; esac
      printf 'WALLPAPER_NAME=%s\nWALLPAPER_HOME=%s\n' "$(basename "$WFILE")" "$WHOME" > "$OUT/wallpaper/info.txt"
    fi
  fi
  if [ -f "$SRC/units-system.txt" ]; then
    grep -oE '^[a-zA-Z0-9@._-]+\.service' "$SRC/units-system.txt" \
      | grep -vE '^(systemd-|dbus|getty|remote-fs|NetworkManager-wait|user@)' | sort -u > "$OUT/services.txt" || true
  fi

  # Reparto de paquetes por componente
  say "Categorizando paquetes"
  : > "$TMP/rest.txt"
  cp "$SRC/pkg-explicit.txt" "$TMP/rest.txt"
  split_pkgs() { # $1 componente, $2 regex
    local f="$OUT/packages-$1.txt" re=$2
    grep -E "$re" "$TMP/rest.txt" >> "$f" 2>/dev/null || true
    grep -vE "$re" "$TMP/rest.txt" > "$TMP/rest2.txt" 2>/dev/null || : > "$TMP/rest2.txt"
    mv "$TMP/rest2.txt" "$TMP/rest.txt"
    [ -s "$f" ] || rm -f "$f"
  }
  split_pkgs desktop   'hypr|sway|waybar|wlr|xdg-desktop-portal|polkit|greetd|sddm|gnome|kde|plasma|qt5|qt6|xorg|mesa|wayland|gtk|labwc|river|niri'
  split_pkgs audio     'pipewire|pulse|wireplumber|bluez|alsa|pavucontrol'
  split_pkgs browser   'firefox|chromium|zen-|brave|tor-browser'
  split_pkgs security  'nmap|masscan|hydra|hashcat|wireshark|sqlmap|aircrack|bettercap|ffuf|nuclei|subfinder|amass|responder|chisel|feroxbuster|burp|metasploit|radare|ghidra'
  split_pkgs dev       'python|node|npm|rust|go$|docker|podman|gcc|clang|cmake|maven|gradle|jdk|openjdk'
  split_pkgs terminal  'kitty|alacritty|foot|ghostty|tmux|starship|fastfetch|btop|htop|neovim|vim|bat|eza|fd$|fzf|ripgrep|zoxide|zsh'
  # El resto es la base
  if [ -s "$TMP/rest.txt" ]; then cat "$TMP/rest.txt" >> "$OUT/packages-core.txt"; fi
  if [ -f "$SRC/pkg-aur.txt" ]; then cp "$SRC/pkg-aur.txt" "$OUT/aur.txt"; fi
else
  say "Kit por defecto desde profiles/"
  for f in "$ROOT"/profiles/*.txt; do
    b=$(basename "$f" .txt)
    if [ "$b" = aur ]; then cp "$f" "$OUT/aur.txt"; else cp "$f" "$OUT/packages-$b.txt"; fi
  done
  if [ -f "$ROOT/assets/wallpaper/hllw.jpg" ]; then
    mkdir -p "$OUT/wallpaper"
    cp "$ROOT/assets/wallpaper/hllw.jpg" "$OUT/wallpaper/default.jpg"
    printf 'WALLPAPER_NAME=default.jpg\nWALLPAPER_HOME=Pictures/Wallpapers/hllw.jpg\n' > "$OUT/wallpaper/info.txt"
  fi
  warn "Sin dotfiles: este kit trae el perfil genérico y el wallpaper."
fi

# Limpieza de listas: comentarios fuera, duplicados fuera
for f in "$OUT"/packages-*.txt; do
  [ -f "$f" ] || continue
  grep -vE '^\s*(#|$)' "$f" | sort -u > "$f.clean" || true
  mv "$f.clean" "$f"
done
if [ -f "$OUT/aur.txt" ]; then
  grep -vE '^\s*(#|$)' "$OUT/aur.txt" | sort -u > "$OUT/aur.txt.clean" || true
  mv "$OUT/aur.txt.clean" "$OUT/aur.txt"
fi

#################################################################### meta
say "Escribiendo metadatos"
{
  printf '{\n'
  printf '  "name": "K3n0sOS",\n'
  printf '  "version": "0.1.0",\n'
  printf '  "created": "%s",\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  printf '  "arch": "aarch64",\n'
  printf '  "source": "%s",\n' "${EXPORT:-default-profiles}"
  printf '  "packages": {'
  first=1
  for f in "$OUT"/packages-*.txt; do
    [ -f "$f" ] || continue
    n=$(basename "$f" .txt); n=${n#packages-}
    c=$(wc -l < "$f" | tr -d ' ')
    [ $first = 1 ] || printf ', '; first=0
    printf '"%s": %s' "$n" "$c"
  done
  printf '},\n'
  printf '  "aur": %s,\n' "$([ -f "$OUT/aur.txt" ] && wc -l < "$OUT/aur.txt" | tr -d ' ' || echo 0)"
  printf '  "has_dotfiles": %s,\n' "$([ -f "$OUT/dotfiles.tar.zst" ] && echo true || echo false)"
  printf '  "has_wallpaper": %s\n' "$([ -d "$OUT/wallpaper" ] && echo true || echo false)"
  printf '}\n'
} > "$OUT/meta.json"

#################################################################### seguridad
say "Escaneando secretos"
bash "$ROOT/build/secret-scan.sh" "$OUT" || { echo "Kit bloqueado por el escáner." >&2; exit 1; }

#################################################################### .run
if [ "$MAKE_RUN" = 1 ]; then
  say "Empaquetando ejecutable único"
  STAGE="$TMP/stage"
  mkdir -p "$STAGE"
  cp -R "$ROOT/k3n0s" "$ROOT/lib" "$STAGE/"
  cp -R "$OUT" "$STAGE/kit"
  tar --zstd -cf "$TMP/payload.tar.zst" -C "$STAGE" k3n0s lib kit

  RUNFILE="$ROOT/dist/K3n0sOS-kit-default.run"
  [ -n "$EXPORT" ] && RUNFILE="$ROOT/dist/K3n0sOS-kit-personal.run"
  mkdir -p "$ROOT/dist"
  HEADER=$(cat <<'EOS'
#!/usr/bin/env bash
# K3n0sOS — instalador autónomo. Uso: bash K3n0sOS-kit.run install
set -euo pipefail
SELF="$0"
SKIP=__SKIP__
D=$(mktemp -d)
tail -n +"$((SKIP+1))" "$SELF" | tar --zstd -x -C "$D"
cd "$D"
exec bash ./k3n0s "${1:-install}"
EOS
)
  N=$(printf '%s\n' "$HEADER" | wc -l | tr -d ' ')
  printf '%s\n' "${HEADER/__SKIP__/$N}" > "$RUNFILE"
  cat "$TMP/payload.tar.zst" >> "$RUNFILE"
  chmod +x "$RUNFILE"
  say "Generado $RUNFILE ($(du -h "$RUNFILE" | cut -f1))"
fi

say "Kit listo en $OUT"
ls -1 "$OUT"
