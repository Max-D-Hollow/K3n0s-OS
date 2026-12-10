# K3n0sOS

Instalador reproducible de mi entorno de Arch Linux (aarch64) sobre UTM en Apple Silicon.

![K3n0sOS](docs/assets/preview-desktop.jpg)

En lugar de enviar un disco virtual de ~40 GB, esto envía ~200 MB: la lista de paquetes,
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

## Estado

- [x] Recolector de setup (`collect/collect.sh`)
- [x] Asistente e instalador (`k3n0s`, `lib/`)
- [ ] Kit de instalación (`build/`)
- [ ] Guía paso a paso para el destinatario
- [ ] Prueba completa de extremo a extremo en una VM limpia

## Seguridad

Nada sensible viaja en el kit. Quedan fuera por diseño: claves SSH y GPG, tokens de
CLIs, perfiles de navegador, historiales de shell, `machine-id`, claves de host, estado
de Tailscale/VPN, configuraciones de red y cualquier archivo de usuario fuera de los
dotfiles. `build/` incluye un escáner que aborta el empaquetado si detecta algo
sospechoso.

El sistema destino genera su propia identidad: usuario, contraseña, host keys y
`machine-id` nuevos. La carpeta `data/` nunca se versiona y este repo es privado
porque los dotfiles son personales.
