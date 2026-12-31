# media-server

Servidor de midia privado (estilo Netflix) e como restaurar o ambiente.

## Componentes

| Servico | Porta | Funcao |
|---|---|---|
| jellyfin | 8096 | Servidor de midia, transcodificacao (VAAPI) |
| qbittorrent-nox | 8080 | Cliente de torrent (WebUI), user `qbt` |
| prowlarr | 9696 | Indexers |
| radarr | 7878 | Filmes |
| sonarr | 8989 | Series |
| bazarr | 6767 | Legendas |
| flaresolverr | 8191 | Bypass de Cloudflare para indexers |
| caddy | 8088 | Serve o frontend + proxy + portal de login |

Frontend: `late-night-shit` (repo separado), build publicado em `/srv/late-night-shit`.
Biblioteca de midia: HD externo ext4 montado em `/srv/media` (ver fstab por UUID, opcao `nofail`).

## Pacotes

```
pacman -S jellyfin-server jellyfin-web qbittorrent-nox caddy tailscale \
          intel-media-driver libva-utils
yay -S radarr sonarr prowlarr bazarr flaresolverr
# Caddy com plugin caddy-security (binario pronto, sem compilar):
curl -fsSL -o caddy-security "https://caddyserver.com/api/download?os=linux&arch=amd64&p=github.com%2Fgreenpau%2Fcaddy-security"
sudo install -m755 caddy-security /usr/local/bin/caddy-security
```

## Permissoes da biblioteca

Grupo compartilhado `media` com jellyfin, radarr, sonarr, prowlarr, qbt, bazarr e o seu usuario.
`/srv/media` em `2775` (setgid) + ACL default `g::rwx` para todos lerem/gravarem.

## Configs deste diretorio

- `Caddyfile.template` -> `/etc/caddy/Caddyfile` (substituir placeholders, `chown root:caddy`, `chmod 640`).
- `caddy-override.conf` -> `/etc/systemd/system/caddy.service.d/override.conf` (usa o binario com plugin).
- `qbittorrent-nox.service` -> `/etc/systemd/system/qbittorrent-nox.service`.

Os servicos radarr/sonarr/prowlarr/bazarr/jellyfin usam os units dos proprios pacotes.

## Acesso remoto

Tailscale Funnel expoe o Caddy (8088) numa URL publica HTTPS sem dominio nem abrir portas:

```
sudo tailscale up
sudo tailscale funnel --bg 8088
```

Autenticacao: portal de login do caddy-security (cookie de sessao), usuario `latenightshit`.

## Hardware transcoding (Intel)

Adicionar o user `jellyfin` aos grupos `render` e `video`. No Jellyfin: Dashboard >
Reproducao > Transcodificacao > VAAPI, device `/dev/dri/renderD128`.

## Habilitar servicos

```
sudo systemctl enable --now jellyfin qbittorrent-nox prowlarr radarr sonarr bazarr flaresolverr caddy tailscaled
```
