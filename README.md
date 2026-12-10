# K3n0sOS

Instalador reproducible de mi entorno de Arch Linux (aarch64) sobre UTM en Apple Silicon.

![K3n0sOS — Ghostty con fastfetch sobre Waybar](docs/assets/preview-desktop.jpg)

![K3n0sOS — escritorio limpio con el fondo Hollow Sound](docs/assets/preview-system.jpg)

En lugar de enviar un disco virtual de ~40 GB, esto envía ~25 MB: la lista de paquetes,
los servicios, los dotfiles y el fondo de pantalla. El destinatario arranca una ISO
aarch64, lanza un comando y un asistente le guía por la instalación.

## Qué incluye

- **Hyprland** con Waybar, notificaciones y atajos ya configurados.
- **Ghostty** como terminal por defecto, con su tema y fuente.
- **Zen Browser** compilado para aarch64 (`zen.linux-aarch64`).
- **Zsh** con prompt, alias y plugins.
- **BlackArch** en su repo `aarch64`, con el set de herramientas de seguridad.
- **Fondo de pantalla** propio, que pasa a ser el default del sistema instalado.
- **Repos, servicios, variables de entorno y dotfiles** tal y como están en el equipo
  de origen.

## Cómo funciona

| Fase | Dónde se ejecuta | Qué hace |
| --- | --- | --- |
| 1. Recogida | `collect/collect.sh` en la VM origen | Exporta paquetes, servicios, dotfiles, configs de `/etc` y el fondo de pantalla, excluyendo secretos |
| 2. Kit | `build/make-kit.sh` | Depura el export, lo categoriza y genera el paquete instalable |
| 3. Instalación | `bash k3n0s install` en la ISO live | Asistente: disco, usuario, contraseña, componentes y resumen. Particiona, despliega Arch y aplica el perfil |

## El asistente

```
   ██╗  ██╗██████╗ ███╗   ██╗ ██████╗ ███████╗
   ██║ ██╔╝╚════██╗████╗  ██║██╔═████╗██╔════╝
   █████╔╝  █████╔╝██╔██╗ ██║██║██╔██║███████╗
   ██╔═██╗  ╚═══██╗██║╚██╗██║████╔╝██║╚════██║
   ██║  ██╗██████╔╝██║ ╚████║╚██████╔╝███████║
   ╚═╝  ╚═╝╚═════╝ ╚═╝  ╚═══╝ ╚═════╝ ╚══════╝
   instalador de entorno Arch · aarch64 · v0.1.0
```

Menús con flechas, checklist de componentes, confirmación con resumen antes de tocar
el disco. Sin dependencias externas: ANSI puro, funciona en cualquier ISO live.

## Requisitos del destinatario

- Mac Apple Silicon (M1/M2/M3/M4). La VM es aarch64: no arranca en un Mac Intel.
- UTM instalado.
- ISO aarch64 de Arch (archboot).
- Conexión a internet durante la instalación.


## Probarlo ya

Dos kits, según lo que haya que hacer:

| Fichero | Contenido | Para qué |
| --- | --- | --- |
| `dist/K3n0sOS-kit-personal.run` | Mi setup completo: paquetes, dotfiles, atajos, Ghostty, wallpaper | Instalar o aplicar mi entorno |
| `dist/K3n0sOS-kit-default.run` | Perfil genérico y wallpaper, sin dotfiles | Probar el motor en una VM limpia |

```bash
git clone https://github.com/Max-D-Hollow/K3n0sOS.git
cd K3n0sOS
python3 -m http.server 8000          # desde el Mac, para servir el kit a la ISO
```

Después, en una ISO archboot aarch64 dentro de UTM, sigue
[`docs/INSTALAR.md`](docs/INSTALAR.md).

Si el Arch ya está instalado y solo falta la configuración:

```bash
curl -O http://192.168.64.1:8000/dist/K3n0sOS-kit-personal.run
sudo bash K3n0sOS-kit-personal.run setup
```

`setup` aplica paquetes, dotfiles, servicios, Ghostty y wallpaper sobre el sistema actual
sin reparticionar ni tocar el arranque. Si el home no es `k3n0s`, las rutas de las configs
se reescriben al usuario real.

## Verificado

- Nombres de paquete contrastados con `archlinuxarm.org`; el set de seguridad está
  filtrado contra el repo `aarch64` de BlackArch (4338 paquetes).
- `/boot/Image` e `/boot/initramfs-linux.img` confirmados en el PKGBUILD de
  `linux-aarch64`.
- Menús y checklist del asistente probados en PTY; el `.run` se descomprime y arranca.
- El escáner de secretos bloquea tokens y claves, y aprueba el kit personal.
- El kit personal sale del export real de mi VM: 157 ficheros de dotfiles, 134 paquetes
  repartidos por componente y el binario aarch64 de Ghostty 1.4.0.

**No verificado todavía:** el flujo completo sobre disco real (particionado, `pacstrap`,
arranque con systemd-boot) y `setup` ejecutado de principio a fin sobre un Arch ajeno.
Requiere una VM limpia y un usuario distinto: es el último paso antes de darlo por bueno.

## Seguridad

Nada sensible viaja en el kit. Quedan fuera por diseño: claves SSH y GPG, tokens de
CLIs, perfiles de navegador, historiales de shell, `machine-id`, claves de host, estado
de Tailscale/VPN, configuraciones de red y cualquier archivo de usuario fuera de los
dotfiles. `build/` incluye un escáner que aborta el empaquetado si detecta algo
sospechoso.

El sistema destino genera su propia identidad: usuario, contraseña, host keys y
`machine-id` nuevos. La carpeta `data/` nunca se versiona y este repo es privado
porque los dotfiles son personales.
