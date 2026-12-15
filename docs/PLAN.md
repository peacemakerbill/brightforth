# Brightforth

**Your future doesn't have to look like your past.**

A global social platform where people with ability but no capital get their projects funded, and people trapped in debt get help clearing it. Every user is a verified human, every shilling is traceable, and money is released against proof.

## Contents

1. [Vision and core rules](#1-vision-and-core-rules)
2. [What we learn from existing platforms](#2-what-we-learn-from-existing-platforms)
3. [Users and roles](#3-users-and-roles)
4. [Feature map](#4-feature-map)
5. [Key user journeys](#5-key-user-journeys)
6. [System architecture](#6-system-architecture)
7. [Microservices](#7-microservices)
8. [Tech stack](#8-tech-stack)
9. [Identity verification and one person, one account](#9-identity-verification-and-one-person-one-account)
10. [Anti-scam system](#10-anti-scam-system)
11. [Wallet, escrow and payments](#11-wallet-escrow-and-payments)
12. [Messenger and meetings](#12-messenger-and-meetings)
13. [Social feed and profiles](#13-social-feed-and-profiles)
14. [Security architecture](#14-security-architecture)
15. [Data model](#15-data-model)
16. [API sketch](#16-api-sketch)
17. [Flutter app structure](#17-flutter-app-structure)
18. [Repository structure](#18-repository-structure)
19. [DevOps and scaling](#19-devops-and-scaling)
20. [Legal and compliance](#20-legal-and-compliance)
21. [Business model](#21-business-model)
22. [Roadmap](#22-roadmap)
23. [Risks and mitigations](#23-risks-and-mitigations)
24. [Success metrics](#24-success-metrics)
25. [Where to start this week](#25-where-to-start-this-week)

## 1. Vision and core rules

**Mission:** talent should not die because someone was born poor, and debt should not end someone's future.

These rules are non-negotiable and shape the whole design:

1. **One human, one account.** Enforced with ID + face + device checks.
2. **No money moves to a campaigner without verification.** Browsing is open, receiving is earned.
3. **Project money is released in milestones.** Proof of stage 1 unlocks stage 2.
4. **Debt money goes directly to the creditor.** It never lands in the debtor's wallet.
5. **Beneficiaries never pay to get funded.** No application fee, no "unlock fee". This kills the most common scam pattern.
6. **All money stays on the platform rails.** Asking a sponsor to pay off-platform is a bannable offence.
7. **If a campaign fails or is fraudulent, unreleased money is refundable.**
8. **Dignity first.** Debt cases can be anonymous to the public while fully verified internally.

## 2. What we learn from existing platforms

| Platform | What works | What we improve |
|---|---|---|
| GoFundMe | Simple, emotional storytelling | Milestone escrow instead of trusting the organiser with the funds |
| Kickstarter | All-or-nothing goals | Support for people with no audience, through sponsor matching |
| Kiva | Field partners vet borrowers | Local verifier network plus automated risk scoring |
| M-Changa | M-Pesa-native fundraising | Global rails, social layer, debt clearance, project tracking |
| LinkedIn | Professional identity | Reputation built from delivered, funded work |
| WhatsApp / Teams | Chat and meetings | Chat and meetings tied to campaigns, milestones and payments |

## 3. Users and roles

| Role | Can do | Verification needed |
|---|---|---|
| Visitor | Browse public campaigns and posts | None |
| Member | Post, follow, chat, donate small amounts | Phone + email |
| Innovator | Create project campaigns, receive milestone funds | Full KYC + project review |
| Debt Applicant | Request help clearing a debt | Full KYC + creditor confirmation |
| Individual Sponsor | Fund campaigns, mentor, request meetings | Application + KYC + source of funds above thresholds |
| Organisation Sponsor | Run grant programmes, fund in bulk | KYB: registration, directors, beneficial owners |
| Field Verifier | Visit sites, confirm milestones | KYC + background check + training |
| Moderator | Review content and reports | Staff |
| Compliance Officer | AML reviews, freezes, regulator reporting | Staff, 2FA hardware key |
| Admin | Platform configuration | Staff, maker-checker on all money actions |

## 4. Feature map

**Funding**
- Project campaigns with budget breakdown, milestones, pitch video
- Debt relief campaigns (school fees arrears, hospital bills, business loans, rent arrears)
- One-off, recurring and matched donations ("I'll match every KES 100 up to KES 50,000")
- Group sponsorship circles (10 sponsors adopt one project)
- In-kind support: laptops, tools, stock, office space
- Mentorship and jobs alongside money

**Social**
- Feed, stories, short videos, articles, portfolios
- Follow, react, comment, share, save
- Groups by country, county and skill
- Impact updates: before and after

**Communication**
- 1:1 and group chat, channels, voice notes, files
- Voice and video calls, scheduled meetings, screen share
- Live pitch rooms where innovators present to sponsors

**Money**
- Multi-currency wallet view, deposits, disbursements, receipts
- M-Pesa, cards, bank, PayPal, stablecoins (region dependent)
- Public transparency ledger per campaign

**Trust**
- Verification badges, trust score, sponsor reviews
- Report button on every object, appeals process

**Smart extras**
- AI campaign coach that helps someone with little formal education write a strong pitch
- Sponsor matching by sector, location and budget
- Auto translation (English, Swahili, French, Arabic, and more)
- Low-data mode and offline drafts
- USSD / SMS access later, for people without smartphones
- Financial literacy courses, required after a debt is cleared

## 5. Key user journeys

### 5.1 Getting a project funded

```mermaid
flowchart TD
    A[Sign up with phone and email] --> B[KYC: ID + selfie + liveness]
    B --> C{Unique human?}
    C -->|No| X[Blocked or sent to manual review]
    C -->|Yes| D[Build profile and portfolio]
    D --> E[Submit project, budget, milestones, evidence]
    E --> F[Automated risk checks]
    F --> G[Human review and field verification]
    G --> H{Approved?}
    H -->|No| I[Feedback, can improve and resubmit]
    H -->|Yes| J[Campaign goes live]
    J --> K[Sponsors fund, money held in escrow]
    K --> L[Innovator completes a milestone]
    L --> M[Uploads proof, verifier confirms]
    M --> N[Funds for that milestone released]
    N --> O{More milestones?}
    O -->|Yes| L
    O -->|No| P[Impact report, reputation increases]
```

### 5.2 Clearing a debt

```mermaid
sequenceDiagram
    participant U as Debt Applicant
    participant P as Platform
    participant C as Creditor
    participant S as Sponsors
    participant W as Payments
    U->>P: Submit debt details and documents
    P->>C: Confirm debt via independently sourced contact
    C-->>P: Confirms balance and pay-to details
    P->>P: Risk review and collusion checks
    P->>S: Publish campaign (name can be hidden)
    S->>W: Fund campaign
    W->>P: Funds held
    P->>C: Pay creditor directly (Paybill, Till or bank)
    C-->>P: Clearance letter
    P-->>U: Debt cleared
    P-->>S: Receipt and proof of impact
```

Important detail: the platform finds the creditor's contact details itself. If we call a number the applicant gave us, a scammer just gives us his friend's number.

### 5.3 Becoming a sponsor

```mermaid
flowchart TD
    A[Apply as sponsor] --> B{Individual or organisation?}
    B -->|Individual| C[KYC + sanctions screening]
    B -->|Organisation| D[KYB + directors + beneficial owners]
    C --> E[Source of funds check above thresholds]
    D --> E
    E --> F[Compliance approval]
    F --> G[Sponsor badge and dashboard]
```

### 5.4 Campaign lifecycle

```mermaid
stateDiagram-v2
    [*] --> Draft
    Draft --> UnderReview
    UnderReview --> ChangesRequested
    ChangesRequested --> UnderReview
    UnderReview --> Rejected
    UnderReview --> Live
    Live --> Funded
    Live --> Expired
    Funded --> InProgress
    InProgress --> Completed
    Live --> Frozen
    InProgress --> Frozen
    Frozen --> InProgress
    Frozen --> Refunding
    Expired --> Refunding
    Refunding --> Closed
    Completed --> Closed
```

## 6. System architecture

```mermaid
flowchart TB
    subgraph Clients
        A[Flutter Android and iOS]
        B[Flutter Web]
        C[Admin Console]
    end

    A & B & C --> WAF[Cloudflare: CDN, WAF, DDoS]
    WAF --> GW[Spring Cloud Gateway]

    GW --> AUTH[1. auth-service]
    GW --> SOC[2. social-service]
    GW --> MSG[3. messenger-service]
    GW --> FUND[4. funding-service]
    GW --> WAL[5. wallet-service]
    GW --> AI[6. ai-service]

    MSG --> LK[LiveKit: calls and meetings]
    WAL --> PAY[M-Pesa, Paystack, PayPal, others]
    AI --> LLM[Model providers]
    AUTH --> KYC[KYC provider]

    AUTH & SOC & MSG & FUND & WAL & AI <--> K[(Kafka events)]

    AUTH & SOC & MSG & FUND & WAL & AI --> M[(MongoDB)]
    AUTH & SOC & MSG & WAL --> R[(Redis)]
    SOC & FUND --> ES[(OpenSearch)]
    SOC & MSG & FUND --> O[(S3 / MinIO)]
```

## 7. Microservices

Six services, each owning its own data. The API gateway sits in front of them and is infrastructure, so it isn't counted.

| Service | Responsibility | Modules inside | Storage |
|---|---|---|---|
| 1. `auth-service` | Who the user is and what they may do | Registration, login, 2FA, sessions, devices, roles, KYC, face deduplication, KYB, sponsor verification | MongoDB, Redis, encrypted object storage |
| 2. `social-service` | Everything like Facebook, Instagram and LinkedIn | Profiles, portfolios, posts, stories, reels, likes, comments, shares, followers, reviews, groups, feed, search, reports | MongoDB, Redis, OpenSearch, S3 |
| 3. `messenger-service` | Everything like WhatsApp, Zoom and Teams | Private chats, group chats, channels, voice notes, files, presence, voice and video calls, meetings, screen share and recordings via LiveKit, notifications (push, SMS, email, in-app) | MongoDB, Redis, S3 |
| 4. `funding-service` | The core of the platform | Project campaigns, debt cases, creditor verification, milestones, evidence, field verifiers, sponsorships, matching, trust score, refund decisions | MongoDB, OpenSearch, S3 |
| 5. `wallet-service` | All money, and nothing else touches money | Double-entry ledger, balances, escrow, deposits, disbursements, payment providers, webhooks, reconciliation, limits, AML rules | MongoDB (replica set, transactions), Redis |
| 6. `ai-service` | Intelligence for all the other services | Campaign writing coach, fraud and scam risk scoring, content moderation, document checks, sponsor matching, feed recommendations, translation, meeting summaries, support assistant | MongoDB (with vector search) |

### How they talk

- **REST or gRPC** when an answer is needed now, e.g. funding-service asks auth-service whether a user is KYC verified
- **Kafka** for things that happened, e.g. wallet-service publishes `contribution.received`, funding-service updates the campaign and messenger-service notifies the owner
- **Audit logging** is a shared library used by all six, writing to an append-only store

### Rules for the AI service

- It recommends and flags. It never releases money, approves KYC or bans a user on its own.
- If it is down, payments, chat and posting keep working.
- It never reads end-to-end encrypted messages, only content a user submits or reports.
- KYC images and biometrics are not sent to general-purpose model providers.

> **One database technology: MongoDB.** Each service gets its own database. `wallet-service` runs on a replica set and uses multi-document ACID transactions for every money movement (see the ledger rules in section 11).

## 8. Tech stack

| Layer | Choice |
|---|---|
| Backend | Java 21, Spring Boot 3.x or later, Spring Cloud |
| Auth | Keycloak + Spring Security |
| AI | Spring AI, with swappable model providers |
| Databases | MongoDB (all persistent data, including the ledger), Redis (cache, locks, presence) |
| Events | Apache Kafka with the transactional outbox pattern |
| Workflows | Temporal for long-running flows (escrow, payouts, refunds) |
| Search | OpenSearch |
| Realtime | WebSockets for chat, [LiveKit](https://livekit.io) for audio and video |
| Frontend | Flutter, Riverpod, go_router, Dio, Drift (offline) |
| Push | FCM and APNs |
| Resilience | Resilience4j |
| Observability | OpenTelemetry, Prometheus, Grafana, Loki, Tempo |
| Infra | Docker, Kubernetes, Terraform, GitHub Actions, Argo CD |
| Secrets | HashiCorp Vault or cloud KMS |

## 9. Identity verification and one person, one account

### Verification levels

| Level | Requirements | Unlocks |
|---|---|---|
| L0 | Email + phone OTP | Browse, post, chat with limits |
| L1 | Government ID (national ID, passport or driving licence) + selfie + liveness | Donate, apply for campaigns |
| L2 | L1 + address + payout account in the same name | Receive funds |
| L3 | L2 + field visit or video interview | Large campaigns |

### How we enforce one account

```mermaid
flowchart TD
    A[User submits ID and live selfie] --> B[Document authenticity check]
    B --> C[Liveness and deepfake / injection check]
    C --> D[Match selfie to ID photo]
    D --> E[Check keyed hash of ID number for reuse]
    E --> F[1:N face search against all verified users]
    F --> G[Device, phone and payout account overlap]
    G --> H{Result}
    H -->|All clear| I[Verified]
    H -->|Uncertain| J[Manual review, twins and relatives exist]
    H -->|Clear duplicate| K[Blocked, with appeal route]
```

The face search matters most: a person can own a national ID, a passport *and* a driving licence, so checking ID numbers alone would let one person open three accounts.

### Providers to evaluate

- **Smile ID**: strong African coverage
- **Didit, Sumsub, Onfido (Entrust), Veriff**: global coverage
- Where legally available, verification against government registries

Buy this, don't build it. On-device liveness packages are fine for prototypes, but a modified app can fake their result, so the decision must be made server-side.

### Handling biometric data

- Explicit, separate consent
- Encrypted with dedicated keys, isolated from the rest of the platform
- Never exposed through public APIs, never logged
- Defined retention period and deletion flow
- Data residency per region

## 10. Anti-scam system

### Threats and defences

| Scam | Defence |
|---|---|
| Fake identity | KYC + liveness + 1:N face search |
| Stolen photos or stolen project | Reverse image search, perceptual hashing, field verification |
| Fake debt | Creditor confirmation through independently sourced contacts |
| Creditor is the applicant's friend | Registered creditors only, payout account ownership checks, graph analysis |
| Take the money and disappear | Milestone escrow, release only after proof |
| Recycled receipts | Document hashing, KRA eTIMS invoice checks in Kenya, supplier confirmation |
| Corrupt field verifier | Random assignment, two verifiers above a threshold, spot audits |
| Fake sponsor asking for a "processing fee" | No fees from beneficiaries, DM scanning on reported or flagged chats, in-app warnings |
| Off-platform payment requests | Detect numbers and payment links in campaign content, warn and escalate |
| Money laundering (self-donation) | Velocity rules, linked-account detection, sanctions and PEP screening, source of funds |
| Stolen cards | 3-D Secure, holding period before card funds become releasable |
| Account takeover | 2FA, device binding, SIM swap checks, cooling period after payout details change |
| Romance / emotional manipulation | Messaging limits for new accounts, behaviour signals, easy reporting |
| Insider fraud | Maker-checker on payouts and adjustments, append-only audit log |

### Trust score

Each user has a score from 0 to 1000, built from:

- Verification level (25%)
- Milestones delivered on time (30%)
- Sponsor and verifier reviews (20%)
- Account age and consistent behaviour (15%)
- Community standing and report history (10%)

The score controls campaign size limits. A new innovator might start at KES 50,000 and unlock KES 500,000 after delivering two projects well.

## 11. Wallet, escrow and payments

### Payment rails

| Method | Integration | Notes |
|---|---|---|
| M-Pesa | Daraja: STK Push, C2B, B2C, B2B | Launch rail. B2B pays creditor Paybills and Tills directly |
| Cards and local methods, Africa | Paystack, Flutterwave | For a Kenyan company, Stripe access goes through Paystack |
| Cards, global | Stripe or Adyen | Needs an entity in a supported country |
| PayPal | PayPal Checkout and Payouts | Check availability for our entity and get crowdfunding use approved first |
| Bank | PesaLink, SEPA, ACH via partners | Larger sponsors |
| Crypto | Licensed VASP partner, USDC / USDT | Last phase. Never custody keys ourselves |

All providers sit behind one interface, so adding a country means adding an adapter:

```java
public interface PaymentProvider {
    boolean supports(Country country, Currency currency, PaymentMethod method);
    CollectionResult collect(CollectionRequest request);
    PayoutResult payout(PayoutRequest request);
    TransactionStatus queryStatus(String providerReference);
    Refund refund(RefundRequest request);
    WebhookEvent parseAndVerify(HttpHeaders headers, byte[] rawBody);
}
```

### How the money moves

```mermaid
sequenceDiagram
    participant S as Sponsor
    participant P as wallet-service: payments
    participant PR as Provider
    participant L as wallet-service: ledger
    participant M as funding-service
    participant B as Beneficiary
    S->>P: Fund KES 10,000 (Idempotency-Key)
    P->>PR: Initiate collection
    PR-->>P: Webhook: success
    P->>PR: Verify status server-side
    P->>L: Debit clearing, credit campaign escrow
    M->>L: Milestone 1 approved, release KES 4,000
    L->>L: Move escrow to payout pending
    L->>P: Payout instruction
    P->>PR: B2C or B2B payout
    PR-->>P: Result callback
    P->>L: Mark payout settled
```

### Ledger rules

- Double entry only. Every transaction sums to zero.
- Amounts stored as integers in minor units. No floats, ever.
- Balances are derived from entries. Corrections are reversing entries, never edits.
- Every money endpoint requires an idempotency key.
- Webhooks are verified, deduplicated and confirmed with a status query.
- A timeout is **unknown**, not failed. Query before retrying a payout or you will pay twice.
- Daily reconciliation against every provider statement, with alerts on any mismatch.
- FX rate is locked and shown to the sponsor before they confirm.

### Running the ledger safely on MongoDB

- Replica set in every environment, including local. MongoDB transactions don't work on a standalone server.
- Ledger entries, balance changes and the outbox event are written in one transaction (`@Transactional` with `MongoTransactionManager`).
- Transactions use `majority` write concern and `snapshot` read concern, with retries on `TransientTransactionError` and `UnknownTransactionCommitResult`.
- Never call M-Pesa or any other provider inside a transaction. Commit the intent first, call the provider, then record the result in a new transaction.
- Debits are conditional updates (`available >= amount` in the query filter), so two concurrent withdrawals can't spend the same balance.
- Unique indexes on idempotency keys and provider references stop double credits.
- JSON Schema validation on money collections. Amounts are `long` in minor units.
- Materialised balances are checked against the sum of ledger entries by a scheduled job.

### About the "in-built wallet"

To the user it feels like a wallet. Legally, the actual funds should sit with a licensed bank or payment partner in trust accounts, while our ledger tracks who is entitled to what. Holding public balances ourselves is e-money issuance and needs its own licence (see section 20).

## 12. Messenger and meetings

### Where we beat WhatsApp for this use case

- No need to share your phone number
- Verified badge inside every chat, so you know who you are talking to
- Campaign-aware chats: milestones, documents and funding progress pinned in the thread
- Scam warnings in real time ("This message asks for payment outside Brightforth")
- Threads, scheduled messages, message editing, polls, tasks
- Live translation between sponsor and innovator
- Same account on phone, web and desktop

### Meetings (the Zoom / Teams part)

- LiveKit SFU, self-hosted or cloud, with its official Flutter SDK
- 1:1 calls, group meetings, webinar-style pitch rooms
- Screen share, chat, raise hand, waiting room
- Calendar invites and reminders
- Recording only with consent from participants
- AI meeting summary and action items
- Automatic fallback to audio on weak networks

### Technical design

- WebSocket gateways, horizontally scaled, Redis for presence and routing
- Client-generated message IDs for safe retries
- Per-conversation sequence numbers for ordering
- Offline queue on the device, sync on reconnect
- End-to-end encryption for private chats using an audited protocol implementation (Signal protocol or MLS). No home-made crypto.
- With E2EE the server can't read messages, so scam detection runs on-device and on messages a user chooses to report

## 13. Social feed and profiles

**Posts**
- Text, photo carousels, short video, long video, articles, documents
- Post types: Work showcase, Milestone update, Looking for help, Success story, Opportunity
- Stories that expire in 24 hours, plus permanent Highlights

**Profiles that do more than LinkedIn**
- Cover video and 60-second intro pitch
- Portfolio with real work samples
- Skills endorsed by people who actually worked with or funded the user
- Impact timeline: campaigns, milestones delivered, jobs created
- Verification badges and trust score
- "Open to" tags: funding, mentorship, jobs, partnerships
- Exportable CV and shareable public link
- Granular privacy per section

**Feed ranking**
- Interests, location, follows, post quality
- A guaranteed share of impressions for new, verified innovators with zero followers, so funding doesn't become a popularity contest

## 14. Security architecture

- [ ] OAuth2 / OIDC with short-lived tokens and rotating refresh tokens
- [ ] 2FA with passkeys or TOTP, mandatory for anyone who receives money
- [ ] mTLS between internal services
- [ ] TLS 1.3 in transit, AES-256 at rest, field-level encryption for PII
- [ ] RBAC plus ownership checks on every object (OWASP API #1 is broken object level authorisation)
- [ ] Rate limiting per IP, user, device and endpoint
- [ ] Card data never touches our servers (provider-hosted fields, smaller PCI DSS scope)
- [ ] Signed webhooks, IP allowlists where providers support them
- [ ] Secrets in Vault or KMS, never in Git
- [ ] Malware scanning on all uploads, GPS metadata stripped from photos
- [ ] Certificate pinning and root / jailbreak signals in the mobile app
- [ ] SAST, dependency and container scanning in CI
- [ ] External penetration test before real money goes live
- [ ] Encrypted backups with tested restores
- [ ] Incident response runbook, including a global payout kill switch

## 15. Data model

```mermaid
erDiagram
    USER ||--o| KYC_PROFILE : has
    USER ||--o{ CAMPAIGN : creates
    USER ||--o{ CONTRIBUTION : makes
    USER ||--o{ POST : writes
    CAMPAIGN ||--o{ MILESTONE : contains
    CAMPAIGN ||--o{ CONTRIBUTION : receives
    CAMPAIGN ||--o| DEBT_CASE : "may have"
    DEBT_CASE }o--|| CREDITOR : "owed to"
    MILESTONE ||--o{ EVIDENCE : "proved by"
    MILESTONE ||--o{ PAYOUT : triggers
    CONTRIBUTION ||--o{ LEDGER_ENTRY : produces
    PAYOUT ||--o{ LEDGER_ENTRY : produces
```

Example campaign document:

```json
{
  "id": "cmp_01J9X",
  "type": "PROJECT",
  "ownerId": "usr_8821",
  "title": "Solar egg incubator for Kakamega farmers",
  "country": "KE",
  "currency": "KES",
  "targetMinor": 35000000,
  "status": "LIVE",
  "visibility": "PUBLIC",
  "riskLevel": "LOW",
  "milestones": [
    { "seq": 1, "title": "Buy materials", "amountMinor": 14000000, "status": "RELEASED" },
    { "seq": 2, "title": "Build prototype", "amountMinor": 12000000, "status": "IN_REVIEW" },
    { "seq": 3, "title": "Field test", "amountMinor": 9000000, "status": "LOCKED" }
  ]
}
```

## 16. API sketch

```http
POST   /api/v1/auth/register
POST   /api/v1/kyc/sessions
GET    /api/v1/kyc/status

GET    /api/v1/profiles/{id}
PATCH  /api/v1/profiles/me

POST   /api/v1/campaigns
GET    /api/v1/campaigns?country=KE&category=agriculture
POST   /api/v1/campaigns/{id}/submit
POST   /api/v1/campaigns/{id}/contributions
POST   /api/v1/milestones/{id}/evidence
POST   /api/v1/milestones/{id}/decision

POST   /api/v1/debt-cases
POST   /api/v1/sponsor-applications

GET    /api/v1/wallet
POST   /api/v1/wallet/deposits
POST   /api/v1/wallet/withdrawals
POST   /api/v1/webhooks/{provider}

GET    /api/v1/feed
POST   /api/v1/posts

WS     /ws/v1/chat
POST   /api/v1/meetings
POST   /api/v1/meetings/{id}/token

POST   /api/v1/reports

POST   /api/v1/ai/campaign-coach
POST   /api/v1/ai/translate
POST   /api/v1/ai/meetings/{id}/summary
```

## 17. Flutter app structure

Bottom navigation: **Home**, **Discover**, **Create**, **Messages**, **Profile**. Wallet lives in the top bar.

```text
lib/
  app/                 router, theme, env config
  core/                network, storage, auth, errors, widgets
  features/
    onboarding/
    kyc/
    profile/
    campaigns/
    debt_relief/
    sponsors/
    wallet/
    feed/
    chat/
    meetings/
    notifications/
    settings/
  l10n/                en, sw, fr, ar
  main.dart
```

Each feature follows `data`, `domain`, `presentation` layers.

## 18. Repository structure

```text
brightforth/
  backend/
    api-gateway/
    auth-service/
    social-service/
    messenger-service/
    funding-service/
    wallet-service/
    ai-service/
    libs/              events, security, audit
  mobile/              Flutter app
  admin/               Admin console
  infra/
    docker/
    k8s/
    terraform/
  docs/
    architecture/
    api/
    runbooks/
    compliance/
  docker-compose.yml
  README.md
```

## 19. DevOps and scaling

- Environments: local (Docker Compose), dev, staging with provider sandboxes, production
- CI: build, unit tests, Testcontainers integration tests, security scans
- CD: GitOps with Argo CD, canary releases for money services
- Scale messenger-service and social-service independently from wallet-service
- CDN for media, adaptive video streaming
- Multi-region later, with data residency per jurisdiction
- Alerts on: payout failures, ledger imbalance, reconciliation gaps, webhook lag, KYC queue size

## 20. Legal and compliance

This section decides whether the platform survives. Get a fintech lawyer before handling real money. What applies in Kenya as of December 2026:

| Activity | What it triggers |
|---|---|
| Donations with nothing in return | The lightest model. Still needs AML controls, and check public fundraising rules. **Start here.** |
| Sponsors get shares, interest or profit | Investment-based crowdfunding. Requires a CMA licence under the Capital Markets (Investment Based Crowdfunding) Regulations, 2022 |
| Lending people money to clear debts | Credit business. CBK Digital Credit Providers rules and related law |
| Holding user balances | Payment service / e-money authorisation from CBK under the National Payment System framework (a replacement Bill was in draft in 2026) |
| Sending money across borders | Money remittance licensing, or a licensed partner |
| Crypto | VASP Act 2025 and the VASP Regulations 2026. Licence required from CBK or CMA depending on activity; operating without one is an offence |
| IDs, faces, documents | Data Protection Act 2019, ODPC registration, impact assessment. GDPR and similar laws abroad |
| All of it | POCAMLA, reporting to the Financial Reporting Centre, sanctions screening. Kenya is on the FATF grey list, so scrutiny is higher |

"Worldwide" should be the architecture from day one and the rollout over years. Each new country needs its own legal review.

## 21. Business model

- Optional tip from sponsors at checkout
- Transparent platform fee (3% to 5%) on funds raised for projects, lower or zero on medical and hardship debt
- Organisation dashboards and grant management as a paid subscription
- Corporate CSR programmes: companies pay to run funding challenges
- Job and talent marketplace later
- **Never** sell user data, and never charge people to apply for help

## 22. Roadmap

Rough durations for a small team of 4 to 6 people. Licensing runs in parallel and can take longer than the code.

| Phase | Duration | Scope | Exit criteria |
|---|---|---|---|
| 0. Foundation | 2 months | Legal structure, partners, designs, infra | Lawyer sign-off on the launch model |
| 1. MVP, Kenya | 4 months | Auth, KYC, profiles, project campaigns, M-Pesa, ledger, milestone escrow, admin console | 20 pilot projects funded, ledger reconciles to the cent |
| 2. Debt relief + social | 3 months | Creditor verification, direct payouts, feed, basic chat | 50 debts cleared with clearance letters |
| 3. Realtime + trust | 4 months | Calls, meetings, trust score, field verifier app, E2EE | Fraud loss under 0.5% of volume |
| 4. East Africa + cards | 6 months | Uganda, Tanzania, Rwanda, cards, multi-currency, diaspora sponsors | Stable cross-border payouts |
| 5. Global | 12+ months | More countries, more rails, crypto via licensed partner, AI features, USSD | Country-by-country compliance |

## 23. Risks and mitigations

| Risk | Mitigation |
|---|---|
| One big public scam destroys trust | Escrow, campaign caps, a reserve fund to make sponsors whole |
| Too many applicants, too few sponsors | Sign corporate and NGO sponsors *before* public launch |
| Operating without the right licence | Donation-only launch, licensed partners for custody |
| Biometric data breach | Minimise storage, use provider tokens, isolate and encrypt |
| Scope is too big | Ship funding first. Don't build a WhatsApp competitor before the first project is funded |
| KYC excludes the poorest people | Accept several ID types, assisted onboarding, field verifiers, manual route |
| Exploitative "poverty content" | Anonymous campaigns, dignity guidelines, no children's faces in hardship campaigns |

## 24. Success metrics

- Projects completed (more important than projects funded)
- Debts verifiably cleared
- Money released to beneficiaries
- Fraud loss as % of volume
- Median time from approval to first payout
- Repeat sponsor rate
- Businesses still operating 12 months after funding
- Jobs created

## 25. Where to start this week

1. Book a consultation with a Kenyan fintech lawyer and confirm the donation-only model
2. Interview 10 potential beneficiaries and 5 potential sponsors
3. Get sandbox accounts: Daraja, Paystack, one KYC provider
4. Set up the monorepo with `docker-compose` for MongoDB (single-node replica set), Redis and Kafka
5. Create the six services from section 7, but only build `auth`, `funding` and `wallet` for the first slice. Add the other three after it works
6. Build the ledger inside `wallet-service` first, with heavy tests. Everything else depends on it
7. Build one thin slice end to end: verified user creates campaign, sponsor pays by STK Push, admin approves milestone, B2C payout lands

When that last step works with KES 10, you have a platform.

## Current state of the code

What the first version in these repositories does:

- Register, sign in, KYC submission with duplicate ID number detection, admin approval
- Posts, likes, comments, follows, reviews, reports, public profiles
- Private and group chat over WebSocket, video calls and screen share through LiveKit
- Project and debt campaigns, admin review, sponsorship into escrow, milestone proof and release, refunds
- Double-entry ledger on MongoDB, M-Pesa STK Push deposits, withdrawals paid out by an admin
- AI campaign coach, translation and scam screening

Not built yet: face matching with a KYC provider, file uploads, automated B2C and B2B payouts, cards, PayPal, crypto, Redis, Kafka, the API gateway, push notifications, stories and reels, end-to-end encryption, field verifiers, trust score.
Do not take real money from the public before the legal work in section 20 and a security review are done.

## Running it locally

```bash
cd /home/graham218/MyProjects/brightforth/brightforth
./dev.sh start
./dev.sh status
cd ../brightforth-flutter-frontend && flutter run -d chrome
```

The admin login is in `brightforth-auth-service/.env` (`ADMIN_EMAIL` and `ADMIN_PASSWORD`).

## Local ports

| What | Port |
|---|---|
| Auth, social, messenger, funding, wallet, AI | 9101 to 9106 (each has a console at `/console`) |
| LiveKit signalling | 9107 |
| LiveKit media over TCP | 9108 |
| LiveKit media over UDP | 9109 |
| MongoDB | 27027 |
| Flutter web app | 2000 |
