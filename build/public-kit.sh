#!/usr/bin/env bash
# Genera el kit PÚBLICO para la imagen oficial: mismo escritorio, sin datos
# personales (memoria del agente, herramientas internas, aliases privados).
#
#   build/public-kit.sh data/k3n0s-export-clean.tar.zst dist/kit-public
set -Eeuo pipefail

EXPORT=${1:?uso: build/public-kit.sh <export.tar.zst> <destino-kit>}
OUT=${2:?uso: build/public-kit.sh <export.tar.zst> <destino-kit>}
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

[ -f "$EXPORT" ] || { echo "No existe: $EXPORT" >&2; exit 1; }

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

echo "== Extrayendo export"
tar --zstd -xf "$EXPORT" -C "$TMP"
SRC="$TMP/k3n0s-export"
mkdir -p "$TMP/dots"
tar --zstd -xf "$SRC/dotfiles.tar.zst" -C "$TMP/dots"

echo "== Quitando piezas privadas"
D="$TMP/dots"
rm -rf "$D/.config/herdr" \
       "$D/.config/opencode/herdr-opencode" \
       "$D/.config/opencode/herdr-tui-session.js" \
       "$D/.config/opencode/plugins/herdr-agent-state.js" \
       "$D/.local/share/applications/herdr-app.desktop" \
       "$D/.local/share/icons/hicolor/scalable/apps/herdr-app.svg" \
       "$D/.local/bin/remotelab" \
       "$D/.local/bin/opencode"*.bak \
       "$D/.config/nvim/lua/plugins/tidal-mcp-session.log"
rm -f "$D/.local/bin/herdr" "$D/.local/bin/herdr-core" "$D/.local/bin/herdr-app" "$D/.local/bin/hc"

cat > "$D/.config/opencode/AGENTS.md" <<'EOF'
# Reglas de trabajo

- Inspecciona el código y el contexto antes de cambiar nada.
- Haz el cambio más pequeño que resuelve el problema, con verificación real.
- No afirmes que algo funciona si no lo has comprobado.
- Pregunta cuando falte intención de producto o haya que elegir entre opciones.
- Prioriza seguridad, corrección, UX y mantenibilidad, en ese orden.
EOF

cat > "$D/.config/opencode/instructions/MEMORIA.md" <<'EOF'
# Memoria del agente

Notas persistentes entre sesiones. Vacía por defecto.

## Preferencias

## Léxico

## Proyectos
EOF

cat > "$D/.config/opencode/opencode.jsonc" <<'EOF'
{
  "$schema": "https://opencode.ai/config.json",
  "model": "opencode/deepseek-v4.1-flash-free",
  "instructions": [
    "~/.config/opencode/instructions/K3N0S.md",
    "~/.config/opencode/instructions/K3N0S-AGENTS.md",
    "~/.config/opencode/instructions/MEMORIA.md"
  ],
  "default_agent": "K3N0S",
  "agents": {
    "K3N0S": {
      "description": "Asistente técnico y creativo de K3n0sOS",
      "mode": "primary"
    }
  }
}
EOF

# Aliases de herramientas que no viajan en la imagen pública
grep -vE 'gokenosys|alias (h|hls|hs|hstop|h-)=|artex' "$D/.zshrc" > "$TMP/zshrc" || true
cat "$TMP/zshrc" > "$D/.zshrc"

echo "== Depurando la lista de paquetes"
# El export trae el set completo del equipo de origen: seguridad, bases de datos,
# herramientas de red. La imagen pública lleva el escritorio; el resto se instala
# desde el asistente de primer arranque. make-kit.sh reparte esta lista por
# componentes segun el nombre del paquete.
cat > "$SRC/pkg-explicit.txt" <<'EOF'
base base-devel archlinuxarm-keyring linux-aarch64 linux-firmware sudo git openssh
networkmanager network-manager-applet dhcpcd wget curl unzip which man-db man-pages
nano less jq dosfstools efibootmgr zstd
noto-fonts noto-fonts-emoji ttf-jetbrains-mono-nerd ttf-nerd-fonts-symbols
papirus-icon-theme breeze-icons libadwaita libnotify
playerctl brightnessctl wl-clipboard cliphist grim slurp imv mpv matugen rofi nwg-look
opencode
hyprland waybar mako swaybg hypridle hyprlock hyprpaper hyprpolkitagent
nwg-dock-hyprland polkit-gnome gtk4-layer-shell wlogout
xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
qt5-wayland qt6-wayland qt5ct qt6ct xorg-xrdb xorg-xwayland
kitty zsh zsh-autosuggestions zsh-syntax-highlighting
neovim bat btop fastfetch fd fzf ripgrep starship lsd lazygit yazi
python python-pip npm
aircrack-ng burpsuite hashcat masscan nmap sqlmap wireshark-cli
pipewire pipewire-alsa pipewire-pulse wireplumber pavucontrol
EOF
: > "$SRC/pkg-aur.txt"
printf 'NetworkManager.service\n' > "$SRC/units-system.txt"

echo "== Reempaquetando dotfiles"
tar --zstd -cf "$SRC/dotfiles.tar.zst" -C "$D" .

echo "== Construyendo kit"
mkdir -p "$TMP/exp"
tar --zstd -cf "$TMP/exp/k3n0s-export.tar.zst" -C "$TMP" k3n0s-export
rm -rf "$OUT"
bash "$ROOT/build/make-kit.sh" --export "$TMP/exp/k3n0s-export.tar.zst" --out "$OUT"

echo "== Kit público en $OUT"
