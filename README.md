<a id="top"></a>
<p align="center">
  <img src="docs/assets/banner.svg" width="100%" alt="Brightforth"/>
</p>

<div align="center">

![Java 21](https://img.shields.io/badge/Java-21-ED8B00?style=for-the-badge&logo=openjdk&logoColor=white) ![Spring Boot 4.2](https://img.shields.io/badge/Spring_Boot-4.2-6DB33F?style=for-the-badge&logo=springboot&logoColor=white) ![Flutter 3](https://img.shields.io/badge/Flutter-3-02569B?style=for-the-badge&logo=flutter&logoColor=white) ![MongoDB 8](https://img.shields.io/badge/MongoDB-8-47A248?style=for-the-badge&logo=mongodb&logoColor=white) ![Docker Compose](https://img.shields.io/badge/Docker-Compose-2496ED?style=for-the-badge&logo=docker&logoColor=white)

![Microservices 6](https://img.shields.io/badge/Microservices-6-FF5A36?style=flat-square) ![Payments M-Pesa Daraja](https://img.shields.io/badge/Payments-M--Pesa_Daraja-00A651?style=flat-square) ![Calls LiveKit](https://img.shields.io/badge/Calls-LiveKit-101014?style=flat-square&logo=webrtc&logoColor=white) ![Status early development](https://img.shields.io/badge/Status-early_development-2A2A33?style=flat-square)

[Quick start](#quick-start)  ·  [Services](#services)  ·  [Architecture](#architecture)  ·  [Ports](#ports)  ·  [Full product plan](docs/PLAN.md)

</div>

<img src="docs/assets/divider.svg" width="100%" alt=""/>

## <img src="docs/assets/icons/target.svg" width="30" height="30" align="top" alt=""/> At a glance

Brightforth connects people who have an idea, or a debt they cannot clear, with people willing to help. Members verify their identity, publish a campaign and receive sponsorship into escrow. Money is released one milestone at a time, as the work is proven. Around that sits a social network, real-time messaging and video calls.

This repository is the front door: documentation, local infrastructure and the script that runs everything.

<img src="docs/assets/flow.svg" width="100%" alt="How Brightforth works: share, verify, raise, hold, release"/>

<img src="docs/assets/divider.svg" width="100%" alt=""/>

## <img src="docs/assets/icons/layers.svg" width="30" height="30" align="top" alt=""/> Architecture

<img src="docs/assets/platform.svg" width="100%" alt="The Flutter app connected to six microservices"/>

```mermaid
flowchart TB
    APP[Flutter app :2000]
    subgraph Services
        AUTH[Auth :9101]
        SOCIAL[Social :9102]
        MSG[Messenger :9103]
        FUND[Funding :9104]
        WALLET[Wallet :9105]
        AI[AI :9106]
    end
    APP --> AUTH & SOCIAL & MSG & FUND & WALLET & AI
    FUND -->|is the owner verified?| AUTH
    FUND -->|contribute, release, refund| WALLET
    AUTH & SOCIAL & MSG & FUND & WALLET --> DB[(MongoDB :27017)]
    MSG --> LK[LiveKit :9107]
    WALLET --> MPESA[Safaricom Daraja]
    AI --> LLM[Anthropic or OpenAI]
```

<img src="docs/assets/divider.svg" width="100%" alt=""/>

## <img src="docs/assets/icons/link.svg" width="30" height="30" align="top" alt=""/> Services

| Service | Port | Responsibility | Console |
|---|---|---|---|
| [Auth Service](https://github.com/peacemakerbill/brightforth-auth-service) | `9101` | The front door of Brightforth | http://localhost:9101/console |
| [Social Service](https://github.com/peacemakerbill/brightforth-social-service) | `9102` | The community layer | http://localhost:9102/console |
| [Messenger Service](https://github.com/peacemakerbill/brightforth-messenger-service) | `9103` | Conversations for Brightforth | http://localhost:9103/console |
| [Funding Service](https://github.com/peacemakerbill/brightforth-funding-service) | `9104` | The heart of Brightforth | http://localhost:9104/console |
| [Wallet Service](https://github.com/peacemakerbill/brightforth-wallet-service) | `9105` | The only service allowed to change a balance | http://localhost:9105/console |
| [AI Service](https://github.com/peacemakerbill/brightforth-ai-service) | `9106` | Assistive AI for Brightforth | http://localhost:9106/console |


<img src="docs/assets/divider.svg" width="100%" alt=""/>

## <img src="docs/assets/icons/monitor.svg" width="30" height="30" align="top" alt=""/> See it

Each microservice has its own browser console with live API traffic.

<table>
<tr>
<td width="50%"><img src="docs/assets/console-funding.png" alt="Funding console with sample data"/><p align="center"><sub>Funding</sub></p></td>
<td width="50%"><img src="docs/assets/console-wallet.png" alt="Wallet console with sample data"/><p align="center"><sub>Wallet</sub></p></td>
</tr>
<tr>
<td width="50%"><img src="docs/assets/console-auth.png" alt="Auth console with sample data"/><p align="center"><sub>Auth</sub></p></td>
<td width="50%"><img src="docs/assets/console-social.png" alt="Social console with sample data"/><p align="center"><sub>Social</sub></p></td>
</tr>
</table>

<img src="docs/assets/divider.svg" width="100%" alt=""/>

## <img src="docs/assets/icons/rocket.svg" width="30" height="30" align="top" alt=""/> Quick start

**You need:** Java 21, Docker, the Flutter SDK and Chrome.

**1. Clone all eight repositories side by side**
```bash
mkdir brightforth && cd brightforth
for r in brightforth brightforth-{auth,social,messenger,funding,wallet,ai}-service brightforth-flutter-frontend; do
  git clone git@github.com:peacemakerbill/$r.git
done
```

**2. Create the `.env` files** from each `.env.example`. `INTERNAL_API_KEY` must be identical across all six services, every service needs the same `JWT_PUBLIC_KEY` (only auth has `JWT_PRIVATE_KEY`), and the LiveKit key and secret must match between `brightforth` and the messenger service. If you set the project up with `brightforth-1-install.sh`, this is already done.

**3. Start the backend** (terminal 1)
```bash
cd brightforth
./dev.sh start
./dev.sh status
```

**4. Start the app** (terminal 2)
```bash
cd brightforth-flutter-frontend
./run.sh
```

Open **http://localhost:2000**.

<img src="docs/assets/divider.svg" width="100%" alt=""/>

## <img src="docs/assets/icons/route.svg" width="30" height="30" align="top" alt=""/> Ports

| What | Port |
|---|---|
| Flutter web app | `2000` |
| Auth | `9101` |
| Social | `9102` |
| Messenger | `9103` |
| Funding | `9104` |
| Wallet | `9105` |
| AI | `9106` |
| LiveKit signalling | `9107` |
| LiveKit media, TCP | `9108` |
| LiveKit media, UDP | `9109` |
| MongoDB | `27017` |


<img src="docs/assets/divider.svg" width="100%" alt=""/>

## <img src="docs/assets/icons/sliders.svg" width="30" height="30" align="top" alt=""/> Everyday commands

| I want to | Command |
|---|---|
| Start everything | `./dev.sh start` |
| See what is running | `./dev.sh status` |
| Stop everything | `./dev.sh stop` |
| Follow a service log | `tail -f logs/wallet.log` |
| Follow LiveKit logs | `docker compose logs -f livekit` |


<img src="docs/assets/divider.svg" width="100%" alt=""/>

## <img src="docs/assets/icons/shield.svg" width="30" height="30" align="top" alt=""/> Security

- Secrets live in git-ignored `.env` files and are never committed.
- Services verify JWTs locally and call each other with a separate internal key.
- Balances change only through the wallet service's double-entry ledger.
- Before taking real money from the public, complete the legal and compliance work in the [product plan](docs/PLAN.md) and get an independent security review.

<img src="docs/assets/divider.svg" width="100%" alt=""/>

## <img src="docs/assets/icons/folder.svg" width="30" height="30" align="top" alt=""/> What is in this repository

```text
brightforth
├── docker-compose.yml   LiveKit for audio and video calls
├── dev.sh               start, stop and check all services
├── .env.example         LiveKit key and secret
└── docs
    ├── PLAN.md          full product and architecture plan
    └── assets/          images used by this README
```

<img src="docs/assets/divider.svg" width="100%" alt=""/>

## <img src="docs/assets/icons/map.svg" width="30" height="30" align="top" alt=""/> Roadmap

- [x] Accounts, rich profiles and KYC review
- [x] Campaigns with escrow and milestone releases
- [x] Double-entry wallet with M-Pesa deposits
- [x] Feed, follows, reviews
- [x] Chat and LiveKit calls
- [x] Consoles and Postman collections
- [ ] Automated B2C payouts
- [ ] Cards, PayPal and crypto
- [ ] File uploads and face matching
- [ ] Push notifications
- [ ] API gateway, Redis and event streaming

<img src="docs/assets/divider.svg" width="100%" alt=""/>

## <img src="docs/assets/icons/link.svg" width="30" height="30" align="top" alt=""/> The Brightforth family

| Repository | What lives there |
|---|---|
| **brightforth** (you are here) | Docs, Docker Compose and the dev script |
| [brightforth-auth-service](https://github.com/peacemakerbill/brightforth-auth-service) | Accounts, profiles, KYC |
| [brightforth-social-service](https://github.com/peacemakerbill/brightforth-social-service) | Feed, follows, reviews |
| [brightforth-messenger-service](https://github.com/peacemakerbill/brightforth-messenger-service) | Chat, calls, meetings |
| [brightforth-funding-service](https://github.com/peacemakerbill/brightforth-funding-service) | Campaigns, escrow, milestones |
| [brightforth-wallet-service](https://github.com/peacemakerbill/brightforth-wallet-service) | Ledger, M-Pesa, withdrawals |
| [brightforth-ai-service](https://github.com/peacemakerbill/brightforth-ai-service) | Coach, translation, scam check |
| [brightforth-flutter-frontend](https://github.com/peacemakerbill/brightforth-flutter-frontend) | The Flutter app |


<img src="docs/assets/divider.svg" width="100%" alt=""/>

<div align="center">

**Brightforth**: your future doesn't have to look like your past.

Built in Nairobi by [Bill Graham Peacemaker](https://github.com/peacemakerbill)

[Back to top](#top)

</div>
