<img src="../../docs/assets/banner.svg" width="100%" alt="Brightforth">

# <img src="../../docs/assets/icons/cloud.svg" width="28" height="28" alt="">&nbsp;Brightforth on Kubernetes

![Kubernetes 1.28 or newer](https://img.shields.io/badge/Kubernetes-1.28%2B-2563EB?labelColor=101014) ![Kustomize built in](https://img.shields.io/badge/Kustomize-built%20in-4B4B57?labelColor=101014) ![Secrets from .env](https://img.shields.io/badge/Secrets-from%20.env-1F7A4D?labelColor=101014) ![Services 7](https://img.shields.io/badge/Services-7-4B4B57?labelColor=101014)

<img src="flow.svg" width="100%" alt="Your .env files become cluster secrets, the seven services start, and you open the app">

One script builds the images, turns each service's `.env` into a cluster secret and starts everything. No secret is written to a new file or shown on screen.

Contents: [Test on your computer](#test-on-your-computer), [Settings](#settings), [Check that it works](#check-that-it-works), [Debug in five steps](#debug-in-five-steps), [A real cluster](#go-live-on-a-real-cluster), [Your own server with a tunnel](#go-live-from-your-own-server-with-a-tunnel), [Updating](#updating-and-going-back), [Backups](#backups), [Commands](#commands), [Errors and fixes](../troubleshooting/README.md).

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/bolt.svg" width="22" height="22" alt="">&nbsp;Test on your computer

#### 1. Install

| Tool | Check it |
|---|---|
| [Docker](https://docs.docker.com/engine/install/) | `docker run --rm hello-world` |
| [kubectl](https://kubernetes.io/docs/tasks/tools/) | `kubectl version --client` |
| [kind](https://kind.sigs.k8s.io/docs/user/quick-start/) (or k3d, minikube, Docker Desktop) | `kind version` |
| Flutter | `flutter doctor` |
| Git | `git --version` |

Give the machine 8 GB of memory or more. Clone all the repositories side by side and fill in each service's `.env`, as for `./dev.sh`. Each `.env` must be ignored by Git, or the script stops.

#### 2. Make the database reachable from the cluster

With `MONGO=cluster` in [settings.conf](settings.conf) the script runs MongoDB for you, empty, and you can skip this step.

With `MONGO=env` (the current setting) the pods use `MONGODB_URI` from each `.env`. `localhost` inside a pod is the pod itself, so use the address of the Docker network. Make the cluster first (step 3), then:

```bash
docker network inspect kind -f '{{range .IPAM.Config}}{{.Gateway}} {{end}}'     # for example 172.23.0.1
grep -A3 '^net:' /etc/mongod.conf
```

Add that address to `bindIp`, so it reads for example `bindIp: 127.0.0.1,172.23.0.1`, restart with `sudo systemctl restart mongod`, and write it in each `.env`:

```
MONGODB_URI=mongodb://172.23.0.1:27017/brightforth_auth?replicaSet=rs0&directConnection=true
```

So that a reboot does not break it, make MongoDB start after Docker:

```bash
sudo mkdir -p /etc/systemd/system/mongod.service.d
printf '[Unit]\nAfter=docker.service\nWants=docker.service\n[Service]\nRestart=on-failure\nRestartSec=5\n' | sudo tee /etc/systemd/system/mongod.service.d/after-docker.conf
sudo systemctl daemon-reload
sudo systemctl enable docker mongod
```

#### 3. Start

```bash
cd ~/MyProjects/brightforth/brightforth
./dev.sh stop                              # the same ports are used
bash deploy/kubernetes/k8s.sh cluster      # once
bash deploy/kubernetes/k8s.sh build        # several minutes the first time
bash deploy/kubernetes/k8s.sh up           # waits until each service is healthy
bash deploy/kubernetes/k8s.sh forward      # leave it running
```

The app is at `http://localhost:2000`, the consoles at `http://localhost:9101/console/` to `9106`, and `9110`. After a new build, refresh the browser with Ctrl+Shift+R.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/sliders.svg" width="22" height="22" alt="">&nbsp;Settings

Edit [settings.conf](settings.conf), or put your own values in `settings.local.conf`, which Git ignores.

| Setting | Values | Meaning |
|---|---|---|
| `MODE` | `local`, `server`, `tunnel` | Where it is reached from |
| `MONGO` | `env`, `cluster` | Your database, or one inside the cluster |
| `FILES` | `computer`, `cluster` | Your own folder, or volumes in the cluster |
| `FILES_DIR` | full path without spaces | Used with `FILES=computer`; empty takes `STORAGE_ROOT` from the social `.env` |
| `DOMAIN`, `ISSUER` | your domain, cert-manager issuer | For `server` and `tunnel` |
| `IMAGE_PREFIX`, `TAG` | registry and version | Where images go |
| `LIVEKIT` | `yes`, `no` | Run a call server |
| `TIME_ZONE` | for example `Africa/Nairobi` | Empty uses this computer's |

`FILES=computer` needs a cluster made by `k8s.sh cluster`, because a kind cluster can only see folders named when it is created.

Calls: in `local` mode they work in the browser on the computer that runs the cluster (Linux). Other devices need `MODE=server` or LiveKit Cloud. The messenger `.env` needs `LIVEKIT_API_KEY` and `LIVEKIT_API_SECRET`.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/target.svg" width="22" height="22" alt="">&nbsp;Check that it works

```bash
kubectl -n brightforth get pods                       # every line 1/1 Running
for p in 9101 9102 9103 9104 9105 9106 9110; do printf '%s ' $p; curl -s -m 5 http://localhost:$p/health; echo; done
curl -sI http://localhost:2000 | head -1
```

The second and third commands need `forward` running. Then, in the app: sign in, post a picture, refresh and see it, send a message, and place a call.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/bug.svg" width="22" height="22" alt="">&nbsp;Debug in five steps

<img src="../debug.svg" width="100%" alt="Find what is down, read the log, look the message up, fix and restart">

```bash
# 1. Which pod is unhealthy?
kubectl -n brightforth get pods
# 2. Why did Kubernetes reject or restart it? Read "Events" at the bottom.
kubectl -n brightforth describe pod -l app=auth | tail -25
# 3. What did the service say? Read from the first "ERROR" or the last "Caused by".
kubectl -n brightforth logs deploy/auth --tail=80
kubectl -n brightforth logs -l app=auth --previous --tail=80
# 4. Everything that happened lately
kubectl -n brightforth get events --sort-by=.lastTimestamp | tail -20
# 5. Fix, then restart and watch
kubectl -n brightforth rollout restart deployment auth
kubectl -n brightforth rollout status deployment auth --timeout=300s
```

| Pod status | Meaning | Go to |
|---|---|---|
| `Pending` | No room, or a volume is not ready | [Pending](../troubleshooting/README.md#pod-stays-pending) |
| `ContainerCreating` for minutes | A secret or folder is missing | [Stuck creating](../troubleshooting/README.md#stuck-in-containercreating-or-createcontainerconfigerror) |
| `ImagePullBackOff`, `ErrImagePull` | The cluster has no copy of the image | [Images](../troubleshooting/README.md#imagepullbackoff-or-errimagepull) |
| `CrashLoopBackOff`, `Error` | The service starts and stops | [Crashing](../troubleshooting/README.md#crashloopbackoff) |
| `OOMKilled` | Out of memory | [Memory](../troubleshooting/README.md#oomkilled-or-exit-code-137) |
| `Running` but `0/1` | Started, not healthy yet | Wait, then read the log |

Is the database reachable from inside the cluster?

```bash
kubectl -n brightforth run nettest --rm -i --restart=Never --image=busybox:1.36 -- sh -c 'nc -w 3 172.23.0.1 27017 </dev/null && echo open || echo closed'
```

Which settings did the script add for one service? `kubectl -n brightforth get configmap auth-urls -o yaml`. Do not print or share secrets (`get secret -o yaml` shows your whole `.env`), and read a log before you share it.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/rocket.svg" width="22" height="22" alt="">&nbsp;Go live on a real cluster

1. Have a cluster, a registry you can push to and a managed database.
2. Install [ingress-nginx](https://kubernetes.github.io/ingress-nginx/deploy/) and [cert-manager](https://cert-manager.io/docs/installation/), and create a `ClusterIssuer` named as in `ISSUER`.
3. Point `app`, `auth`, `social`, `messenger`, `funding`, `wallet`, `ai`, `hakikisha` and `calls` under your domain at the ingress. Calls also need `calls` to reach the node running LiveKit, with 7881/tcp and 7882/udp open.
4. In `settings.local.conf` set `MODE=server`, `MONGO=env`, `FILES=cluster`, `DOMAIN`, `ISSUER`, `IMAGE_PREFIX` and a new `TAG` for each release.
5. Put production values in each `.env` (see [Settings every service needs](../README.md#settings-every-service-needs)): live payment keys, mail, and `MPESA_CERT_PATH=certs/ProductionCertificate.cer`. M-Pesa callbacks built from `${PUBLIC_URL}` become `https://wallet.your-domain`.
6. Run `docker login`, then `bash k8s.sh build` and `bash k8s.sh up`.
7. Check: `kubectl -n brightforth get ingress,certificate` and `curl https://auth.your-domain/health`.

In server mode the script turns the consoles off, limits origins to `https://app.your-domain` and closes `/internal` paths from outside. A private registry also needs an [image pull secret](https://kubernetes.io/docs/tasks/configure-pod-container/pull-image-private-registry/), which the script does not create.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/route.svg" width="22" height="22" alt="">&nbsp;Go live from your own server with a tunnel

No public address or open router ports are needed. Your domain must be in Cloudflare.

1. In Cloudflare open Zero Trust, Networks, Tunnels. Create a tunnel and copy its token.
2. Add a public hostname for each of `app`, `auth`, `social`, `messenger`, `funding`, `wallet`, `ai` and `hakikisha`, every one pointing to `http://gateway:8080`.
3. In `deploy/kubernetes` copy `tunnel.env.example` to `tunnel.env` and paste the token. In `settings.local.conf` set `MODE=tunnel` and `DOMAIN=your-domain`.
4. Use production values in each `.env`. For calls, set the LiveKit Cloud values in the messenger `.env`.
5. Run `bash k8s.sh cluster`, `bash k8s.sh build`, `bash k8s.sh up`.
6. Check: `kubectl -n brightforth logs deploy/cloudflared --tail=20` shows registered connections.
7. So a power cut does not stop it, make MongoDB [start after Docker](#2-make-the-database-reachable-from-the-cluster), use a UPS and keep backups off the server.

| Limit | How it is handled |
|---|---|
| Requests over 100 MB are refused on Free and Pro | The app sends files over 50 MB in 8 MB pieces |
| Calls cannot pass through the tunnel | Use LiveKit Cloud |
| LiveKit Cloud cannot write to your disk | Set the `CALLS_RECORDINGS_S3_*` values in the messenger `.env` |
| A request must answer within about 2 minutes | Video edits and compression run in the background |

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/link.svg" width="22" height="22" alt="">&nbsp;Updating and going back

| You changed | Run |
|---|---|
| A `.env` | `bash k8s.sh up` |
| Code | `bash k8s.sh build`, then `bash k8s.sh up` |
| One service | `bash k8s.sh build auth`, then `bash k8s.sh up auth` |
| The web app only | `bash k8s.sh build`, then `bash k8s.sh up` |

To go back on a real cluster, set `TAG` to the earlier release and run `up`. With the local tag `:local` there is no earlier image: check out the earlier commit and build again. The kind cluster starts again by itself after a reboot.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/database.svg" width="22" height="22" alt="">&nbsp;Backups

`bash k8s.sh backup` saves the database and the uploaded files, keeps 14 days and, when `BACKUP_COPY_TO` is set, copies them to another machine. Set that up with an SSH key. To run it nightly, add with `crontab -e`:

```
30 2 * * * PATH=/usr/local/bin:/usr/bin:/bin bash $HOME/MyProjects/brightforth/brightforth/deploy/kubernetes/k8s.sh backup >> $HOME/brightforth-backup.log 2>&1
```

To restore the database: `mongorestore --archive=brightforth-db-DATE.gz --gzip --uri="mongodb://localhost:27017/?directConnection=true"`. To restore files, unpack the `.tar.gz` back into the files folder. A backup holds people's documents, so keep it private. Your `.env` files are not in it.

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
| `bash k8s.sh backup` | Saves the database and files |
| `bash k8s.sh down` | Stops everything and keeps the database, files and secrets |

`build`, `up` and `render` also take a service name. Each service's manifests are in its own repository under `deploy/kubernetes`.

Each service runs as one copy, because uploads, live connections and scheduled jobs live inside it. Do not raise `replicas`. Cluster secrets are only encoded unless your cluster turns on [encryption at rest](https://kubernetes.io/docs/tasks/administer-cluster/encrypt-data/).
