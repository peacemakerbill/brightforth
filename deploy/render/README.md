<img src="../../docs/assets/banner.svg" width="100%" alt="Brightforth">

# <img src="../../docs/assets/icons/monitor.svg" width="28" height="28" alt="">&nbsp;Render

![Blueprint render.yaml](https://img.shields.io/badge/Blueprint-render.yaml-2563EB?labelColor=101014) ![Not yet tried](https://img.shields.io/badge/Status-not%20yet%20tried-4B4B57?labelColor=101014)

<img src="../targets.svg" width="100%" alt="The places Brightforth can run">

Each repository has `deploy/render.yaml`. Deploy in this order: auth, social, messenger, wallet, funding, ai, c2b-hakikisha, then the web app.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/rocket.svg" width="22" height="22" alt="">&nbsp;For each service

1. New, Blueprint, choose the repository, and set the blueprint path to `deploy/render.yaml`.
2. Enter the values it asks for, then add the rest of `deploy/env/production.env.example` in Environment.
3. Add `PORT` with the service's port. Render otherwise picks its own.
4. Deploy, and watch the logs until `/health` passes.

**Service addresses:** use the internal address shown under Connect for each service, with its port, for example `AUTH_SERVICE_URL=http://brightforth-auth-service-xxxx:9101`. [Free web services cannot receive private network requests](https://render.com/docs/private-network), so use paid instances.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/folder.svg" width="22" height="22" alt="">&nbsp;Files

Render's disk is thrown away on each deploy unless you attach a [persistent disk](https://render.com/docs/disks), which needs a paid service. For auth, social and messenger mount one at `/data` and set `STORAGE_ROOT=/data/files`, plus `KYC_KEYRING_FILE=/data/.kyc-keyring` (auth) or `CALLS_RECORDINGS_DIR=/data/recordings` (messenger).

We have not checked whether the mounted disk is writable by user `65534`. If the log says the folder is not writable, see [Permission denied](../troubleshooting/README.md#storage-directory-is-not-writable-or-accessdeniedexception).

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/monitor.svg" width="22" height="22" alt="">&nbsp;Database, web app and calls

Database: Atlas, with Render's outbound addresses allowed. Web app: a Static Site with the folder `build/web` and a rewrite of `/*` to `/index.html`. Calls: LiveKit Cloud.
