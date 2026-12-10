# K3n0sOS

Instalador reproducible de mi entorno de Arch Linux (aarch64) sobre UTM en Apple Silicon.

En lugar de enviar un disco virtual de ~40 GB, esto envía ~200 MB: la lista de paquetes,
los servicios, los dotfiles y el fondo de pantalla. El destinatario instala desde una ISO
aarch64 y el script reconstruye el resto.

## Flujo

| Fase | Dónde se ejecuta | Qué hace |
| --- | --- | --- |
| 1. Recogida | `collect/collect.sh` en la VM origen | Exporta paquetes, servicios, dotfiles, configs de `/etc` y el fondo de pantalla, excluyendo secretos |
| 2. Kit | `build/` | Depura el export y genera el paquete instalable |
| 3. Instalación | `install/install.sh` en la ISO live | Particiona, despliega Arch, aplica paquetes, servicios y dotfiles |

## Requisitos del destinatario

- Mac Apple Silicon (M1/M2/M3/M4). La VM es aarch64: no arranca en un Mac Intel.
- UTM instalado.
- ISO aarch64 de Arch.
- Conexión a internet durante la instalación.

## Estado

- [x] Recolector de setup (`collect/collect.sh`)
- [ ] Kit de instalación (`build/`)
- [ ] Instalador desatendido (`install/`)
- [ ] Guía paso a paso para el destinatario
- [ ] Prueba completa en una VM limpia

## Seguridad

No salen del origen: claves SSH y GPG, tokens de CLIs, perfiles de navegador,
historiales de shell, `machine-id`, claves de host de SSH, configuraciones de red ni
ningún archivo de usuario fuera de los dotfiles. El sistema destino genera su propia
identidad (usuario, contraseña, host keys, machine-id) en la instalación.

La carpeta `data/` (export saneado) nunca se versiona: está en `.gitignore` y este repo
es privado porque los dotfiles son personales.

## Fondo de pantalla

`collect.sh` detecta el wallpaper activo (hyprpaper, swww, feh, sway, GNOME, XFCE) y lo
incluye en el kit como `wallpaper/default.*`, que pasa a ser el fondo por defecto del
sistema instalado.
