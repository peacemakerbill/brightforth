<img src="../docs/assets/banner.svg" width="100%" alt="Brightforth">

# <img src="../docs/assets/icons/rocket.svg" width="28" height="28" alt="">&nbsp;Deploying Brightforth

![Kubernetes guide](https://img.shields.io/badge/Kubernetes-guide-2563EB?labelColor=101014) ![Docker guide](https://img.shields.io/badge/Docker-guide-2563EB?labelColor=101014) ![Errors and fixes](https://img.shields.io/badge/Errors-and%20fixes-B3261E?labelColor=101014)

<img src="targets.svg" width="100%" alt="The places Brightforth can run">

Start here: pick where it will run, read "What every setup needs", then follow that guide. If something breaks, open [Errors and fixes](troubleshooting/README.md) and search for the words on your screen.

<img src="../docs/assets/divider.svg" width="100%" alt="">

## <img src="../docs/assets/icons/map.svg" width="22" height="22" alt="">&nbsp;Choose a guide

| You want to | Guide | Tried by us |
|---|---|---|
| Write code on your computer | [Running it locally](../README.md) with `./dev.sh` | Yes |
| Test on Kubernetes on your computer | [Kubernetes](kubernetes/README.md) | Yes, on Linux with kind |
| Go live on your own server with a tunnel or a cluster | [Kubernetes](kubernetes/README.md) | No |
| Go live on one server with Docker | [Docker and a single server](docker/README.md) | No |
| Use Coolify | [Coolify](coolify/README.md) | No |
| Use Railway | [Railway](railway/README.md) | No |
| Use Render | [Render](render/README.md) | No |
| Use Fly.io | [Fly.io](fly/README.md) | No |

"No" means the guide is written from the code, the config files and each platform's documentation, and nobody has run it end to end. Rehearse on a staging copy first.

<img src="../docs/assets/divider.svg" width="100%" alt="">

## <img src="../docs/assets/icons/layers.svg" width="22" height="22" alt="">&nbsp;What every setup needs

| Piece | Port | Calls | Keeps files |
|---|---|---|---|
| auth | 9101 | social | Yes: pictures, identity documents |
| social | 9102 | auth | Yes: posts and stories |
| messenger | 9103 | auth | Yes: attachments, statuses, recordings |
| funding | 9104 | auth, wallet | No |
| wallet | 9105 | auth | No |
| ai | 9106 | auth | No |
| c2b-hakikisha | 9107 | auth, wallet | No (only for M-Pesa paybill name lookups) |
| web app | 80 or your web server | all of the above | No |
| MongoDB | 27017 | | Must be a replica set |
| LiveKit | 7880, 7881, 7882 or LiveKit Cloud | | Only needed for calls |

Every service answers `GET /health` without signing in. Use it for health checks.

<img src="../docs/assets/divider.svg" width="100%" alt="">

## <img src="../docs/assets/icons/sliders.svg" width="22" height="22" alt="">&nbsp;Settings every service needs

Each repository has `.env.example` (your computer) and `deploy/env/production.env.example` (a server). A variable set on the platform wins over the same name in a `.env` file. Never commit a filled-in file.

| Variable | Where | Value |
|---|---|---|
| `MONGODB_URI` | all | A replica set. One database per service |
| `JWT_PRIVATE_KEY` | auth only | Signs sign-in tokens |
| `JWT_PUBLIC_KEY` | all seven | The public half of the same pair |
| `INTERNAL_API_KEY` | all seven | The same secret everywhere, at least 32 characters |
| `KYC_HASH_PEPPER` | auth | At least 32 characters |
| `ALLOWED_ORIGINS` | all but wallet | The web app's address, for example `https://app.example.com` |
| `CORS_ALLOWED_ORIGINS` | wallet | The same address |
| `CONSOLE_ENABLED` | all | `false` on a server |
| `AUTH_SERVICE_URL` | social, messenger, funding, wallet, ai, c2b-hakikisha | Where auth is reached |
| `SOCIAL_SERVICE_URL` | auth | Where social is reached |
| `WALLET_SERVICE_URL` | funding, c2b-hakikisha | Where wallet is reached |

Make new secrets for each server. Do not reuse the ones on your laptop.

```bash
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -outform DER -out jwt.der
echo "JWT_PRIVATE_KEY=$(base64 -w0 jwt.der)"
echo "JWT_PUBLIC_KEY=$(openssl rsa -inform DER -in jwt.der -pubout -outform DER 2>/dev/null | base64 -w0)"
echo "INTERNAL_API_KEY=$(openssl rand -hex 32)"
echo "KYC_HASH_PEPPER=$(openssl rand -hex 32)"
shred -u jwt.der
```

<img src="../docs/assets/divider.svg" width="100%" alt="">

## <img src="../docs/assets/icons/database.svg" width="22" height="22" alt="">&nbsp;The database

The services use transactions, so MongoDB must run as a replica set, even with one member. [MongoDB Atlas](https://www.mongodb.com/atlas) is already one: copy its connection string, add the database name, and allow your server's address under Network Access.

```
MONGODB_URI=mongodb+srv://USER:PASSWORD@cluster.example.mongodb.net/brightforth_auth?retryWrites=true&w=majority
```

Database names: `brightforth_auth`, `brightforth_social`, `brightforth_messenger`, `brightforth_funding`, `brightforth_wallet_usd`, `brightforth_ai`, `brightforth_hakikisha`.

On your own server, add this to `/etc/mongod.conf`, restart, then run `mongosh --eval "rs.initiate()"` once:

```yaml
replication:
  replSetName: rs0
```

Add `?replicaSet=rs0&directConnection=true` to the address. Turn on authentication for any database that others can reach.

<img src="../docs/assets/divider.svg" width="100%" alt="">

## <img src="../docs/assets/icons/folder.svg" width="22" height="22" alt="">&nbsp;Uploaded files

A container's own disk is thrown away on every redeploy. auth, social and messenger need a volume.

`STORAGE_ROOT` is the folder a service writes to. When you set it as an environment variable it is used exactly as written, so give each service its own volume or its own folder, for example `/data/files/auth`. The images run as user `65534`, so that user must be able to write there.

Back up the database, the three file volumes and the `.kyc-keyring` file together.

<img src="../docs/assets/divider.svg" width="100%" alt="">

## <img src="../docs/assets/icons/monitor.svg" width="22" height="22" alt="">&nbsp;The web app

The addresses are built into the web app, so build it again when they change. Put yours in `brightforth-flutter-frontend/config/env/production.json`, then:

```bash
cd brightforth-flutter-frontend
flutter build web --release --dart-define-from-file=config/env/production.json
```

`build/web` is a static site. Any web server can serve it, with unknown paths answered by `index.html`.

<img src="../docs/assets/divider.svg" width="100%" alt="">

## <img src="../docs/assets/icons/shield.svg" width="22" height="22" alt="">&nbsp;Before you invite anyone

1. `https://auth.example.com/health` answers, and so does each other service.
2. `https://auth.example.com/internal/revocations` answers 404 on setups with their own proxy.
3. `CONSOLE_ENABLED=false`, `SWAGGER_ENABLED=false`, `MAIL_LOG_CODES=false`.
4. Mail works, so people get activation codes.
5. You have restored a backup once.
6. Live payment keys only on the live server.
7. Taking money from the public has licensing and data protection duties that no guide can cover.
