#!/usr/bin/env bash
# Construye la imagen de disco de K3n0sOS (aarch64, UEFI) a partir del kit.
# Se ejecuta como root en una máquina Arch aarch64 (la VM de origen).
#
#   guest/image/build-image.sh --kit dist/kit-public --out /var/tmp/k3n0s.img
#
# La imagen sale con el sistema ya instalado y el asistente de primer arranque.
set -Eeuo pipefail

KIT=""; OUT=/var/tmp/k3n0s.img; SIZE=20G
COMPONENTS="core desktop terminal audio dev browser"; USER_=k3n0s; USER_=k3n0s
TZ_=Europe/Madrid; KEYMAP=es; HOST_=k3n0s
ROOTFS_URL=http://os.archlinuxarm.org/os/ArchLinuxARM-aarch64-latest.tar.gz
HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)

while [ $# -gt 0 ]; do
  case $1 in
    --kit) KIT=$2; shift 2 ;;
    --out) OUT=$2; shift 2 ;;
    --size) SIZE=$2; shift 2 ;;
    --components) COMPONENTS=$2; shift 2 ;;
    *) shift ;;
  esac
done
[ -n "$KIT" ] && [ -d "$KIT" ] || { echo "Falta --kit válido" >&2; exit 1; }
[ "$(id -u)" -eq 0 ] || { echo "Ejecuta como root" >&2; exit 1; }
[ "$(uname -m)" = aarch64 ] || { echo "Solo aarch64" >&2; exit 1; }

MNT=$(mktemp -d /var/tmp/k3n-mnt.XXXX)
LOOP=""
cleanup() {
  # Desmontar SIEMPRE antes de borrar: rm -rf sobre /dev montado destruye los
  # nodos de dispositivo del sistema anfitrion.
  pkill -f 'gpg-agent --homedir /etc/pacman.d/gnupg' 2>/dev/null || true
  for m in dev proc sys; do
    mountpoint -q "$MNT/$m" && umount -R "$MNT/$m" || true
  done
  mountpoint -q "$MNT/boot" && umount "$MNT/boot" || true
  mountpoint -q "$MNT" && umount "$MNT" || true
  [ -n "$LOOP" ] && losetup -d "$LOOP" 2>/dev/null || true
  if [ -d "$MNT" ] && ! mountpoint -q "$MNT"; then rm -rf "$MNT"; fi
}
trap cleanup EXIT INT TERM

step() { printf '\n\033[1;36m== %s\033[0m\n' "$*"; }

step "Creando imagen de $SIZE"
rm -f "$OUT"
truncate -s "$SIZE" "$OUT"
LOOP=$(losetup -fP --show "$OUT")

step "Particionando"
printf 'label: gpt\n,512M,U\n,,L\n' | sfdisk -q "$LOOP"
partprobe "$LOOP" 2>/dev/null || true
sleep 1
ESP="${LOOP}p1"; ROOT="${LOOP}p2"
mkfs.vfat -F32 -n K3N0S-ESP "$ESP" >/dev/null
mkfs.ext4 -q -F -L k3n0s "$ROOT"

step "Montando"
mount "$ROOT" "$MNT"
mkdir -p "$MNT/boot"
mount "$ESP" "$MNT/boot"

step "Descargando rootfs de Arch Linux ARM"
if [ ! -f /var/tmp/alarm-rootfs.tar.gz ]; then
  curl -fL --retry 3 -o /var/tmp/alarm-rootfs.tar.gz "$ROOTFS_URL"
fi
tar -xzf /var/tmp/alarm-rootfs.tar.gz -C "$MNT"

ROOT_UUID=$(blkid -s UUID -o value "$ROOT")
ESP_UUID=$(blkid -s UUID -o value "$ESP")
cat > "$MNT/etc/fstab" <<EOF
UUID=$ROOT_UUID	/	ext4	rw,relatime	0 1
UUID=$ESP_UUID	/boot	vfat	rw,relatime,fmask=0022,dmask=0022,codepage=437,iocharset=ascii,shortname=mixed,errors=remount-ro	0 2
EOF

step "Copiando kit y asistente"
mkdir -p "$MNT/opt/k3n0s"
cp -a "$REPO/lib" "$KIT" "$MNT/opt/k3n0s/"
cp -a "$REPO/guest/firstrun" "$MNT/opt/k3n0s/firstrun"
mkdir -p "$MNT/etc/systemd/system"
cp "$REPO/guest/firstrun/k3n0s-firstrun.service" "$MNT/etc/systemd/system/"

step "Instalando el sistema (chroot)"
rm -f "$MNT/etc/resolv.conf" && cat /etc/resolv.conf > "$MNT/etc/resolv.conf"
mount -t proc proc "$MNT/proc" 2>/dev/null || true
mount -t sysfs sys "$MNT/sys" 2>/dev/null || true
mount --bind /dev "$MNT/dev" 2>/dev/null || true

chroot "$MNT" /bin/bash -euo pipefail <<CHROOT
pacman-key --init >/dev/null 2>&1 || true
pacman-key --populate archlinuxarm >/dev/null 2>&1 || true
# El rootfs de ALARM trae un usuario alarm/alarm con uid 1000: fuera antes de crear
# el usuario real, para que este herede el uid y no quede una cuenta abierta.
userdel -r alarm 2>/dev/null || true
groupdel alarm 2>/dev/null || true
pacman -Syu --noconfirm --disable-download-timeout >/dev/null
bash /opt/k3n0s/lib/provision.sh \
  --kit /opt/k3n0s/kit --user $USER_ --host $HOST_ --tz $TZ_ \
  --keymap $KEYMAP --components "$COMPONENTS" --root-uuid $ROOT_UUID

systemctl enable k3n0s-firstrun.service >/dev/null 2>&1
chmod +x /opt/k3n0s/firstrun/k3n0s-firstrun
passwd -l root >/dev/null 2>&1 || true

# Limpieza: nada de identidad ni cachés de origen
rm -f /etc/machine-id /var/lib/dbus/machine-id
rm -f /etc/ssh/ssh_host_*
rm -rf /var/cache/pacman/pkg/* /var/log/* /root/.bash_history /root/.zsh_history
# Un resolv.conf real: NetworkManager lo reescribe, y sin resolved no queda
# un enlace roto que deje la maquina sin DNS en el primer arranque.
gpgconf --kill all 2>/dev/null || true
rm -f /etc/resolv.conf
printf 'nameserver 1.1.1.1\nnameserver 9.9.9.9\n' > /etc/resolv.conf
CHROOT

# pacman-key deja un gpg-agent vivo que mantiene /dev ocupado
pkill -f 'gpg-agent --homedir /etc/pacman.d/gnupg' 2>/dev/null || true
sleep 1
umount "$MNT/dev" 2>/dev/null || true
umount "$MNT/proc" 2>/dev/null || true
umount "$MNT/sys" 2>/dev/null || true

step "Comprobando arranque"
ls -la "$MNT/boot/EFI/BOOT/" 2>/dev/null || echo "  ! sin BOOTAA64.EFI"
ls -la "$MNT/boot/loader/entries/" 2>/dev/null || true
ls -la "$MNT/boot/Image" "$MNT/boot/initramfs-linux.img" 2>/dev/null || true

step "Listo: $OUT ($(du -h --apparent-size "$OUT" | cut -f1) aparente, $(du -h "$OUT" | cut -f1) real)"
