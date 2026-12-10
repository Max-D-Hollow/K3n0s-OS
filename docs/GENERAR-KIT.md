# Generar el kit personal

El `...-personal.run` no se puede fabricar sin el export del equipo de origen. Son cuatro
pasos, dos en el Mac y dos en la VM.

## 1. Servir el recolector desde el Mac

```bash
git clone https://github.com/Max-D-Hollow/K3n0sOS.git
cd K3n0sOS
python3 -m http.server 8000
```

## 2. Ejecutarlo dentro de la VM

```bash
curl -s http://192.168.64.1:8000/collect/collect.sh -o /tmp/collect.sh
bash /tmp/collect.sh
```

Genera `~/k3n0s-export.tar.zst` (paquetes, servicios, dotfiles, `/etc` y wallpaper).
Pedirá sudo una vez para leer `/etc`. No toca nada del sistema.

## 3. Traerlo al Mac

```bash
mkdir -p data
scp usuario@192.168.64.5:~/k3n0s-export.tar.zst data/
```

## 4. Construir el kit

```bash
bash build/make-kit.sh --export data/k3n0s-export.tar.zst --run
```

Resultado: `dist/K3n0sOS-kit-personal.run`. Ese es el fichero que se envía.

## Qué entra y qué no

**Entra:** lista de paquetes explícitos y AUR, servicios habilitados, `~/.config`,
`.zshrc`/`.bashrc` y demás dotfiles, configs seleccionadas de `/etc`, el wallpaper.

**No entra:** claves SSH y GPG, tokens de CLIs, perfiles de navegador, historiales,
`machine-id`, claves de host, estado de Tailscale/VPN ni archivos personales fuera de los
dotfiles. El escáner `build/secret-scan.sh` aborta el empaquetado si algo se cuela.

## Uso en el destino

- Sistema limpio: `sudo bash K3n0sOS-kit-personal.run install` desde la ISO.
- Arch ya instalado: `sudo bash K3n0sOS-kit-personal.run setup`.
