#!/usr/bin/env bash
# Recolector de setup Arch -> paquete base para el instalador K3N0S-ArchKit.
# Uso:  bash collect.sh
# Genera: ~/k3n0s-export.tar.zst  (sin datos personales ni secretos)

set -uo pipefail

OUT="$HOME/k3n0s-export"
TARBALL="$HOME/k3n0s-export.tar.zst"
rm -rf "$OUT" "$TARBALL"
mkdir -p "$OUT"

say() { printf '\n\033[1;36m== %s\033[0m\n' "$*"; }

########################################################################
say "1/7 Identidad del sistema"
{
  echo "### date"; date -Is
  echo "### os-release"; cat /etc/os-release
  echo "### uname"; uname -a
  echo "### arch"; uname -m
  echo "### hostname"; hostnamectl 2>/dev/null || hostname
  echo "### kernel"; pacman -Q | grep -E '^(linux|linux-aarch64|linux-lts|linux-zen|linux-firmware|linux-headers)' || true
  echo "### disco"; df -hT / /boot /home 2>/dev/null
  echo "### bootloader"; ls -la /boot 2>/dev/null; bootctl status 2>/dev/null | head -25
  echo "### repos"; grep -vE '^\s*#|^\s*$' /etc/pacman.conf
  echo "### multitask"; grep -vE '^\s*#|^\s*$' /etc/pacman.d/mirrorlist | head -5
  echo "### usuario"; getent passwd "$USER"; id
  echo "### shells"; getent passwd | awk -F: '{print $1": "$7}'
} > "$OUT/system.txt" 2>&1

########################################################################
say "2/7 Paquetes"
pacman -Qqe > "$OUT/pkg-explicit.txt" 2>/dev/null
pacman -Qqm > "$OUT/pkg-aur.txt" 2>/dev/null
pacman -Qqe --foreign > "$OUT/pkg-foreign.txt" 2>/dev/null
pacman -Qq > "$OUT/pkg-all.txt" 2>/dev/null
pacman -Q > "$OUT/pkg-versions.txt" 2>/dev/null
pacman -Qdtq > "$OUT/pkg-orphans.txt" 2>/dev/null || true
for h in paru yay pikaur trizen aurman; do command -v "$h" >/dev/null && echo "$h" >> "$OUT/aur-helper.txt"; done
echo "explicit: $(wc -l < "$OUT/pkg-explicit.txt") / AUR: $(wc -l < "$OUT/pkg-aur.txt") / total: $(wc -l < "$OUT/pkg-all.txt")"

########################################################################
say "3/7 Servicios y user units"
systemctl list-unit-files --state=enabled --no-pager > "$OUT/units-system.txt" 2>&1
systemctl list-units --type=service --state=running --no-pager > "$OUT/units-running.txt" 2>&1
systemctl --user list-unit-files --state=enabled --no-pager > "$OUT/units-user.txt" 2>&1
systemctl --user list-units --type=service --no-pager > "$OUT/units-user-running.txt" 2>&1
systemctl status display-manager --no-pager > "$OUT/display-manager.txt" 2>&1
cat /etc/fstab > "$OUT/fstab.txt" 2>&1
ls -la /etc/systemd/system/*.service /etc/systemd/system/*.target.d 2>/dev/null > "$OUT/system-units-files.txt"
ls -la /etc/systemd/user 2>/dev/null >> "$OUT/system-units-files.txt"

########################################################################
say "4/7 Configs del sistema (/etc, sin secretos) — puede pedir sudo"
NEED_ETC=(
  etc/locale.conf etc/locale.gen etc/vconsole.conf etc/environment
  etc/hostname etc/hosts
  etc/mkinitcpio.conf etc/mkinitcpio.conf.d
  etc/modprobe.d etc/udev/rules.d
  etc/systemd/logind.conf etc/systemd/journald.conf
  etc/systemd/system etc/systemd/user
  etc/sddm.conf etc/sddm.conf.d etc/greetd etc/lightdm
  etc/X11 etc/fonts/conf.d
  etc/pipewire etc/wireplumber etc/pulse
  etc/NetworkManager/conf.d
  etc/security/pam.d
  etc/default etc/skel/.config
  etc/pacman.d/hooks
)
sudo tar -czf "$OUT/etc-limited.tar.gz" -C / "${NEED_ETC[@]}" 2>/dev/null \
  || echo "AVISO: no se pudo leer /etc completo (sin sudo)." >> "$OUT/system.txt"

########################################################################
say "5/7 Fondo de pantalla actual"
mkdir -p "$OUT/wallpaper"
WP=""
add_wp() { [ -n "${1:-}" ] && [ -f "$1" ] && WP="$1"; return 0; }
[ -f "$HOME/.fehbg" ] && add_wp "$(sed -n "s/.*feh --bg-[a-z]* '\(.*\)'/\1/p" "$HOME/.fehbg" | head -1)"
if command -v hyprctl >/dev/null 2>&1; then
  add_wp "$(hyprctl hyprpaper listactive 2>/dev/null | head -1 | awk -F': ' '{print $2}')"
  for p in $(hyprctl hyprpaper listloaded 2>/dev/null); do add_wp "$p"; done
fi
command -v swww >/dev/null 2>&1 && add_wp "$(swww query 2>/dev/null | sed -n 's/.*image: //p' | head -1)"
[ -f "$HOME/.config/sway/config" ] && add_wp "$(sed -n 's/^output .* bg \(.*\) .*/\1/p' "$HOME/.config/sway/config" | head -1)"
if command -v gsettings >/dev/null 2>&1; then
  add_wp "$(gsettings get org.gnome.desktop.background picture-uri 2>/dev/null | tr -d "'" | sed 's|^file://||')"
  add_wp "$(gsettings get org.gnome.desktop.background picture-uri-dark 2>/dev/null | tr -d "'" | sed 's|^file://||')"
fi
if command -v xfconf-query >/dev/null 2>&1; then
  PROPP=$(xfconf-query -c xfce4-desktop -l 2>/dev/null | grep -m1 last-image)
  [ -n "$PROPP" ] && add_wp "$(xfconf-query -c xfce4-desktop -p "$PROPP" 2>/dev/null)"
fi
if [ -n "$WP" ]; then
  cp -- "$WP" "$OUT/wallpaper/default.${WP##*.}" 2>/dev/null \
    && echo "wallpaper: $WP -> default.${WP##*.} ($(du -h "$OUT/wallpaper/default.${WP##*.}" | cut -f1))" \
    && echo "WALLPAPER_SOURCE=$WP" > "$OUT/wallpaper/info.txt"
else
  echo "AVISO: no se detectó fondo de pantalla activo." | tee -a "$OUT/wallpaper/info.txt"
fi

########################################################################
say "6/7 Dotfiles saneados"
EXCLUDES=(
  --exclude='.ssh' --exclude='.gnupg' --exclude='.aws' --exclude='.azure'
  --exclude='.kube' --exclude='.netrc' --exclude='.git-credentials'
  --exclude='.npmrc' --exclude='.pypirc' --exclude='.gem/credentials'
  --exclude='.cargo/credentials' --exclude='.cargo/credentials.toml'
  --exclude='.m2/settings.xml' --exclude='.docker/config.json'
  --exclude='.cache' --exclude='.local/share/Trash'
  --exclude='.local/share/Steam' --exclude='.local/share/containers'
  --exclude='.local/share/docker' --exclude='.local/share/gvfs-metadata'
  --exclude='.local/share/keyrings' --exclude='.local/share/recently-used.xbel'
  --exclude='.local/state' --exclude='.local/share/baloo'
  --exclude='.mozilla' --exclude='.thunderbird' --exclude='.librewolf'
  --exclude='.config/gh' --exclude='.config/glab-cli' --exclude='.config/rclone'
  --exclude='.config/gcloud' --exclude='.config/op' --exclude='.config/sops'
  --exclude='.config/age' --exclude='.config/restic' --exclude='.config/tailscale'
  --exclude='.config/Syncthing' --exclude='.config/docker' --exclude='.config/containers'
  --exclude='.config/chromium' --exclude='.config/BraveSoftware'
  --exclude='.config/google-chrome' --exclude='.config/microsoft-edge'
  --exclude='.config/Code' --exclude='.config/VSCodium' --exclude='.config/Cursor'
  --exclude='.config/*istory*' --exclude='.config/*oken*'
  --exclude='.zsh_history' --exclude='.bash_history' --exclude='.zhistory'
  --exclude='.local/share/zsh/history' --exclude='.python_history'
  --exclude='.node_repl_history' --exclude='.lesshst' --exclude='.viminfo'
  --exclude='.wget-hsts' --exclude='.config/pulse/cookie'
)
DOT_ITEMS=()
for p in .config .local/bin .local/share/applications .local/share/icons \
         .local/share/themes .local/share/fonts .local/share/color-schemes \
         .local/share/wallpapers .local/share/backgrounds .local/share/kxmlgui5 \
         .zshrc .zshenv .zprofile .zlogin .zlogout .p10k.zsh .bashrc .bash_profile \
         .profile .bash_logout .inputrc .Xresources .xprofile .gtkrc-2.0 \
         .gitconfig .tmux.conf .vimrc .nanorc .editorconfig .dir_colors .dircolors; do
  [ -e "$HOME/$p" ] && DOT_ITEMS+=("$p")
done

if ((${#DOT_ITEMS[@]})); then
  tar --zstd -cf "$OUT/dotfiles.tar.zst" -C "$HOME" "${EXCLUDES[@]}" "${DOT_ITEMS[@]}" 2>"$OUT/dotfiles-warnings.txt"
  echo "dotfiles: $(du -h "$OUT/dotfiles.tar.zst" | cut -f1) en ${#DOT_ITEMS[@]} rutas"
fi

# Listado de lo que hay, para revisar antes de enviar
{
  echo "### tamaños dotfiles"
  for p in .config .local/share .local/bin; do [ -e "$HOME/$p" ] && du -sh "$HOME/$p" 2>/dev/null; done
  echo "### apps lanzadas a mano"
  ls -la "$HOME/Desktop" "$HOME/Escritorio" 2>/dev/null | head -40
  echo "### terminal / shell / WM"
  echo "SHELL=$SHELL"; echo "TERM=$TERM"; echo "XDG_CURRENT_DESKTOP=${XDG_CURRENT_DESKTOP:-}"; echo "XDG_SESSION_TYPE=${XDG_SESSION_TYPE:-}"
} > "$OUT/inventory.txt" 2>&1

########################################################################
say "7/7 Empaquetando"
tar --zstd -cf "$TARBALL" -C "$HOME" k3n0s-export
chmod 600 "$TARBALL"

say "LISTO"
echo "Archivo: $TARBALL"
echo "Tamaño:  $(du -h "$TARBALL" | cut -f1)"
echo
echo "Contenido:"
ls -la "$OUT"
echo
echo "Pásalo al Mac con (desde la terminal del Mac, NO dentro de la VM):"
echo "  scp $USER@\$(ipconfig getifaddr bridge101 2>/dev/null || echo IP_DE_LA_VM):$TARBALL ~/K3N0S-ArchKit/collect/"
