#!/usr/bin/env bash
# Aprovisionamiento de K3n0sOS. Se ejecuta DENTRO del sistema destino
# (arch-chroot durante la instalación, o directo con `k3n0s setup`).
set -Eeuo pipefail

KIT=""; USER_=""; HOST_="k3n0s"; TZ_="Europe/Madrid"; KEYMAP_="es"
COMPONENTS=""; EXISTING=0; ROOT_UUID_ARG=""
SELF_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=lib/ui.sh
source "$SELF_DIR/ui.sh"

while [ $# -gt 0 ]; do
  case $1 in
    --kit) KIT=$2; shift 2 ;;
    --user) USER_=$2; shift 2 ;;
    --host) HOST_=$2; shift 2 ;;
    --tz) TZ_=$2; shift 2 ;;
    --keymap) KEYMAP_=$2; shift 2 ;;
    --components) COMPONENTS=$2; shift 2 ;;
    --root-uuid) ROOT_UUID_ARG=$2; shift 2 ;;
    --existing) EXISTING=1; shift ;;
    *) shift ;;
  esac
done

[ -n "$KIT" ] || ui_die "Falta --kit"
[ -d "$KIT" ] || ui_die "Kit inexistente: $KIT"
[ -n "$USER_" ] || ui_die "Falta --user"
: "${K3N_PASSWORD:=}"

# Sin --components: aplicar todo lo que traiga el kit
if [ -z "$COMPONENTS" ]; then
  for f in "$KIT"/packages-*.txt; do
    [ -f "$f" ] || continue
    n=$(basename "$f" .txt)
    COMPONENTS+=" ${n#packages-}"
  done
  COMPONENTS=${COMPONENTS# }
fi

PKG_DIR=/etc/pacman.d
TMP_SUDO=/etc/sudoers.d/99-k3n0s-tmp
log=/var/log/k3n0s-provision.log

cleanup() { rm -f "$TMP_SUDO"; }
trap cleanup EXIT

has_component() { case " $COMPONENTS " in *" $1 "*) return 0 ;; esac; return 1; }

step() { printf '\n%s== %s%s\n' "$MA" "$*" "$R"; }

pkg_file() { printf '%s/packages-%s.txt' "$KIT" "$1"; }
pkg_list() { [ -f "$(pkg_file "$1")" ] && grep -vE '^\s*(#|$)' "$(pkg_file "$1")" || true; }

install_pkgs() { # instala ignorando paquetes que ya no existen en los repos
  local name=$1; shift
  [ $# -gt 0 ] || return 0
  local ok=() p
  for p in "$@"; do
    pacman -Si "$p" >/dev/null 2>&1 && ok+=("$p")
  done
  if [ "${#ok[@]}" -gt 0 ]; then
    step "Instalando $name (${#ok[@]} paquetes)"
    pacman -S --needed --noconfirm --disable-download-timeout "${ok[@]}" 2>&1 | tee -a "$log" | tail -3 || ui_warn "Alguno falló en $name; sigue el log."
  fi
}

aur_install() { # compila paquetes AUR como el usuario final
  command -v makepkg >/dev/null 2>&1 || { ui_info "Sin makepkg: no hay paquetes AUR que instalar."; return 0; }
  local p
  for p in "$@"; do
    step "AUR: $p"
    runuser -u "$USER_" -- bash -lc "
      set -e
      d=\$(mktemp -d)
      git clone --depth 1 https://aur.archlinux.org/$p.git \"\$d/$p\"
      cd \"\$d/$p\"
      makepkg -si --noconfirm --needed
      rm -rf \"\$d\"
    " 2>&1 | tee -a "$log" | tail -3 || ui_warn "AUR $p falló; continúo."
  done
}

#################################################################### base
step "Sistema base"
hwclock --systohc 2>/dev/null || true
pacman-key --init >/dev/null 2>&1 || true
pacman-key --populate archlinuxarm archlinux >/dev/null 2>&1 || pacman-key --populate >/dev/null 2>&1 || true

if [ "$EXISTING" = 0 ]; then
  echo "$HOST_" > /etc/hostname
  cat > /etc/hosts <<EOF
127.0.0.1 localhost
::1 localhost
127.0.1.1 $HOST_
EOF
  ln -sf "/usr/share/zoneinfo/$TZ_" /etc/localtime

  sed -i "s/^#\?en_US.UTF-8/en_US.UTF-8/" /etc/locale.gen
  sed -i "s/^#\?es_ES.UTF-8/es_ES.UTF-8/" /etc/locale.gen
  locale-gen >/dev/null
  echo "LANG=en_US.UTF-8" > /etc/locale.conf
  echo "KEYMAP=$KEYMAP_" > /etc/vconsole.conf
else
  ui_info "Modo sistema existente: no toco hostname, locale ni zona horaria."
fi

#################################################################### usuario
if ! id "$USER_" >/dev/null 2>&1; then
  step "Creando usuario $USER_"
  useradd -m -G wheel,video,audio,input,render "$USER_"
fi
if [ -n "$K3N_PASSWORD" ]; then
  printf '%s:%s\n' "$USER_" "$K3N_PASSWORD" | chpasswd
  printf 'root:%s\n' "$K3N_PASSWORD" | chpasswd
fi
mkdir -p /etc/sudoers.d
echo "%wheel ALL=(ALL:ALL) ALL" > /etc/sudoers.d/10-wheel
chmod 440 /etc/sudoers.d/10-wheel
echo "$USER_ ALL=(ALL) NOPASSWD: ALL" > "$TMP_SUDO"
chmod 440 "$TMP_SUDO"

#################################################################### paquetes
if has_component core; then install_pkgs core $(pkg_list core); fi
if has_component dev; then install_pkgs dev $(pkg_list dev); fi
if has_component audio; then install_pkgs audio $(pkg_list audio); fi
if has_component terminal; then
  install_pkgs terminal $(pkg_list terminal)
  step "Ghostty"
  if command -v ghostty >/dev/null 2>&1; then
    ui_ok "ya instalado"
  elif [ -f "$KIT/ghostty/ghostty" ]; then
    install -Dm755 "$KIT/ghostty/ghostty" /usr/local/bin/ghostty
    ui_ok "binario aarch64 en /usr/local/bin/ghostty"
  elif pacman -Si ghostty >/dev/null 2>&1; then
    pacman -S --needed --noconfirm ghostty 2>&1 | tail -2
  else
    ui_warn "Sin Ghostty: el kit no trae binario y ALARM no lo empaqueta."
  fi
fi
if has_component desktop; then install_pkgs desktop $(pkg_list desktop); fi
# El shell del usuario se fija despues de instalar zsh: useradd no lo exige.
[ -x /bin/zsh ] && chsh -s /bin/zsh "$USER_" 2>/dev/null || true

#################################################################### seguridad
if has_component security; then
  step "Repositorio BlackArch (aarch64)"
  if ! grep -q '^\[blackarch\]' /etc/pacman.conf; then
    BASE="https://blackarch.org/blackarch/blackarch/os/aarch64"
    KR=$(curl -fsSL "$BASE/" | grep -o 'blackarch-keyring-[^"<]*\.pkg\.tar\.zst' | sort -V | tail -1)
    if [ -n "$KR" ]; then
      curl -fsSL -o "/tmp/$KR" "$BASE/$KR" && pacman -U --noconfirm "/tmp/$KR" 2>&1 | tail -2
      cat >> /etc/pacman.conf <<EOF

[blackarch]
SigLevel = Optional TrustAll
Server = https://blackarch.org/blackarch/\$repo/os/\$arch
EOF
    else
      ui_warn "No pude localizar blackarch-keyring; salto BlackArch."
    fi
  fi
  pacman -Sy --noconfirm >/dev/null 2>&1 || true
  # Las herramientas de BlackArch estaban en core/security pero no existían en
  # ALARM cuando se instaló core; con el repo ya disponible, se reintentan.
  install_pkgs blackarch $(pkg_list core) $(pkg_list security)
fi

#################################################################### bootloader
if [ "$EXISTING" = 0 ]; then
  step "Instalando systemd-boot"
  if [ -d /sys/firmware/efi ]; then
    bootctl --esp-path=/boot install >/dev/null 2>&1 || true
  else
    # En chroot no hay efivars: instalar solo los ficheros del cargador
    bootctl --esp-path=/boot --no-variables install >/dev/null 2>&1 || true
    mkdir -p /boot/EFI/BOOT
    [ -f /boot/EFI/systemd/systemd-bootaa64.efi ] && \
      cp -f /boot/EFI/systemd/systemd-bootaa64.efi /boot/EFI/BOOT/BOOTAA64.EFI
  fi
  ROOT_UUID="${ROOT_UUID_ARG:-$(findmnt -no UUID /)}"
  KERNEL="Image"
  [ -f /boot/Image ] || KERNEL="Image.gz"
  [ -f "/boot/$KERNEL" ] || ui_warn "No hay kernel en /boot; revisa linux-aarch64."
  mkdir -p /boot/loader/entries
  cat > /boot/loader/loader.conf <<EOF
default k3n0s.conf
timeout 3
editor no
EOF
  cat > /boot/loader/entries/k3n0s.conf <<EOF
title   K3n0sOS
linux   /$KERNEL
initrd  /initramfs-linux.img
options root=UUID=$ROOT_UUID rw quiet splash loglevel=3
EOF
fi
mkinitcpio -P >/dev/null 2>&1 || true

#################################################################### servicios
step "Servicios"
systemctl enable NetworkManager >/dev/null 2>&1 || true
systemctl enable systemd-timesyncd >/dev/null 2>&1 || true
systemctl enable bluetooth >/dev/null 2>&1 || true
# Sin display manager a propósito: .zprofile arranca Hyprland en tty1
if [ -f "$KIT/services.txt" ]; then
  while IFS= read -r s; do
    [ -n "$s" ] || continue
    [[ "$s" =~ ^# ]] && continue
    systemctl enable "$s" >/dev/null 2>&1 || ui_warn "No pude habilitar $s"
  done < "$KIT/services.txt"
fi

#################################################################### dotfiles
HOME_DIR="/home/$USER_"
if [ -f "$KIT/dotfiles.tar.zst" ]; then
  step "Aplicando dotfiles"
  if ! command -v zstd >/dev/null 2>&1; then
    pacman -S --needed --noconfirm zstd >/dev/null 2>&1 || ui_warn "Sin zstd no puedo abrir los dotfiles"
  fi
  # Como root: el kit suele estar en 700 de otro uid y el usuario no lo lee.
  tar --zstd -xf "$KIT/dotfiles.tar.zst" -C "$HOME_DIR" || ui_warn "No pude extraer los dotfiles"
  # Las configs vienen con el home del origen: reescribir al usuario destino
  if [ "$USER_" != "k3n0s" ]; then
    while IFS= read -r f; do
      sed -i "s#/home/k3n0s#/home/$USER_#g" "$f"
    done < <(grep -rIl '/home/k3n0s' "$HOME_DIR" 2>/dev/null || true)
  fi
  chown -R "$USER_:$USER_" "$HOME_DIR"

  # .zshrc carga oh-my-zsh y powerlevel10k: si faltan, el prompt sale roto
  if grep -q 'oh-my-zsh' "$HOME_DIR/.zshrc" 2>/dev/null; then
    step "Prompt de zsh"
    [ -d "$HOME_DIR/.oh-my-zsh" ] || runuser -u "$USER_" -- \
      git clone --depth 1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME_DIR/.oh-my-zsh" >/dev/null 2>&1 || ui_warn "oh-my-zsh no se pudo clonar"
    [ -d "$HOME_DIR/.powerlevel10k" ] || runuser -u "$USER_" -- \
      git clone --depth 1 https://github.com/romkatv/powerlevel10k.git "$HOME_DIR/.powerlevel10k" >/dev/null 2>&1 || ui_warn "powerlevel10k no se pudo clonar"
  fi
fi

#################################################################### wallpaper
if [ -d "$KIT/wallpaper" ]; then
  WNAME=$(sed -n 's/^WALLPAPER_NAME=//p' "$KIT/wallpaper/info.txt" 2>/dev/null | head -1)
  [ -n "$WNAME" ] || WNAME=$(basename "$(ls "$KIT/wallpaper"/default.* 2>/dev/null | head -1)")
  WHOME=$(sed -n 's/^WALLPAPER_HOME=//p' "$KIT/wallpaper/info.txt" 2>/dev/null | head -1)
  WP="$KIT/wallpaper/$WNAME"
  if [ -f "$WP" ]; then
    step "Fondo de pantalla"
    mkdir -p /usr/share/backgrounds/k3n0s
    cp -f "$WP" "/usr/share/backgrounds/k3n0s/$WNAME"
    if [ -n "$WHOME" ]; then
      mkdir -p "$HOME_DIR/$(dirname "$WHOME")"
      cp -f "$WP" "$HOME_DIR/$WHOME"
    fi
    chown -R "$USER_:$USER_" "$HOME_DIR" 2>/dev/null || true
    ui_ok "/usr/share/backgrounds/k3n0s/$WNAME"
  fi
fi

#################################################################### navegador
if has_component browser; then
  step "Zen Browser (aarch64)"
  if command -v zen-browser >/dev/null 2>&1 || [ -x /opt/zen/zen ]; then
    ui_ok "ya instalado"
  else
    URL=$(curl -fsSL https://api.github.com/repos/zen-browser/desktop/releases/latest \
      | grep -o 'https://[^"]*zen\.linux-aarch64\.tar\.xz' | head -1 || true)
    if [ -n "$URL" ]; then
      mkdir -p /opt/zen
      curl -fsSL "$URL" -o /tmp/zen.tar.xz && tar -xJf /tmp/zen.tar.xz -C /opt/zen --strip-components=1 \
        && ln -sf /opt/zen/zen /usr/bin/zen-browser && ln -sf /opt/zen/zen /usr/bin/zen \
        && rm -f /tmp/zen.tar.xz
      cat > /usr/share/applications/zen-browser.desktop <<EOF
[Desktop Entry]
Name=Zen Browser
Exec=/usr/bin/zen-browser %U
Icon=zen-browser
Type=Application
Categories=Network;WebBrowser;
EOF
      ui_ok "Zen instalado en /opt/zen"
    else
      ui_warn "No encontré build aarch64 de Zen."
    fi
  fi
fi

#################################################################### extras AUR
if [ -f "$KIT/aur.txt" ]; then
  AURS=$(grep -vE '^\s*(#|$)' "$KIT/aur.txt" || true)
  [ -n "$AURS" ] && aur_install $AURS
fi

rm -f "$TMP_SUDO"
step "Listo"
ui_ok "Sistema aprovisionado. Registro: $log"
