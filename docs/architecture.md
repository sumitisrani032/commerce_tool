# Architecture & Design Decisions

Commerce Tool is a **headless** e-commerce platform: a Rails + Spree backend
exposing the Spree Storefront API + Admin, and a separate Next.js storefront
that consumes that API. The two apps live in one monorepo but deploy
independently.

## System diagram

```mermaid
flowchart LR
  subgraph Client
    B[Browser / Mobile]
  end

  subgraph CDN["CloudFront CDN"]
    SF_CDN[Storefront assets]
    IMG[S3 product images]
  end

  subgraph Frontend["frontend/ — Next.js 16 (ECS/Vercel)"]
    SSR[App Router + RSC\nSSR/SSG]
  end

  subgraph Backend["backend/ — Rails 7.2 + Spree 5.4 (ECS)"]
    WEB[Puma web\nStorefront API v3 + Admin]
    WORK[Sidekiq workers]
  end

  subgraph Data
    PG[(PostgreSQL / RDS)]
    RED[(Redis\ncache + queue)]
    S3[(S3 buckets)]
  end

  subgraph Ext[External services]
    STR[Stripe]
    RZP[Razorpay]
    MAIL[SendGrid / SES]
    SEN[Sentry]
  end

  B --> CDN
  B -->|HTTPS| SSR
  SSR -->|Storefront API v3\n+ publishable key| WEB
  B -->|/admin| WEB
  WEB --- PG
  WEB --- RED
  WEB --> S3
  WORK --- PG
  WORK --- RED
  IMG --> S3
  WEB --> STR & RZP & MAIL & SEN
  WORK --> MAIL & SEN
```

## Why these choices

- **Headless (separate frontend).** The Rails app owns commerce logic, data, and
  the admin; the storefront is a standalone Next.js app talking to the
  **Storefront API v3** with a publishable (`pk_*`) key. This lets the frontend
  scale, deploy, and iterate independently, and keeps the door open for mobile
  apps reusing the same API. The official [`spree/storefront`](https://github.com/spree/storefront)
  is vendored into `frontend/` (MIT, fork-and-customize).
- **Spree 5.4 native Devise auth** (scope `:user`), not the legacy
  `spree_auth_devise` gem. See the auth flow doc / `config/initializers/spree.rb`.
- **Service Object pattern** (`app/services`, `ApplicationService` + `Result`)
  keeps business logic out of controllers/models and unit-testable.
- **Sidekiq + Redis** for all async work (emails, inventory sync, reports,
  webhooks). Redis is also the Rails cache store (separate logical DB).
- **S3 + CloudFront** for product images / documents via Active Storage.
- **Observability first**: structured JSON logs (lograge), Sentry, `/healthz`
  deep checks, request-id correlation.

## Folder structure

```
commerce_tool/
├── backend/                       # Rails 7.2.3 + Ruby 3.4.8 + Spree 5.4
│   ├── app/
│   │   ├── controllers/
│   │   │   ├── health_controller.rb            # /healthz deep check
│   │   │   ├── concerns/log_context.rb         # request/user/store log tags
│   │   │   └── spree/                           # auth + API v3 (Razorpay) + decorators
│   │   ├── jobs/                                # InventorySyncJob, DailySalesReportJob
│   │   ├── models/spree/                        # User, payment_method/razorpay, *_decorator (audit)
│   │   └── services/                            # ApplicationService + Inventory/Reports/Razorpay
│   ├── config/
│   │   ├── initializers/                        # lograge, sentry, rack_attack, cors, secure_headers, sidekiq, spree
│   │   ├── sidekiq.yml                          # queues & concurrency
│   │   └── storage.yml                          # S3 public/private services
│   ├── spec/                                    # RSpec
│   └── Dockerfile                               # production image
├── frontend/                      # Next.js 16 + React 19 + TS + Tailwind 4 storefront
│   ├── src/app/[country]/[locale]/              # i18n routes (storefront + checkout groups)
│   ├── src/components/ · src/lib/data/          # UI + Server Actions (@spree/sdk)
│   └── Dockerfile                               # standalone image (:3001)
├── docs/                          # this documentation
├── docker-compose.yml             # postgres + redis + web + sidekiq + storefront
└── .env.example
```

## Request lifecycle (storefront read)

1. Browser hits the Next.js app (SSR/SSG).
2. A Server Action / RSC calls the Storefront API v3 with the publishable key
   (`X-Spree-Api-Key`) — credentials never reach the browser.
3. Rails resolves the current store/locale/currency, serves serialized JSON
   (Redis-cached where applicable), tagged with a request id in structured logs.

## Designed for future AI features

The architecture deliberately leaves seams for the AI roadmap:

| Feature | Seam |
|---|---|
| Product recommendations / semantic search | `Spree.search_provider` is pluggable; product data already flows through the API. Add a vector index (pgvector/Meilisearch) fed by a Sidekiq job. |
| AI product description generator | A `Products::GenerateDescription` service + background job; admin partial hook (`Spree.admin.partials`). |
| Shopping assistant / support chatbot | A new API namespace + service objects; reuse the publishable-key auth + rate limiting. |
| Personalized promotions | Spree promotion rules are extensible (`Spree.promotions.rules`); segment via the customer-group tables already in schema. |

All of these are additive: new services + jobs + (optionally) a new API
controller, with no change to the core checkout path.
