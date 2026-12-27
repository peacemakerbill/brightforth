<img src="../../docs/assets/banner.svg" width="100%" alt="Brightforth">

# <img src="../../docs/assets/icons/layers.svg" width="28" height="28" alt="">&nbsp;Docker and a single server

![Docker Compose v2](https://img.shields.io/badge/Docker-Compose%20v2-2563EB?labelColor=101014) ![HTTPS with Caddy](https://img.shields.io/badge/HTTPS-Caddy-1F7A4D?labelColor=101014)

<img src="../targets.svg" width="100%" alt="The places Brightforth can run">

One Linux server, Docker for the services, Caddy for HTTPS. Read [What every setup needs](../README.md) first.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/folder.svg" width="22" height="22" alt="">&nbsp;1. Prepare

A server with 4 GB of memory or more, [Docker](https://docs.docker.com/engine/install/), [Caddy](https://caddyserver.com/docs/install), a replica set database, and DNS records for `app`, `auth`, `social`, `messenger`, `funding`, `wallet`, `ai` and `hakikisha`.

```bash
mkdir -p /opt/brightforth && cd /opt/brightforth
for s in auth social messenger funding wallet c2b-hakikisha ai; do
  git clone https://github.com/peacemakerbill/brightforth-$s-service.git
  cp brightforth-$s-service/deploy/env/production.env.example $s.env
  chmod 600 $s.env
done
```

Fill in each `.env` file. Services reach each other by container name:

```
AUTH_SERVICE_URL=http://auth:9101        # every file except auth.env
SOCIAL_SERVICE_URL=http://social:9102    # auth.env
WALLET_SERVICE_URL=http://wallet:9105    # funding.env and c2b-hakikisha.env
```

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/rocket.svg" width="22" height="22" alt="">&nbsp;2. Build and start

```bash
cd /opt/brightforth
docker network create brightforth
for s in auth social messenger funding wallet c2b-hakikisha ai; do
  case $s in auth) port=9101;; social) port=9102;; messenger) port=9103;; funding) port=9104;; wallet) port=9105;; ai) port=9106;; c2b-hakikisha) port=9107;; esac
  files=""
  case $s in
    auth|social) files="-v brightforth-$s:/data -e STORAGE_ROOT=/data/files" ;;
    messenger) files="-v brightforth-$s:/data -e STORAGE_ROOT=/data/files -e CALLS_RECORDINGS_DIR=/data/recordings" ;;
  esac
  [ $s = auth ] && files="$files -e KYC_KEYRING_FILE=/data/.kyc-keyring"
  docker build -t brightforth-$s brightforth-$s-service
  docker run -d --name $s --network brightforth --restart unless-stopped \
    --env-file $s.env -e PORT=$port -p 127.0.0.1:$port:$port $files brightforth-$s
done
```

The auth, social and messenger images own `/data`, so a new named volume is writable. A volume made by an older image needs this once: `docker run --rm -v brightforth-auth:/data alpine chown -R 65534:65534 /data`.

`--env-file` takes values as written: no quotes around them.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/shield.svg" width="22" height="22" alt="">&nbsp;3. HTTPS

`/etc/caddy/Caddyfile`, with your domain:

```
(service) {
    @internal path /internal/* /console /console/*
    respond @internal 404
    reverse_proxy 127.0.0.1:{args[0]}
}
auth.example.com {
    import service 9101
}
social.example.com {
    import service 9102
}
messenger.example.com {
    import service 9103
}
funding.example.com {
    import service 9104
}
wallet.example.com {
    import service 9105
}
ai.example.com {
    import service 9106
}
hakikisha.example.com {
    import service 9107
}
app.example.com {
    root * /var/www/brightforth
    try_files {path} /index.html
    file_server
}
```

Check with `caddy validate --config /etc/caddy/Caddyfile`, then `sudo systemctl reload caddy`. Open ports 80 and 443.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/monitor.svg" width="22" height="22" alt="">&nbsp;4. The web app and calls

Build the web app with your addresses and copy it up:

```bash
cd brightforth-flutter-frontend
flutter build web --release --dart-define-from-file=config/env/production.json
rsync -av build/web/ you@your-server:/var/www/brightforth/
```

Calls need a LiveKit server with TURN, or LiveKit Cloud. See the [LiveKit guide](https://github.com/peacemakerbill/brightforth-messenger-service/blob/main/deploy/livekit/README.md).

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/bug.svg" width="22" height="22" alt="">&nbsp;5. Check, debug and update

```bash
docker ps -a                                  # STATUS should say Up
docker logs --tail=80 auth
docker inspect -f '{{.State.ExitCode}} {{.State.OOMKilled}}' auth
curl -s http://127.0.0.1:9101/health
docker network inspect brightforth -f '{{range .Containers}}{{.Name}} {{end}}'
```

To update one service: `git -C brightforth-auth-service pull`, build it, `docker rm -f auth`, and run it again with the same command. The volume stays.

One service on its own with Compose, from its repository: copy `deploy/env/production.env.example` to `deploy/env/production.env`, fill it in, then `docker compose -f deploy/docker-compose.coolify.yml up -d --build`. It publishes no port, so put a proxy on the same Docker network.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/flask.svg" width="22" height="22" alt="">&nbsp;Without Docker

Java 21 and `./mvnw -DskipTests package` give you `target/brightforth-auth-service-1.0.0.jar`. Run it with `java -jar` from the folder that holds its `.env`, under systemd:

```ini
[Unit]
Description=Brightforth auth
After=network-online.target mongod.service

[Service]
User=brightforth
WorkingDirectory=/opt/brightforth/brightforth-auth-service
ExecStart=/usr/bin/java -jar target/brightforth-auth-service-1.0.0.jar
Restart=on-failure

[Install]
WantedBy=multi-user.target
```

Logs: `journalctl -u brightforth-auth -n 80`.
