# K3n0s OS

**Arch Linux con Hyprland, listo para usar, dentro de tu Mac.**
Un clic: se descarga lo que necesita, crea la máquina y arranca en tu nuevo escritorio.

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

## Instalación

### macOS Apple Silicon (v0.0.1)

Requisitos: Mac M1/M2/M3/M4, macOS 13+, 30 GB libres y conexión a internet.

**DMG (recomendado)** — descarga directa, sin terminal:

1. Descarga **[K3n0sOS-0.0.1-arm64.dmg](https://github.com/Max-D-Hollow/K3n0sOS/releases/latest/download/K3n0sOS-0.0.1-arm64.dmg)** desde [Releases](https://github.com/Max-D-Hollow/K3n0sOS/releases/latest).
2. Arrastra `K3n0sOS.app` a Aplicaciones y ábrela.
3. Ya está. No instalas UTM, no configuras ninguna máquina, no abres Terminal: la app lo monta todo sola y te arranca el escritorio.

> La app aún no está notarizada por Apple. Si macOS la bloquea: clic derecho → Abrir, o `xattr -dr com.apple.quarantine /Applications/K3n0sOS.app`.
> La primera vez macOS puede pedir permiso para controlar el motor interno (un aviso del sistema); lo aceptas y no vuelve a salir.

**curl (una línea, macOS):**

```bash
curl -fsSL https://raw.githubusercontent.com/Max-D-Hollow/K3n0sOS/main/installer/macos/k3n0s-install.sh | bash
```

**Homebrew (macOS):**

```bash
brew tap Max-D-Hollow/k3n0s https://github.com/Max-D-Hollow/K3n0sOS
brew install --cask k3n0s
```

### Linux (Arch / otros) — v0.1.0, pendiente

Todavía no hay instalador Linux. Cuando salga será un comando así:

```bash
curl -fsSL https://raw.githubusercontent.com/Max-D-Hollow/K3n0sOS/main/installer/linux/k3n0s-install.sh | bash
```

Por ahora, en Linux la ruta es manual: QEMU/KVM + la imagen `aarch64` del release (ver roadmap).

### Qué hace al abrirse, paso a paso

1. Comprueba Apple Silicon, versión de macOS y espacio libre.
2. Descarga internamente el motor que necesita y lo guarda en
   `~/Library/Application Support/K3n0sOS`. **Sin permisos de administrador** y sin
   aparecer en Launchpad: no tienes que instalar UTM ni nada aparte.
3. Descarga el sistema por trozos y verifica el SHA-256 de cada uno.
4. Crea la máquina (4 CPU, 8 GB de RAM, red compartida, gráficos virtio) y la arranca.
5. La primera vez, dentro de la máquina, te pregunta tu nombre,
   contraseña, idioma y el nombre de tu agente.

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
| 4. Instalador | `installer/macos/k3n0s-install.sh` | Motor propio, descarga verificada, VM y arranque |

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
- [x] Instalador de macOS: motor propio, descarga verificada, VM creada y arrancada sin tocar nada
- [x] Asistente de primer arranque (usuario, idioma, agente, seguridad opcional)
- [x] Imagen aarch64 generada desde cero con Arch Linux ARM
- [ ] Firma y notarización de la app con cuenta de desarrollador de Apple
- [ ] Prueba de instalación en un Mac distinto del de desarrollo

## Roadmap

K3n0sOS nace como una distribución con instaladores para cada sistema:

| Versión | Plataforma | Cómo |
| --- | --- | --- |
| v0.0.1 | macOS Apple Silicon | motor UTM embebido + imagen aarch64 |
| v0.1.0 | Linux (Arch, Debian, Fedora) | script de un comando con QEMU/KVM |
| v0.2.0 | macOS Intel | VirtualBox o QEMU x86_64 |
| v0.3.0 | Windows | VirtualBox + imagen x86_64 |

La v0.1.0 también sustituye UTM por un runtime propio de K3n0sOS (QEMU + SDL),
al estilo de Try Omarchy, para que ni siquiera haya un motor de terceros debajo.
Cada versión amplía herramientas, temas y personalización. La idea es que K3n0sOS
mejore con el tiempo y que actualizar sea tan fácil como volver a ejecutar el instalador.

## Seguridad

La imagen pública **no lleva datos personales**: ni claves, ni historiales, ni perfiles
de navegador, ni memoria del agente, ni herramientas internas. `build/secret-scan.sh`
aborta el empaquetado si aparece un token o una clave. La máquina genera su propia
identidad al arrancar (`machine-id`, claves SSH, usuario).

## Autor

**Maxasum D.Hollow** — [GitHub](https://github.com/Max-D-Hollow)
