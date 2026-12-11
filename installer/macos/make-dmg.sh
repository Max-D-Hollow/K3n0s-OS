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
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

say "Compilando la app"
swiftc -O -o "$APP/Contents/MacOS/K3n0sOS" "$HERE/K3n0sOS.swift" \
  -framework Cocoa -target arm64-apple-macos13.0

cp "$HERE/k3n0s-install.sh" "$APP/Contents/Resources/"
chmod +x "$APP/Contents/Resources/k3n0s-install.sh"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleExecutable</key><string>K3n0sOS</string>
	<key>CFBundleIdentifier</key><string>dev.k3n0s.installer</string>
	<key>CFBundleName</key><string>K3n0sOS</string>
	<key>CFBundleDisplayName</key><string>K3n0sOS</string>
	<key>CFBundlePackageType</key><string>APPL</string>
	<key>CFBundleShortVersionString</key><string>${VERSION}</string>
	<key>CFBundleVersion</key><string>${VERSION}</string>
	<key>LSMinimumSystemVersion</key><string>13.0</string>
	<key>NSHighResolutionCapable</key><true/>
	<key>NSAppleEventsUsageDescription</key><string>K3n0sOS registra la máquina virtual en su motor para poder arrancarla.</string>
	<key>LSApplicationCategoryType</key><string>public.app-category.developer-tools</string>
</dict>
</plist>
PLIST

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
  /usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string K3n0sOS" "$APP/Contents/Info.plist"
fi

plutil -lint "$APP/Contents/Info.plist" >/dev/null
codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || true

say "Preparando el DMG"
mkdir -p "$OUT/dmg"
cp -R "$APP" "$OUT/dmg/"
ln -s /Applications "$OUT/dmg/Applications"
cat > "$OUT/dmg/LEEME.txt" <<'EOF'
K3n0sOS · Maxasum D.Hollow

1. Arrastra K3n0sOS.app a Aplicaciones.
2. Ábrela. No hay nada más que hacer: se descarga su propio motor de
   máquina virtual, el sistema y te deja el escritorio arrancando.

La primera vez macOS pide permiso para controlar el motor de la máquina
virtual (acepta). No pide contraseña de administrador.

Si macOS dice que la app no se puede abrir (aún no está notarizada):

  xattr -dr com.apple.quarantine /Applications/K3n0sOS.app

O instala desde la terminal, sin Gatekeeper:

  curl -fsSL https://raw.githubusercontent.com/Max-D-Hollow/K3n0sOS/main/installer/macos/k3n0s-install.sh | bash
EOF

hdiutil create -quiet -volname "K3n0sOS" -srcfolder "$OUT/dmg" -ov -format UDZO \
  "$OUT/K3n0sOS-${VERSION}-arm64.dmg"
rm -rf "$OUT/dmg" "$APP"

say "Hecho: $OUT/K3n0sOS-${VERSION}-arm64.dmg ($(du -h "$OUT/K3n0sOS-${VERSION}-arm64.dmg" | cut -f1))"
