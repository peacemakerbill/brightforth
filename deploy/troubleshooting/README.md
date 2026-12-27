<img src="../../docs/assets/banner.svg" width="100%" alt="Brightforth">

# <img src="../../docs/assets/icons/bug.svg" width="28" height="28" alt="">&nbsp;Errors and fixes

![Search by message](https://img.shields.io/badge/Search-by%20message-B3261E?labelColor=101014) ![All setups](https://img.shields.io/badge/Setups-all-4B4B57?labelColor=101014)

<img src="../debug.svg" width="100%" alt="Find what is down, read the log, look the message up, fix and restart">

Find the words from your screen with Ctrl+F. In a long Java error, the useful line is usually the last `Caused by`.

| Where to look | Command |
|---|---|
| Kubernetes | `kubectl -n brightforth logs deploy/NAME --tail=80` |
| Docker | `docker logs --tail=80 NAME` |
| `./dev.sh` | `tail -80 logs/NAME.log` |
| systemd | `journalctl -u NAME -n 80` |
| Coolify, Railway, Render, Fly | The runtime log page, or `fly logs` |
| Browser | F12, then the Console and Network tabs |

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/database.svg" width="22" height="22" alt="">&nbsp;Database

### Connection refused to MongoDB

**You see:** `Timed out while waiting for a server that matches WritableServerSelector` with `Connection refused`

**Why:** MongoDB is stopped, or does not listen on the address in `MONGODB_URI`. In Kubernetes this often follows a reboot, when MongoDB started before Docker's network existed.

**Fix:** `sudo systemctl restart mongod`, then `sudo ss -ltnp | grep 27017` must show the address you use. Add it to `bindIp` in `/etc/mongod.conf` if missing. Then make it [start after Docker](../kubernetes/README.md#2-make-the-database-reachable-from-the-cluster).

### localhost inside a container

**You see:** `Connection refused` to `localhost:27017` or `127.0.0.1:27017` from a container

**Why:** Inside a container, `localhost` is the container.

**Fix:** Use the Docker network address (Kubernetes), a container name, or your managed database's address.

### Not a replica set

**You see:** `Transaction numbers are only allowed on a replica set member or mongos`, or a driver waiting for `WritableServerSelector` with a server that is reachable

**Why:** MongoDB runs as a single server.

**Fix:** Add `replSetName: rs0` under `replication:` in `/etc/mongod.conf`, restart, run `mongosh --eval \"rs.initiate()\"` once.

### Unknown host in the database address

**You see:** `UnknownHostException` naming your database, or `mongo-0.mongo`

**Why:** A typing mistake, or a replica set whose member name only works inside its own network.

**Fix:** Check the address. Add `directConnection=true` when connecting to a one-member replica set from outside.

### Authentication failed

**You see:** `Authentication failed` or `bad auth`

**Why:** Wrong user or password, or the user is defined in another database.

**Fix:** Escape special characters in the password (`@` is `%40`). Add `authSource=admin` if the user was made there.

### Atlas does not answer

**You see:** `Timed out` with Atlas addresses, often with `SSLException`

**Why:** The server's address is not allowed in Atlas.

**Fix:** Atlas, Network Access, add the server's outbound address.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/sliders.svg" width="22" height="22" alt="">&nbsp;A service will not start

### Short internal key

**You see:** `INTERNAL_API_KEY must be at least 32 characters`

**Why:** It is missing or short.

**Fix:** `openssl rand -hex 32`, the same value in every service.

### Bad token keys

**You see:** `JWT_PUBLIC_KEY is not a valid RSA public key` or `JWT_PRIVATE_KEY is not a valid RSA private key`

**Why:** The value is cut off, quoted, on several lines, or the two are swapped.

**Fix:** Make a new pair with the commands in [Deploying](../README.md#settings-every-service-needs). One line each.

### Identity pepper

**You see:** `KYC_HASH_PEPPER must be at least 32 characters`

**Why:** Missing or short.

**Fix:** `openssl rand -hex 32` in the auth settings. Keep the old one in `KYC_HASH_PEPPER_PREVIOUS` if you already have data.

### Hakikisha settings

**You see:** `HAKIKISHA_SHORTCODE is empty`, `HAKIKISHA_PASSWORD must be at least 16 characters` or `must differ`

**Why:** c2b-hakikisha is not fully set up.

**Fix:** Fill the three values. Use `openssl rand -hex 24` for the password. Skip the service if you do not use paybill lookups.

### Port in use

**You see:** `Port 9101 was already in use`, or Docker says `port is already allocated`

**Why:** Another copy is running, often `./dev.sh`.

**Fix:** `./dev.sh stop`, or find it with `sudo ss -ltnp | grep 9101`.

### Storage directory is not writable or AccessDeniedException

**You see:** `Storage directory is not writable`, `Cannot create storage directory` or `AccessDeniedException`

**Why:** The volume belongs to another user. The images run as `65534`.

**Fix:** Docker: `docker run --rm -v VOLUME:/data alpine chown -R 65534:65534 /data`. Fly: `fly ssh console -C \"chown -R 65534:65534 /data\"`. Railway: set `RAILWAY_RUN_UID=0`. Kubernetes with `FILES=computer`: the folder must belong to you.

### Network share

**You see:** `STORAGE_NETWORK_REQUIRE_MOUNT=true but ... ` or `NETWORK storage needs the mount path of the share`

**Why:** `STORAGE_MODE=NETWORK` without the share mounted.

**Fix:** Mount the share first, or use `STORAGE_MODE=LOCAL`.

### The build fails

**You see:** `Could not resolve dependencies`, `did not build` or `no space left on device`

**Why:** No network during the build, or a full disk.

**Fix:** Run the build again and read the lines above `BUILD FAILURE`. Free space with `docker system prune` (it removes unused images and stopped containers).

### Wrong processor type

**You see:** `exec format error`

**Why:** Built on ARM and run on x86, or the other way round.

**Fix:** Build on the server, or `docker build --platform linux/amd64`.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/cloud.svg" width="22" height="22" alt="">&nbsp;Kubernetes and the script

| The script says | Do this |
|---|---|
| `kubectl is not installed` (or docker, flutter, kind, git, mongodump, rsync) | Install that tool |
| `No .env in ...` | Copy `.env.example` to `.env` in that repository and fill it in |
| `.env is not ignored by git` | Add `.env` to that repository's `.gitignore`, and never commit it |
| `Set DOMAIN in settings.local.conf` | `server` and `tunnel` modes need your domain |
| `FILES=computer does not work with MODE=server` | Set `FILES=cluster` |
| `The files folder must be a full path without spaces` | Set `FILES_DIR` to such a path |
| `This cluster cannot see ...` | `kind delete cluster --name brightforth`, then `bash k8s.sh cluster`. This removes a database that lives inside the cluster |
| `The cluster exists already` | Nothing to do; continue with `build` |
| `Could not push ...` | `docker login`, and check `IMAGE_PREFIX` |
| `Put the Cloudflare tunnel token in ...` | Fill `tunnel.env` |
| `Could not read the address of the cluster node` | Check `kubectl get nodes -o wide`; the node must be Ready |
| `Clone the brightforth repository next to this one first` | A service's script needs the `brightforth` repository beside it |
| `Unknown service: ...` | Use auth, social, messenger, funding, wallet, c2b-hakikisha or ai |
| `... did not start` | Read that service's log, then find the message here |
| `LiveKit did not start` | See [calls](#calls) |

### Pod stays Pending

**You see:** `Pending`; `describe` says `Insufficient memory` or `Insufficient cpu`, or an unbound volume claim

**Why:** The cluster is too small, or has no storage class.

**Fix:** Give Docker more memory or add a node. `kubectl get storageclass` must show a default.

### Stuck in ContainerCreating or CreateContainerConfigError

**You see:** `secret not found`, `configmap not found` or `hostPath type check failed`

**Why:** `up` did not finish, or the files folder is missing.

**Fix:** Run `bash k8s.sh up` again. Create the folder, and remake the cluster if it cannot see it.

### ImagePullBackOff or ErrImagePull

**You see:** The cluster tries to download `brightforth/...:local`

**Why:** The image was not loaded into the cluster, or a real cluster cannot reach your registry.

**Fix:** Local: `bash k8s.sh build` again with the cluster as the current context. Server: push with `MODE=server` and add a pull secret for a private registry.

### CrashLoopBackOff

**You see:** Restarts keep counting up

**Why:** The service itself stops.

**Fix:** `kubectl -n brightforth logs -l app=NAME --previous --tail=80` and find the message here. If every service crashes at once, suspect the database. After a fix, `rollout restart` skips the growing wait.

### OOMKilled or exit code 137

**You see:** `OOMKilled` in `describe`, or exit code 137

**Why:** The service reached its memory limit, or the machine ran out.

**Fix:** Raise `resources.limits.memory` in that service's `deploy/kubernetes/*.yaml`, or free memory.

### Rollout timed out

**You see:** `timed out waiting for the condition`

**Why:** A pod did not become healthy in 10 minutes.

**Fix:** `kubectl -n brightforth get pods`, then the five debug steps.

### forward stops or a port is refused

**You see:** `lost connection to pod`, `unable to listen on port`, or the browser cannot connect

**Why:** A pod restarted, or something else uses the port.

**Fix:** Stop `forward` with Ctrl+C and run it again. Run `./dev.sh stop`.

### Certificate is not issued

**You see:** Browser warns about the certificate; `kubectl -n brightforth get certificate` says False

**Why:** DNS does not point at the ingress yet, or the issuer is wrong.

**Fix:** `kubectl -n brightforth describe certificate brightforth-tls`. Check `ISSUER` and port 80.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/monitor.svg" width="22" height="22" alt="">&nbsp;In the app and the browser

### The app cannot reach the server

**You see:** Every screen says it cannot connect; the Network tab shows `localhost` addresses on a live site

**Why:** The web app was built without your addresses.

**Fix:** Set `config/env/production.json` and build the web app again.

### CORS

**You see:** `blocked by CORS policy` in the console

**Why:** The app's address is not allowed.

**Fix:** Set `ALLOWED_ORIGINS` (wallet: `CORS_ALLOWED_ORIGINS`) to the exact address, with `https://` and no trailing slash. Restart.

### Signed in, then 401 everywhere else

**You see:** Sign-in works and other services answer 401

**Why:** `JWT_PUBLIC_KEY` differs from auth's pair.

**Fix:** Copy the same public key to every service and restart.

### Services refuse each other

**You see:** `401`, `403` or `404` on a call to `/internal/...` in a log

**Why:** `INTERNAL_API_KEY` differs, a service address is wrong, or a proxy blocks `/internal`.

**Fix:** Same key everywhere. Internal calls must go by the private address, not through a proxy that blocks `/internal`.

### Pictures are broken

**You see:** Images or covers show as broken; the log says the file is not in storage

**Why:** The files are in another folder or were on a container disk that was replaced.

**Fix:** Check `STORAGE_ROOT`: as a variable it is used exactly as written. Mount a volume there. Files lost with a container come back only from a backup.

### An old screen after an update

**You see:** A change is missing

**Why:** The browser kept the old app.

**Fix:** Ctrl+Shift+R. Check you ran `build` and then `up`.

### Upload is refused

**You see:** `413` or `Request Entity Too Large`

**Why:** A proxy limits the size.

**Fix:** nginx: `client_max_body_size`. Ingress: `proxy-body-size`. The admin screen also has an upload limit.

### Times are hours off

**You see:** Messages show the wrong time

**Why:** The service runs in another time zone.

**Fix:** Set `TIME_ZONE` in `settings.conf`, or `TZ=Africa/Nairobi` on the service.

### No activation email

**You see:** The code never arrives

**Why:** Mail is not set up.

**Fix:** Set `MAIL_HOST`, `MAIL_PORT`, `MAIL_USERNAME`, `MAIL_PASSWORD`. Gmail needs an app password. Read the auth log. Many hosts block port 25; use 587.

### M-Pesa or card results never arrive

**You see:** A payment stays pending

**Why:** The provider cannot reach your callback or webhook.

**Fix:** `PUBLIC_URL` must be a public `https://` address that answers from outside. For local tests use a tunnel.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/link.svg" width="22" height="22" alt="">&nbsp;Calls

### Calls

**You see:** `LiveKit did not start`, `bind: address already in use`, or the call connects with no sound or picture

**Why:** Another LiveKit holds the ports, or media cannot reach it (7881/tcp, 7882/udp, or TURN).

**Fix:** `kubectl -n brightforth logs deploy/livekit --tail=40`. Stop other LiveKit containers (`docker ps`). Open the ports, or use LiveKit Cloud. In local mode calls work only in a browser on the cluster's computer.

### No microphone or camera

**You see:** `NotFoundError: Requested device not found` or permission denied

**Why:** The browser found no device, or was not allowed.

**Fix:** Allow it in the address bar. Check the system sound settings. Browsers only allow devices on `https://` or `localhost`.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/route.svg" width="22" height="22" alt="">&nbsp;Tunnel

### Cloudflare error page

**You see:** `502`, `530` or `1033`

**Why:** The tunnel is down, or the hostname points to the wrong place.

**Fix:** `kubectl -n brightforth logs deploy/cloudflared --tail=30`. Each hostname must point to `http://gateway:8080`.

### 404 from the gateway

**You see:** A blank 404 on every address

**Why:** `DOMAIN` differs from the hostnames in Cloudflare.

**Fix:** Fix `settings.local.conf` and run `bash k8s.sh up`.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/layers.svg" width="22" height="22" alt="">&nbsp;Hosted platforms

### Health check fails but the log looks fine

**You see:** The platform restarts a service that says it started

**Why:** The platform checks another port.

**Fix:** Set `PORT` and the platform's exposed port to the service's port. Path `/health`. Allow a few minutes for a first start.

### 502 or no available server

**You see:** The domain answers 502, 503 or `No available server`

**Why:** The proxy targets the wrong port, or the service is still starting or crashing.

**Fix:** Read the runtime log first, then compare the exposed port with `PORT`.

### Out of memory while building or running

**You see:** The build or service is killed with no Java error

**Why:** The plan is too small.

**Fix:** Give each service at least 512 MB, and 1 GB to be comfortable.

### Env file not found

**You see:** `env file .../production.env not found`

**Why:** Compose reads a file that is not in Git.

**Fix:** Create it on the server, or use the Dockerfile route and set variables in the platform.

### Files disappear after every deploy

**You see:** Uploads work until the next release

**Why:** No volume.

**Fix:** Mount one for auth, social and messenger. See your platform's guide.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/shield.svg" width="22" height="22" alt="">&nbsp;Still stuck

Collect the pod or container status, the first and last error lines of the log, and what you changed last. Remove passwords, keys, codes and people's details before sharing.
