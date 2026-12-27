<img src="../../docs/assets/banner.svg" width="100%" alt="Brightforth">

# <img src="../../docs/assets/icons/cloud.svg" width="28" height="28" alt="">&nbsp;Brightforth on Kubernetes

![Kubernetes 1.28 or newer](https://img.shields.io/badge/Kubernetes-1.28%2B-2563EB?labelColor=101014) ![Kustomize built in](https://img.shields.io/badge/Kustomize-built%20in-4B4B57?labelColor=101014) ![Secrets from .env](https://img.shields.io/badge/Secrets-from%20.env-1F7A4D?labelColor=101014) ![Services 7](https://img.shields.io/badge/Services-7-4B4B57?labelColor=101014)

<img src="flow.svg" width="100%" alt="Your .env files become cluster secrets, the seven services start, and you open the app">

One script builds the images, turns each service's `.env` into a cluster secret and starts everything. No secret is written to a new file or shown on screen.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/bolt.svg" width="22" height="22" alt="">&nbsp;Try it on your computer

You need Docker, Flutter, `kubectl` and a local cluster: [kind](https://kind.sigs.k8s.io), [k3d](https://k3d.io), minikube or the one in Docker Desktop. Give it 8 GB of memory. Each service needs its `.env` filled in, as for `./dev.sh`.

```bash
cd ~/MyProjects/brightforth/brightforth
./dev.sh stop                              # the same ports are used
bash deploy/kubernetes/k8s.sh cluster      # once; makes a kind cluster
bash deploy/kubernetes/k8s.sh build
bash deploy/kubernetes/k8s.sh up
bash deploy/kubernetes/k8s.sh forward      # leave it running
```

The app is at `http://localhost:2000` and the consoles at `http://localhost:9101/console/` to `9106`, and `9110`.

With `MONGO=cluster` the database starts empty. With `FILES=computer` uploaded files stay in your own folder, shared with `./dev.sh`; this needs the cluster made by `k8s.sh cluster`. Calls work in the browser on the computer that runs the cluster (Linux): signalling goes through `forward`, and audio and video go straight to the cluster node. Other devices need `MODE=server` or LiveKit Cloud.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/rocket.svg" width="22" height="22" alt="">&nbsp;Put it on a real cluster

1. Install [ingress-nginx](https://kubernetes.github.io/ingress-nginx/deploy/) and [cert-manager](https://cert-manager.io/docs/installation/), and create a `ClusterIssuer`.
2. Point `app`, `auth`, `social`, `messenger`, `funding`, `wallet`, `ai`, `hakikisha` and `calls` under your domain at the ingress. Calls also need `calls` to reach the node running LiveKit, with 7881/tcp and 7882/udp open.
3. In [settings.conf](settings.conf) set `MODE=server`, `DOMAIN`, `ISSUER`, `IMAGE_PREFIX` (your registry) and `TAG`.
4. Use production values in each `.env`: live payment keys, mail, and `MPESA_CERT_PATH=certs/ProductionCertificate.cer`. Leave M-Pesa callback URLs built from `${PUBLIC_URL}`, which becomes `https://wallet.your-domain`.
5. Run `docker login`, then `bash k8s.sh build` and `bash k8s.sh up`.

For real money, use a managed database: set `MONGO=env` and put its address in each service's `MONGODB_URI`.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/cloud.svg" width="22" height="22" alt="">&nbsp;Public from your own server with a Cloudflare Tunnel

No public IP or open router ports are needed. Your domain must be in Cloudflare.

1. In the Cloudflare dashboard open Zero Trust, Networks, Tunnels. Create a tunnel and copy its token.
2. In that tunnel add a public hostname for each of `app`, `auth`, `social`, `messenger`, `funding`, `wallet`, `ai` and `hakikisha`. Every one points to `http://gateway:8080`.
3. On the server, in `deploy/kubernetes`: copy `tunnel.env.example` to `tunnel.env` and paste the token. Create `settings.local.conf` with `MODE=tunnel` and `DOMAIN=your-domain`.
4. Use production values in each `.env`. For calls set the LiveKit Cloud values in the messenger `.env` (see its `.env.example`).
5. Run `bash k8s.sh cluster`, `bash k8s.sh build`, then `bash k8s.sh up`.

| Limit | How it is handled |
|---|---|
| Requests over 100 MB are refused on Free and Pro | The app sends files over 50 MB in 8 MB pieces |
| Calls cannot pass through the tunnel | Use LiveKit Cloud |
| LiveKit Cloud cannot write to your disk | Set the `CALLS_RECORDINGS_S3_*` values in the messenger `.env` |
| Power or internet cuts | The cluster restarts by itself. Use a UPS, and keep backups off the server |
| A request must answer within about 2 minutes | Video edits and compression run in the background |

**After a restart**, MongoDB on the server must start after Docker when it listens on the cluster address:

```bash
sudo mkdir -p /etc/systemd/system/mongod.service.d
printf '[Unit]\nAfter=docker.service\nWants=docker.service\n[Service]\nRestart=on-failure\nRestartSec=5\n' | sudo tee /etc/systemd/system/mongod.service.d/docker.conf
sudo systemctl daemon-reload
sudo systemctl enable docker mongod
```

**Back up** with `bash k8s.sh backup`. It saves the database and the uploaded files, keeps 14 days and, when `BACKUP_COPY_TO` is set, copies them to another machine. Set that up with an SSH key so it can run unattended. To run it every night, add this with `crontab -e`:

```
30 2 * * * PATH=/usr/local/bin:/usr/bin:/bin bash $HOME/MyProjects/brightforth/brightforth/deploy/kubernetes/k8s.sh backup >> $HOME/brightforth-backup.log 2>&1
```

A backup holds people's documents, so keep it somewhere private. Keep your `.env` files safe separately; they are not in it.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/sliders.svg" width="22" height="22" alt="">&nbsp;Commands

| Command | What it does |
|---|---|
| `bash k8s.sh cluster` | Makes a local kind cluster that can see your files |
| `bash k8s.sh build` | Builds every image and loads or pushes it |
| `bash k8s.sh up` | Sets secrets, applies everything, restarts and waits |
| `bash k8s.sh forward` | Opens the app and consoles on your computer |
| `bash k8s.sh status` | Lists pods, services and the ingress |
| `bash k8s.sh logs auth` | Follows one service's log |
| `bash k8s.sh render` | Prints the service manifests |
| `bash k8s.sh down` | Stops everything and keeps the database, files and secrets |

`build`, `up` and `render` also take a service name, such as `bash k8s.sh up auth`. Each service's manifests are in its own repository under `deploy/kubernetes`, with a script that does the same from there. This folder holds what they share: the database, the ingress, LiveKit, the web app and the settings.

Changed a `.env`? Run `up` again. Changed code? Run `build`, then `up`.

## <img src="../../docs/assets/icons/shield.svg" width="22" height="22" alt="">&nbsp;Good to know

- Each service runs as one copy, because uploads, live connections and scheduled jobs live inside it. Do not raise `replicas`.
- With `FILES=cluster`, uploaded files are kept on a volume per service, and files already on your computer are not copied in. Real servers use this.
- Back up the database volume and the `auth-files` volume, which holds the identity check keyring.
- Cluster secrets are only encoded, not encrypted, unless your cluster turns on [encryption at rest](https://kubernetes.io/docs/tasks/administer-cluster/encrypt-data/).
- In server mode the consoles are off and `/internal` paths are closed to the outside.
