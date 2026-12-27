<img src="../../docs/assets/banner.svg" width="100%" alt="Brightforth">

# <img src="../../docs/assets/icons/rocket.svg" width="28" height="28" alt="">&nbsp;Fly.io

![Config fly.toml](https://img.shields.io/badge/Config-fly.toml-2563EB?labelColor=101014) ![Not yet tried](https://img.shields.io/badge/Status-not%20yet%20tried-4B4B57?labelColor=101014)

<img src="../targets.svg" width="100%" alt="The places Brightforth can run">

Each repository has `deploy/fly.toml`. Deploy in this order: auth, social, messenger, wallet, funding, ai, c2b-hakikisha, then the web app.

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/rocket.svg" width="22" height="22" alt="">&nbsp;For each service

```bash
cd brightforth-auth-service
fly apps create brightforth-auth-service          # pick your own name if taken
fly secrets import < production.env               # your filled-in file, kept out of Git
fly deploy -c deploy/fly.toml
fly status && fly logs
```

Change `app` and `primary_region` in `deploy/fly.toml` to yours. Set `min_machines_running = 1` and `auto_stop_machines = "off"`: a stopped machine drops live chat connections and skips scheduled jobs. Keep one machine per service (`fly scale count 1`).

**Service addresses:** the public `https://APP.fly.dev` address works. For private traffic see [Flycast](https://fly.io/docs/networking/flycast/).

<img src="../../docs/assets/divider.svg" width="100%" alt="">

## <img src="../../docs/assets/icons/folder.svg" width="22" height="22" alt="">&nbsp;Files

For auth, social and messenger add to `deploy/fly.toml`:

```toml
[mounts]
  source = "data"
  destination = "/data"
```

Create the volume in the same region (`fly volumes create data --region jnb --size 10`) and set `STORAGE_ROOT=/data/files`, plus `KYC_KEYRING_FILE=/data/.kyc-keyring` or `CALLS_RECORDINGS_DIR=/data/recordings`. A new volume belongs to root, and the service runs as `65534`, so after the first deploy run:

```bash
fly ssh console -C "chown -R 65534:65534 /data"
fly apps restart
```

Database: Atlas. Web app: any static host. Calls: LiveKit Cloud.
