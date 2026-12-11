# K3n0sOS v0.0.1

Primera versión pública. K3n0sOS es Arch Linux con Hyprland empaquetado como máquina
virtual lista para usar en un Mac con Apple Silicon.

## Qué puedes hacer

- Descargar la imagen, crear la VM y arrancar en tu escritorio sin instalar Arch.
- Configurar usuario, contraseña, idioma, zona horaria y el nombre de tu agente en el
  primer arranque.
- Instalar el set de seguridad BlackArch desde el mismo asistente (opcional).
- Usar Hyprland, Waybar, rofi, kitty, Zen Browser, zsh con tu prompt y tus alias.

## Instalación

Instalador gráfico (recomendado):

1. Descarga `K3n0sOS-0.0.1-arm64.dmg` (abajo).
2. Arrastra la app a Aplicaciones y ábrela.
3. Listo. Se descarga el motor, el sistema y arranca el escritorio. No pide contraseña de administrador.

Terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/Max-D-Hollow/K3n0sOS/main/installer/macos/k3n0s-install.sh | bash
```

Homebrew:

```bash
brew tap max-d-hollow/k3n0s
brew install --cask k3n0s
```

## Assets

- `K3n0sOS-0.0.1-arm64.dmg` — instalador para macOS Apple Silicon.
- `k3n0sos-v0.0.1-aarch64.img.zst.NNN` — imagen del sistema por trozos.
- `parts.txt` — tamaños y SHA-256 de cada trozo.
- `zstd` — descompresor para macOS (el instalador lo descarga solo).

## Requisitos

Mac con M1 o superior, macOS 13 o superior, 30 GB libres. La app aún no está
notarizada por Apple: si macOS la bloquea, clic derecho → Abrir o
`xattr -dr com.apple.quarantine /Applications/K3n0sOS.app`.

## Lo que falta

- Firma y notarización con cuenta de desarrollador de Apple.
- Instaladores para Linux (v0.1.0), macOS Intel (v0.2.0) y Windows (v0.3.0).

Hecho por Maxasum D.Hollow.
