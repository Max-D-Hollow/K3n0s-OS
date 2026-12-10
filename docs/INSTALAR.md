# Instalar K3n0sOS

Guía para el destinatario. No hace falta saber Linux: son seis pasos y un asistente.

## Lo que necesitas

- Un Mac con Apple Silicon (M1/M2/M3/M4).
- **UTM**: https://mac.getutm.app (gratis; también en la App Store).
- La ISO de **archboot aarch64**:
  https://release.archboot.com/aarch64/latest/iso/
  (elige el fichero `...-ARCH-aarch64.iso`).
- El fichero **`K3n0sOS-kit.run`** que te pasan por Wormhole.
- Internet en el Mac.

> La máquina es aarch64. En un Mac Intel no arranca.

## 1. Crear la máquina en UTM

UTM → **+** → **Virtualize** → **Linux**.

- **Boot ISO**: selecciona el `.iso` de archboot.
- **Continue** → asigna **8192 MB** de RAM y **8** CPUs.
- **Storage**: 40 GB (puedes subir; se amplía después).
- Deja el resto por defecto: UEFI, red compartida, vídeo `virtio-ramfb-gl`.

Guarda y arranca.

## 2. Arrancar la ISO

Espera a que archboot termine de cargar. Te dará una consola como **root**.
No instales nada a mano: el asistente lo hace.

## 3. Conectar a internet

Dentro de la ISO:

```bash
nmtui
```

Elige **Activate a connection**, selecciona tu red y pon la contraseña. Sal con `Esc`.

Comprueba:

```bash
ping -c1 archlinuxarm.org
```

## 4. Meter el kit en la máquina

En el **Mac**, clona el repo y sirve la carpeta por HTTP:

```bash
git clone https://github.com/Max-D-Hollow/K3n0sOS.git
cd K3n0sOS
python3 -m http.server 8000
```

En la **ISO**:

```bash
curl -O http://192.168.64.1:8000/dist/K3n0sOS-kit-default.run
```

Si esa IP no responde, mira cuál es tu puerta de enlace y usa esa:

```bash
ip route | grep default
```

> `K3n0sOS-kit-default.run` trae el perfil genérico (sin datos personales). Si quien te
> pasa el repo genera también `K3n0sOS-kit-personal.run`, usa ese en su lugar.

## 5. Ejecutar el asistente

```bash
bash K3n0sOS-kit-default.run install
```

El asistente te pregunta, en este orden:

1. **Disco** donde instalar. Se borra entero.
2. **Usuario** y **contraseña**.
3. **Nombre del equipo**, zona horaria y teclado.
4. **Componentes** (escritorio, terminal, navegador, desarrollo, seguridad, audio).
5. **Resumen**: revísalo y confirma.

Después instala solo. Tarda entre 15 y 40 minutos según la red y si eliges el
componente de seguridad.

## 6. Terminar

```bash
reboot
```

Cuando se apague, en UTM: **Settings → Drives → desmarca la ISO** y arranca de nuevo.
Entrarás en tu escritorio con el fondo, la terminal, el navegador y los atajos ya puestos.

## Si ya tienes Arch instalado (kit personal)

Si el sistema ya está montado y solo falta la configuración, no reinstales nada:

```bash
curl -O http://192.168.64.1:8000/dist/K3n0sOS-kit-personal.run
sudo bash K3n0sOS-kit-personal.run setup
```

`setup` aplica paquetes, dotfiles, servicios y wallpaper sobre el sistema actual. No
reparticiona ni toca el arranque.

> El fichero `K3n0sOS-kit-personal.run` lo genera el dueño del setup con su export. El
> `...-default.run` que viene en el repo solo trae el perfil genérico y el wallpaper: no
> incluye dotfiles, atajos ni `.bashrc`.

## Si algo falla

- **No hay red en la ISO**: repite `nmtui`. Sin red no hay instalación.
- **`curl` no conecta a 192.168.64.1**: el servidor del Mac debe estar corriendo y en la
  misma red compartida. Comprueba la puerta de enlace con `ip route`.
- **El instalador se para en un paquete**: anota el nombre y el mensaje; el registro
  completo queda en `/var/log/k3n0s-provision.log` dentro del sistema instalado.
- **No arranca tras reiniciar**: en UTM desactiva el arranque desde ISO y verifica que
  el disco sigue como primer dispositivo.

## Qué NO trae

Nada personal del equipo de origen: ni archivos, ni claves, ni historiales, ni sesiones.
Es una instalación limpia con las herramientas y la configuración.
