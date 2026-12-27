<img src="../../docs/assets/banner.svg" width="100%" alt="Brightforth">

# <img src="../../docs/assets/icons/cloud.svg" width="28" height="28" alt="">&nbsp;Coolify

![Build strategy Dockerfile](https://img.shields.io/badge/Build-Dockerfile-2563EB?labelColor=101014) ![Not yet tried](https://img.shields.io/badge/Status-not%20yet%20tried-4B4B57?labelColor=101014)

<img src="../targets.svg" width="100%" alt="The places Brightforth can run">

Each service is its own repository, so each becomes its own Coolify application. See Coolify's [Dockerfile guide](https://coolify.io/docs/applications/builds/dockerfile). Deploy in this order: auth, social, messenger, wallet, funding, ai, c2b-hakikisha, then the web app.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/rocket.svg" width="22" height="22" alt="">&nbsp;For each service

1. New resource, then your Git repository. Choose the **Dockerfile** build strategy.
2. Base Directory `/`, Dockerfile Location `/Dockerfile`.
3. **Ports Exposes**: the service's port, for example `9101`.
4. **Environment Variables**: the table below.
5. **Domains**: for example `https://auth.example.com`, with DNS pointing at the server.
6. **Health check**: path `/health` on the same port. The image has no `curl`, so if Coolify's check fails on a healthy service, turn it off.
7. auth, social and messenger only: **Persistent Storage**, add a Volume Mount with destination `/data`.
8. Deploy, then read the deployment log and the runtime log.

| Variable | Value |
|---|---|
| Everything in `deploy/env/production.env.example` | Your values |
| `PORT` | The service's port, so other services know where to call |
| `AUTH_SERVICE_URL` and the other service addresses | See below |
| auth, social, messenger | `STORAGE_ROOT=/data/files` |
| auth | `KYC_KEYRING_FILE=/data/.kyc-keyring` |
| messenger | `CALLS_RECORDINGS_DIR=/data/recordings` |

**Service addresses.** If your Coolify version offers Network Aliases for an application, name them `auth`, `social` and `wallet` and use `http://auth:9101`. Otherwise use the public `https://` addresses; the `/internal` paths then answer from outside too and are protected only by `INTERNAL_API_KEY`, so make it long and random. All applications must be on the same server.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/database.svg" width="22" height="22" alt="">&nbsp;Database, web app and calls

Use Atlas, or a MongoDB resource that you have made into a replica set. A plain single MongoDB is not one.

The web app: build it on your computer and serve `build/web` as a static site. Calls: LiveKit Cloud is the simplest.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/layers.svg" width="22" height="22" alt="">&nbsp;The Compose file instead

Each repository has `deploy/docker-compose.coolify.yml`. To use it, set Base Directory to `/deploy` and Docker Compose Location to `/docker-compose.coolify.yml`. It reads `env/production.env`, which is not in Git, so the deployment fails unless that file exists on the server. The Dockerfile route above avoids this.

Problems: [Errors and fixes](../troubleshooting/README.md#hosted-platforms).
