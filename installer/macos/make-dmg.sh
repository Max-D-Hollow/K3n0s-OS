#!/usr/bin/env bash
# Construye K3n0sOS.app y el DMG de instalación para macOS Apple Silicon.
#   installer/macos/make-dmg.sh
set -Eeuo pipefail

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
OUT="$ROOT/dist"
APP="$OUT/K3n0sOS.app"
ICON_SRC="${ICON:-$HOME/Pictures/HlogoWH.png}"
VERSION=${VERSION:-0.0.1}

say() { printf '\033[1;36m== %s\033[0m\n' "$*"; }

rm -rf "$APP" "$OUT/dmg" "$OUT/K3n0sOS-${VERSION}-arm64.dmg"
mkdir -p "$OUT"

say "Compilando la app"
cat > /tmp/k3n0s-app.applescript <<'EOF'
on run
	set installer to POSIX path of (path to resource "k3n0s-install.sh")
	tell application "Terminal"
		activate
		do script "bash " & quoted form of installer
	end tell
end run
EOF
osacompile -o "$APP" /tmp/k3n0s-app.applescript
rm -f /tmp/k3n0s-app.applescript
cp "$HERE/k3n0s-install.sh" "$HERE/config.template.plist" "$APP/Contents/Resources/"
chmod +x "$APP/Contents/Resources/k3n0s-install.sh"

if [ -f "$ICON_SRC" ]; then
  say "Icono"
  ICONSET=/tmp/k3n0s.iconset
  rm -rf "$ICONSET"; mkdir -p "$ICONSET"
  for s in 16 32 64 128 256 512; do
    sips -z $s $s "$ICON_SRC" --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
    sips -z $((s*2)) $((s*2)) "$ICON_SRC" --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
  done
  iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/K3n0sOS.icns"
  rm -rf "$ICONSET"
  /usr/libexec/PlistBuddy -c "Set :CFBundleIconFile K3n0sOS" "$APP/Contents/Info.plist" 2>/dev/null || \
    /usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string K3n0sOS" "$APP/Contents/Info.plist"
fi

/usr/libexec/PlistBuddy -c "Set :CFBundleName K3n0sOS" "$APP/Contents/Info.plist" 2>/dev/null || true
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier dev.k3n0s.installer" "$APP/Contents/Info.plist" 2>/dev/null || true
codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || true

say "Preparando el DMG"
mkdir -p "$OUT/dmg"
cp -R "$APP" "$OUT/dmg/"
ln -s /Applications "$OUT/dmg/Applications"
cat > "$OUT/dmg/LEEME.txt" <<'EOF'
K3n0sOS · Maxasum D.Hollow

1. Arrastra K3n0sOS.app a Aplicaciones.
2. Ábrela. Instalará UTM si falta, descargará el sistema y creará la VM.
3. La primera vez macOS pedirá permiso de administrador para UTM y de red
   para la máquina virtual: acéptalos.

Si macOS dice que la app no se puede abrir (no está notarizada todavía):

  xattr -dr com.apple.quarantine /Applications/K3n0sOS.app

O instala desde la terminal, sin Gatekeeper:

  curl -fsSL https://raw.githubusercontent.com/Max-D-Hollow/K3n0sOS/main/installer/macos/k3n0s-install.sh | bash
EOF

hdiutil create -quiet -volname "K3n0sOS" -srcfolder "$OUT/dmg" -ov -format UDZO \
  "$OUT/K3n0sOS-${VERSION}-arm64.dmg"
rm -rf "$OUT/dmg" "$APP"

say "Hecho: $OUT/K3n0sOS-${VERSION}-arm64.dmg ($(du -h "$OUT/K3n0sOS-${VERSION}-arm64.dmg" | cut -f1))"
