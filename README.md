<img src="docs/assets/banner.svg" width="100%" alt="Brightforth">

# <img src="docs/assets/icons/target.svg" width="28" height="28" alt="">&nbsp;Brightforth

![Java 21](https://img.shields.io/badge/Java-21-FF5A36?labelColor=101014) ![Spring Boot 4.2](https://img.shields.io/badge/Spring%20Boot-4.2-1F7A4D?labelColor=101014) ![MongoDB database](https://img.shields.io/badge/MongoDB-database-1F7A4D?labelColor=101014) ![Flutter client](https://img.shields.io/badge/Flutter-client-2563EB?labelColor=101014) ![LiveKit calls](https://img.shields.io/badge/LiveKit-calls-4B4B57?labelColor=101014) ![Services 7](https://img.shields.io/badge/Services-7-4B4B57?labelColor=101014)

Brightforth is a funding platform for two situations: someone has a project and no capital, or someone has a debt they cannot clear. Members verify their identity and publish a campaign, sponsors contribute, and the money is held and then released one milestone at a time as evidence comes in. Debt campaigns pay the creditor, not the applicant.

Around that are the things a community needs: profiles and a feed, chat, and voice and video calls.

This repository is the place to start. It has the local tooling and the guides for running and deploying the whole platform.

## <img src="docs/assets/icons/bolt.svg" width="22" height="22" alt="">&nbsp;Contents

- [How it works](#how-it-works)
- [A campaign from start to finish](#a-campaign-from-start-to-finish)
- [Architecture](#architecture)
- [Running it locally](#running-it-locally)
- [Deploying to a server](#deploying-to-a-server)
- [Trying the API](#trying-the-api)
- [Day-to-day commands](#day-to-day-commands)

## <img src="docs/assets/icons/map.svg" width="22" height="22" alt="">&nbsp;How it works

<img src="docs/assets/flow.svg" width="100%" alt="Verify, publish, raise, hold, release">

<img src="docs/assets/divider.svg" width="100%" alt="">

## <img src="docs/assets/icons/bolt.svg" width="22" height="22" alt="">&nbsp;A campaign from start to finish

<img src="docs/assets/seq-journey.svg" width="100%" alt="Sequence: a campaign from sign-up to payout">

1. A person registers, activates the account and uploads identity documents. Staff verify them.
2. They deposit money into their wallet with M-Pesa, a card, PayPal or crypto.
3. They create a campaign (a project to fund, or a debt to clear), split into milestones. Staff approve it and it goes live.
4. Supporters contribute. Each contribution carries an `Idempotency-Key`, so a retry never charges twice. The money moves into escrow.
5. The owner submits evidence for a milestone. Staff review it and release it, and the wallet pays the owner or the creditor.

### Who owns what

| Service | Port | Owns | Never does |
|---|---|---|---|
| [Auth](https://github.com/peacemakerbill/brightforth-auth-service) | 9101 | Accounts, sessions, KYC, roles, the JWT private key | Move money |
| [Social](https://github.com/peacemakerbill/brightforth-social-service) | 9102 | Profiles, posts, follows, reviews, reports | Store accounts |
| [Messenger](https://github.com/peacemakerbill/brightforth-messenger-service) | 9103 | Chats, groups, statuses, calls | Carry call media |
| [Funding](https://github.com/peacemakerbill/brightforth-funding-service) | 9104 | Campaigns, contributions, milestones | Hold money |
| [Wallet](https://github.com/peacemakerbill/brightforth-wallet-service) | 9105 | Wallets, providers, the escrow ledger | Decide who may be paid |
| [AI](https://github.com/peacemakerbill/brightforth-ai-service) | 9106 | Nothing, it is stateless | Make decisions |
| [C2B Hakikisha](https://github.com/peacemakerbill/brightforth-c2b-hakikisha-service) | 9110 | A copy of the wallet accounts that can take paybill money | Move money |

Every service checks tokens with the public key and the `/internal/revocations` list from the auth service. Money moves only inside the wallet, and the funding service asks it to.

## <img src="docs/assets/icons/layers.svg" width="22" height="22" alt="">&nbsp;Architecture

<img src="docs/assets/platform.svg" width="100%" alt="A Flutter app talking to the services, backed by MongoDB, LiveKit and M-Pesa">

Six Spring Boot services (Java 21, Spring Boot 4.2), a small seventh one for paybill name lookups, and a Flutter client. Each service owns its database and can be built and deployed on its own.

| Service | Port | Responsible for | Depends on |
|---|---|---|---|
| [Auth](https://github.com/peacemakerbill/brightforth-auth-service) | 9101 | Accounts, sign-in, KYC, roles | MongoDB |
| [Social](https://github.com/peacemakerbill/brightforth-social-service) | 9102 | Profiles, feed, follows, reviews | MongoDB |
| [Messenger](https://github.com/peacemakerbill/brightforth-messenger-service) | 9103 | Chat, groups, statuses, calls | MongoDB, Auth, LiveKit for calls, Redis if scaled out |
| [Funding](https://github.com/peacemakerbill/brightforth-funding-service) | 9104 | Campaigns and milestones | MongoDB, Auth, Wallet |
| [Wallet](https://github.com/peacemakerbill/brightforth-wallet-service) | 9105 | Ledger, STK and paybill deposits, payouts, withdrawals | MongoDB, Auth, M-Pesa Daraja |
| [AI](https://github.com/peacemakerbill/brightforth-ai-service) | 9106 | Writing help, translation, scam screening | A model provider |
| [C2B Hakikisha](https://github.com/peacemakerbill/brightforth-c2b-hakikisha-service) | 9110 | Answers Safaricom's name lookup before a customer pays the paybill | MongoDB, Wallet |
| [App](https://github.com/peacemakerbill/brightforth-flutter-frontend) | 2000 | Web, mobile and desktop client | The six services |

Two secrets tie the services together:

- **The JWT key pair.** Auth signs tokens with the private key. All six verify them with the public key.
- **`INTERNAL_API_KEY`.** Authenticates calls from one service to another. Same value everywhere.

## <img src="docs/assets/icons/rocket.svg" width="22" height="22" alt="">&nbsp;Running it locally

These steps are for Linux or macOS. Allow about fifteen minutes the first time, most of it downloads.

### 1. Requirements

- JDK 21
- Docker
- Flutter stable 3.47 or newer
- Git, `openssl`, `curl`

### 2. Clone everything side by side

The scripts expect the repositories to be siblings.

```bash
mkdir brightforth-dev && cd brightforth-dev
for r in brightforth brightforth-{auth,social,messenger,funding,wallet,c2b-hakikisha,ai}-service brightforth-flutter-frontend; do
  git clone https://github.com/peacemakerbill/$r.git
done
```

### 3. Start MongoDB

Brightforth needs MongoDB running as a replica set (a single node is fine). If you do not have one, Docker is the quickest way:

```bash
docker run -d --name brightforth-mongo -p 27017:27017 -v brightforth-mongo:/data/db mongo:8 --replSet rs0
sleep 5
docker exec brightforth-mongo mongosh --quiet --eval 'rs.initiate()'
```

If you already run `mongod` yourself, add `replication: { replSetName: rs0 }` to `/etc/mongod.conf`, restart it and run `mongosh --eval 'rs.initiate()'` once.

### 4. Generate the keys

```bash
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out jwt.pem

echo "JWT_PRIVATE_KEY=$(openssl pkcs8 -topk8 -nocrypt -in jwt.pem -outform DER | base64 | tr -d '\n')"
echo "JWT_PUBLIC_KEY=$(openssl pkey -in jwt.pem -pubout -outform DER | base64 | tr -d '\n')"
echo "INTERNAL_API_KEY=$(openssl rand -hex 32)"
```

Keep the three lines of output for the next step.

### 5. Create the `.env` files

```bash
for s in auth social messenger funding wallet c2b-hakikisha ai; do
  cp -n brightforth-$s-service/.env.example brightforth-$s-service/.env
done
cp -n brightforth/.env.example brightforth/.env
```

Then edit them:

| File | Set |
|---|---|
| Every service | `JWT_PUBLIC_KEY` and `INTERNAL_API_KEY`. `MONGODB_URI` already points at the MongoDB from step 3 |
| `brightforth-auth-service/.env` | also `JWT_PRIVATE_KEY`, `KYC_HASH_PEPPER` (`openssl rand -hex 32`), `ADMIN_EMAIL`, `ADMIN_PASSWORD` |
| `brightforth/.env` and `brightforth-messenger-service/.env` | the same LiveKit key and secret in both |
| `brightforth-ai-service/.env` | `AI_API_KEY`, if you want the AI features |
| `brightforth-wallet-service/.env` | fund test wallets with the finance console, which can credit a wallet by hand (`POST /api/v1/admin/wallet/wallets/{userId}/credit`). Every balance is in USD. M-Pesa deposits are typed in KES and converted. Card, PayPal, Flutterwave and crypto need your own sandbox keys and a public `PUBLIC_URL`. Paybill payments, payouts and the name check need the `MPESA_` values, which its README explains |
| `brightforth-c2b-hakikisha-service/.env` | `HAKIKISHA_SHORTCODE` (the same number as `MPESA_PAYBILL` in the wallet), and a `HAKIKISHA_USERNAME` and `HAKIKISHA_PASSWORD` of your choosing. The password is at least 16 characters. You give both to Safaricom. You can leave the service out until you take paybill payments |

### 6. Start the backend

```bash
cd brightforth
./dev.sh start
./dev.sh status
```

The first start builds each service. `status` should show a line beginning with `UP` for each service; give it a minute. If one stays `DOWN`, read its log in `brightforth/logs/`.

`start` also serves every service's browser console with Python's own web server, on the service port plus 100:

| Console | Address | Talks to |
|---|---|---|
| auth | http://localhost:9201 | http://localhost:9101 |
| social | http://localhost:9202 | http://localhost:9102 |
| messenger | http://localhost:9203 | http://localhost:9103 |
| funding | http://localhost:9204 | http://localhost:9104 |
| wallet | http://localhost:9205 | http://localhost:9105 |
| ai | http://localhost:9206 | http://localhost:9106 |
| c2b-hakikisha | http://localhost:9210 | http://localhost:9110 |

To serve one by hand, run `python3 -m http.server 9201` inside `brightforth-auth-service/console`. The services also serve the same files themselves at `/console` (for example http://localhost:9101/console) unless `CONSOLE_ENABLED=false`. The consoles are for development: do not put them on a public server. `./dev.sh consoles stop` stops only the consoles.

### 7. Start the app

In a second terminal:

```bash
cd brightforth-flutter-frontend
./run.sh -p chrome
```

Open **http://localhost:2000** and sign in with the admin account from step 5, or register a new one. Without an email provider configured, the activation code is printed in `brightforth/logs/auth.log`.

## <img src="docs/assets/icons/cloud.svg" width="22" height="22" alt="">&nbsp;Deploying to a server

This is the simplest production setup that works: one Ubuntu server, Docker for the services, Caddy for HTTPS. Adjust from there.

To run the platform on a cluster instead, see [Brightforth on Kubernetes](deploy/kubernetes/README.md).

### 1. Prepare

- A server with 4 GB of RAM or more, with Docker and [Caddy](https://caddyserver.com/docs/install) installed
- A MongoDB replica set with authentication on. [MongoDB Atlas](https://www.mongodb.com/atlas) is the least work
- DNS records pointing at the server: `app`, `auth`, `social`, `messenger`, `funding`, `wallet`, `ai` and, for paybill name lookups, `hakikisha` under your domain

### 2. Build the images

```bash
mkdir /opt/brightforth && cd /opt/brightforth
for s in auth social messenger funding wallet c2b-hakikisha ai; do
  git clone https://github.com/peacemakerbill/brightforth-$s-service.git
  docker build -t brightforth-$s brightforth-$s-service
done
```

### 3. Write the environment files

For each service, copy its template and fill it in:

```bash
for s in auth social messenger funding wallet c2b-hakikisha ai; do
  cp brightforth-$s-service/deploy/env/production.env.example $s.env
  chmod 600 $s.env
done
```

Generate new keys for production. Do not reuse the ones from your laptop. The services reach each other by container name, so add:

```text
# every file except auth.env
AUTH_SERVICE_URL=http://auth:9101

# auth.env
SOCIAL_SERVICE_URL=http://social:9102

# funding.env and c2b-hakikisha.env
WALLET_SERVICE_URL=http://wallet:9105
```

Each service's README lists the rest of its variables.

### 4. Start the containers

```bash
docker network create brightforth
for s in auth social messenger funding wallet c2b-hakikisha ai; do
  case $s in auth) port=9101;; social) port=9102;; messenger) port=9103;; funding) port=9104;; wallet) port=9105;; ai) port=9106;; c2b-hakikisha) port=9110;; esac
  extra=""
  [ $s = messenger ] && extra="-v brightforth-files:/data -e STORAGE_ROOT=/data/uploads -e CALLS_RECORDINGS_DIR=/data/recordings"
  docker run -d --name $s --network brightforth --restart unless-stopped \
    --env-file $s.env -e PORT=$port -p 127.0.0.1:$port:$port $extra brightforth-$s
done
```

The containers run as an unprivileged user (65534). Give it the uploads volume once:

```bash
docker run --rm -v brightforth-files:/data alpine chown -R 65534 /data
docker restart messenger
```

### 5. Put Caddy in front

`/etc/caddy/Caddyfile`, with your domain in place of `example.com`:

```text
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
    import service 9110
}

app.example.com {
    root * /var/www/brightforth
    try_files {path} /index.html
    file_server
}
```

`sudo systemctl reload caddy`. Caddy obtains the certificates and handles WebSocket upgrades itself.

### 6. Publish the web app

On your machine, set your addresses in `config/env/production.json`, then:

```bash
cd brightforth-flutter-frontend
flutter build web --release --dart-define-from-file=config/env/production.json
rsync -av build/web/ you@your-server:/var/www/brightforth/
```

### 7. Calls

Voice and video need a LiveKit server with TURN. Follow [the LiveKit guide](https://github.com/peacemakerbill/brightforth-messenger-service/blob/main/deploy/livekit/README.md). Everything else works without it.

### 8. Check before you invite anyone

- [ ] `https://auth.example.com/health` responds
- [ ] `https://auth.example.com/internal/revocations` returns 404
- [ ] `ALLOWED_ORIGINS` is `https://app.example.com` on every service
- [ ] `CONSOLE_ENABLED=false`, `MAIL_LOG_CODES=false`
- [ ] SMTP is configured, so people receive their activation codes
- [ ] Database backups run, and you have restored one
- [ ] `KYC_HASH_PEPPER` and the JWT private key are backed up somewhere other than this server

This guide is written from the Dockerfiles and configuration in these repositories. Rehearse it on a staging server first. Taking money from the public also has licensing and data protection requirements (in Kenya, the Central Bank and the Data Protection Act, 2019) that no README can cover.

## <img src="docs/assets/icons/route.svg" width="22" height="22" alt="">&nbsp;Trying the API

Every service has a console and a Postman collection, so the API can be tried without the app.

- **Consoles.** `./dev.sh start` runs each service and serves its console on its port plus 100 (auth http://localhost:9201, social 9202, messenger 9203, funding 9204, wallet 9205, AI 9206, Hakikisha 9210). `./dev.sh consoles` serves only the consoles. They are for development, so keep them off public servers.
- **Signing in.** Each console has separate pages for sign in, create account, forgot and reset password, resend activation and the second step, and signs in with a password, a passkey or a social account. Google, GitHub and Facebook show their own logos on every console and work once their keys are in the auth service `.env`. A first social sign-in creates the account.
- **All endpoints.** The Developer section of each console lists every route of that service with a request form and the answer underneath, taken from the controllers, so it never falls behind the code.
- **Postman.** Each service repository has a collection in `postman/` with a request for every route. Import it, set `email` and `password`, run Login, and call anything.
- **Routes in text.** Each service repository also has `docs/api.md`, a table of every route with who may call it and what the request body holds.

## <img src="docs/assets/icons/bolt.svg" width="22" height="22" alt="">&nbsp;Day-to-day commands

Run from this repository.

| Task | Command |
|---|---|
| Start all services | `./dev.sh start` |
| See what is running | `./dev.sh status` |
| Stop all services | `./dev.sh stop` |
| Serve only the consoles | `./dev.sh consoles` |
| Stop only the consoles | `./dev.sh consoles stop` |
| Follow one service's log | `tail -f logs/wallet.log` |
| Follow LiveKit's log | `docker compose logs -f livekit` |

The longer product plan is in [docs/PLAN.md](docs/PLAN.md).

## <img src="docs/assets/icons/link.svg" width="22" height="22" alt="">&nbsp;Other repositories

| Repository | Contents |
|---|---|
| **brightforth** (this repository) | Start here: architecture, local setup, production deployment |
| [brightforth-auth-service](https://github.com/peacemakerbill/brightforth-auth-service) | Accounts, sign-in, 2FA, passkeys, KYC, roles |
| [brightforth-social-service](https://github.com/peacemakerbill/brightforth-social-service) | Profiles with cover photos, feed, follows, star reviews, people cards, reports |
| [brightforth-messenger-service](https://github.com/peacemakerbill/brightforth-messenger-service) | Chats, groups, statuses, files, replies, editing, forwarding, emoji reactions, voice and video calls |
| [brightforth-funding-service](https://github.com/peacemakerbill/brightforth-funding-service) | Campaigns, contributions, milestone releases, refunds |
| [brightforth-wallet-service](https://github.com/peacemakerbill/brightforth-wallet-service) | Double-entry ledger, M-Pesa deposits and payouts, paybill, withdrawals |
| [brightforth-c2b-hakikisha-service](https://github.com/peacemakerbill/brightforth-c2b-hakikisha-service) | Name lookup that Safaricom calls before a paybill payment |
| [brightforth-ai-service](https://github.com/peacemakerbill/brightforth-ai-service) | Campaign coach, translation, scam screening |
| [brightforth-flutter-frontend](https://github.com/peacemakerbill/brightforth-flutter-frontend) | The app, for web, Android, iOS and desktop |

---

Built in Nairobi by [Bill Graham Peacemaker](https://github.com/peacemakerbill).
