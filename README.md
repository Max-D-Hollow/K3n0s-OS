# K3n0sOS

**Arch Linux con Hyprland, listo para usar, dentro de tu Mac.**
Un clic: instala UTM, crea la máquina virtual y arranca en tu nuevo escritorio.

![K3n0sOS — Ghostty con fastfetch sobre Waybar](docs/assets/preview-desktop.jpg)

![K3n0sOS — escritorio limpio con el fondo Hollow Sound](docs/assets/preview-system.jpg)

K3n0sOS es un entorno de escritorio completo empaquetado como imagen de sistema.
No es una ISO que hay que instalar a mano: es una máquina ya montada que se importa
y arranca. La primera vez te pregunta tu nombre, contraseña, idioma y cómo quieres
llamar a tu agente de OpenCode. A partir de ahí, entra directo a Hyprland.

Desarrollado por **Maxasum D.Hollow**.

## Qué incluye

| Capa | Qué hay |
| --- | --- |
| Escritorio | Hyprland, Waybar, rofi, mako, hyprlock, hypridle, hyprpaper, nwg-dock |
| Terminal | **kitty** por defecto con la configuración incluida, Ghostty 1.4, zsh + powerlevel10k + plugins |
| Navegador | Zen Browser (aarch64) |
| Herramientas | yazi, neovim, btop, fastfetch, lsd, bat, ripgrep, fzf, starship, lazygit |
| Tema | matugen, wallpapers, iconos Papirus, fuentes Nerd |
| Agente | OpenCode con instrucciones propias y nombre configurable en el primer arranque |
| Seguridad | Set BlackArch opcional, instalable desde el asistente de primer arranque |

## Instalación en macOS (Apple Silicon)

Requisitos: Mac con M1 o superior, macOS 13+, 30 GB libres y conexión a internet.

### Opción 1 · Instalador gráfico

Descarga **[K3n0sOS-0.0.1-arm64.dmg](https://github.com/Max-D-Hollow/K3n0sOS/releases/download/v0.0.1/K3n0sOS-0.0.1-arm64.dmg)**
desde [Releases](https://github.com/Max-D-Hollow/K3n0sOS/releases), arrastra la app a
Aplicaciones y ábrela. macOS pedirá permiso de administrador para instalar UTM y de red
para la máquina virtual: acéptalos.

> La app todavía no está notarizada por Apple (eso requiere cuenta de desarrollador).
> Si macOS la bloquea: clic derecho → Abrir, o `xattr -dr com.apple.quarantine /Applications/K3n0sOS.app`.

### Opción 2 · Terminal

```bash
curl -fsSL https://raw.githubusercontent.com/Max-D-Hollow/K3n0sOS/main/installer/macos/k3n0s-install.sh | bash
```

### Opción 3 · Homebrew

```bash
brew tap max-d-hollow/k3n0s
brew install --cask k3n0s
```

### Qué hace el instalador, paso a paso

1. Comprueba que el Mac es Apple Silicon, la versión de macOS y el espacio libre.
2. Instala **UTM** si no está (descarga oficial, copia a `/Applications`).
3. Descarga la imagen del sistema por trozos y **verifica el SHA-256** de cada uno.
4. Crea `~/K3n0sOS/K3n0sOS.utm` con 4 CPU, 8 GB de RAM, red NAT y gráficos virtio.
5. Abre UTM y arranca la máquina.

## Primer arranque

Dentro de la VM aparece el asistente de K3n0sOS en pantalla completa:

- nombre de usuario y contraseña
- nombre del equipo, zona horaria e idioma del teclado
- **nombre de tu agente** (por defecto `K3N0S`)
- set de seguridad BlackArch opcional

Al terminar, reinicia y entra directo a Hyprland con el fondo por defecto.
Los atajos, alias de zsh, Waybar, rofi y kitty ya están puestos.

## Cómo está hecho

| Fase | Dónde | Qué hace |
| --- | --- | --- |
| 1. Recogida | `collect/collect.sh` en el equipo origen | Exporta paquetes, servicios, dotfiles, `/etc` y wallpaper, sin secretos |
| 2. Kit | `build/make-kit.sh`, `build/public-kit.sh` | Depura el export y quita datos personales para la imagen pública |
| 3. Imagen | `guest/image/build-image.sh` | Instala Arch aarch64 en una imagen GPT+ESP, aplica el kit y deja el asistente de primer arranque |
| 4. Instalador | `installer/macos/k3n0s-install.sh` | UTM, descarga verificada, VM y arranque |

Los scripts de instalación llevan la firma del autor:

```
K3n0sOS · Maxasum D.Hollow
```

## Instalación manual (ISO)

Sigue existiendo el camino clásico: ISO archboot aarch64, el asistente `k3n0s` y el kit
personal. Está en [`docs/INSTALAR.md`](docs/INSTALAR.md).

## Estado

**v0.0.1 — primera versión pública, en pruebas.**

- [x] Escritorio completo, dotfiles y wallpaper probados en la VM de origen
- [x] Instalador de macOS: UTM, descarga verificada, creación de la VM
- [x] Asistente de primer arranque (usuario, idioma, agente, seguridad opcional)
- [x] Imagen aarch64 generada desde cero con Arch Linux ARM
- [ ] Firma y notarización de la app con cuenta de desarrollador de Apple
- [ ] Prueba de instalación en un Mac distinto del de desarrollo

## Roadmap

K3n0sOS nace como una distribución con instaladores para cada sistema:

| Versión | Plataforma | Cómo |
| --- | --- | --- |
| v0.0.1 | macOS Apple Silicon | UTM + imagen aarch64 |
| v0.1.0 | Linux (Arch, Debian, Fedora) | script de un comando con QEMU/KVM |
| v0.2.0 | macOS Intel | VirtualBox o QEMU x86_64 |
| v0.3.0 | Windows | VirtualBox + imagen x86_64 |

Cada versión amplía herramientas, temas y personalización. La idea es que K3n0sOS
mejore con el tiempo y que actualizar sea tan fácil como volver a ejecutar el instalador.

## Seguridad

La imagen pública **no lleva datos personales**: ni claves, ni historiales, ni perfiles
de navegador, ni memoria del agente, ni herramientas internas. `build/secret-scan.sh`
aborta el empaquetado si aparece un token o una clave. La máquina genera su propia
identidad al arrancar (`machine-id`, claves SSH, usuario).

## Autor

**Maxasum D.Hollow** — [GitHub](https://github.com/Max-D-Hollow)
