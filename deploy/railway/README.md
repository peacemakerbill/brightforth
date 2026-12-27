<img src="../../docs/assets/banner.svg" width="100%" alt="Brightforth">

# <img src="../../docs/assets/icons/route.svg" width="28" height="28" alt="">&nbsp;Railway

![Config railway.json](https://img.shields.io/badge/Config-railway.json-2563EB?labelColor=101014) ![Not yet tried](https://img.shields.io/badge/Status-not%20yet%20tried-4B4B57?labelColor=101014)

<img src="../targets.svg" width="100%" alt="The places Brightforth can run">

One Railway project, one service per repository. Deploy in this order: auth, social, messenger, wallet, funding, ai, c2b-hakikisha, then the web app.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/rocket.svg" width="22" height="22" alt="">&nbsp;For each service

1. New service from the GitHub repository.
2. In Settings, set the config file path to `deploy/railway.json`. It builds the Dockerfile and checks `/health`.
3. Name the service `auth`, `social`, `messenger`, `funding`, `wallet`, `ai` or `c2b-hakikisha`.
4. In Variables, open the raw editor and paste your values.
5. In Settings, Networking, make a public domain that targets the service's port.
6. Deploy and read the build and deploy logs.

| Variable | Value |
|---|---|
| Everything in `deploy/env/production.env.example` | Your values |
| `PORT` | The service's port, so other services know where to call |
| `AUTH_SERVICE_URL` and the other service addresses | See below |

**Service addresses** use the [private network](https://docs.railway.com/private-networking), with the fixed port:

```
AUTH_SERVICE_URL=http://auth.railway.internal:9101
SOCIAL_SERVICE_URL=http://social.railway.internal:9102
WALLET_SERVICE_URL=http://wallet.railway.internal:9105
```

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/folder.svg" width="22" height="22" alt="">&nbsp;Files

For auth, social and messenger add a [volume](https://docs.railway.com/volumes) mounted at `/data`, and set:

```
STORAGE_ROOT=/data/files
RAILWAY_RUN_UID=0
KYC_KEYRING_FILE=/data/.kyc-keyring      # auth
CALLS_RECORDINGS_DIR=/data/recordings    # messenger
```

Railway mounts volumes as root, and `RAILWAY_RUN_UID=0` lets this non-root image write there. It also means the service runs as root.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/monitor.svg" width="22" height="22" alt="">&nbsp;Database, web app and calls

Database: Atlas. The web app: any static host, or a small Caddy service in the same project. Calls: LiveKit Cloud, because Railway is not suited to the media ports LiveKit needs.

Public addresses also go into `ALLOWED_ORIGINS`, `AUTH_PUBLIC_URL`, `STORAGE_PUBLIC_BASE_URL` (messenger) and `PUBLIC_URL` (wallet).

Problems: [Errors and fixes](../troubleshooting/README.md#hosted-platforms).
