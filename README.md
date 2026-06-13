# Commerce Tool — Production-Ready E-Commerce Platform

A modern, scalable, secure **headless** e-commerce platform: a Rails + Spree Commerce 5.4
backend (Storefront API v3 + Admin) and a separate Next.js storefront, engineered for
production and designed to be extended with AI-powered features later.

## Monorepo layout

```
commerce_tool/
├── backend/            # Rails 7.2.3 + Ruby 3.4.8 + Spree 5.4 (Storefront API v3 + Admin)
├── frontend/           # Next.js 16 + React 19 + TypeScript + Tailwind 4 storefront
├── docs/               # Architecture, ERD, auth, deployment, security & performance
├── docker-compose.yml  # Local stack: postgres, redis, web, sidekiq, storefront
├── .github/            # CI/CD (GitHub Actions) + Dependabot
└── README.md
```

> **Architecture choice — headless.** The Rails app owns commerce logic, data, and the
> admin, exposing the **Spree Storefront API v3**. The customer-facing UI is a separate
> Next.js app (the official [`spree/storefront`](https://github.com/spree/storefront),
> vendored into `frontend/`) consuming that API with a publishable key. The two deploy
> independently, and the same API can serve future mobile apps. Storefront theme is
> **black & white**.

## Technology stack

| Layer            | Technology                                                        |
|------------------|-------------------------------------------------------------------|
| Language/Runtime | Ruby 3.4.8                                                         |
| Framework        | Rails 7.2.3                                                        |
| Commerce engine  | Spree Commerce 5.4 (admin, core, Storefront API v3)               |
| Database         | PostgreSQL 16                                                      |
| Cache / queue    | Redis 7                                                            |
| Background jobs  | Sidekiq                                                            |
| Storefront UI    | Next.js 16 + React 19 + TypeScript + Tailwind CSS 4 (`@spree/sdk`) |
| Object storage   | AWS S3 (Active Storage)                                            |
| Payments         | Stripe + Razorpay                                                  |
| Email            | SendGrid / AWS SES (Action Mailer)                                |
| Monitoring       | Sentry, structured JSON logs, health checks                       |
| Infra            | Docker, AWS ECS/EC2, RDS, S3, CloudFront                          |

## Quick start (local, with Docker)

```bash
cp .env.example .env          # set SECRET_KEY_BASE + SPREE_PUBLISHABLE_KEY
docker compose up --build     # backend :3000 (admin /admin) · storefront :3001
```

## Quick start (local, native)

```bash
# 1) Backend — Rails + Spree API/admin
cd backend
bundle install
bin/rails db:setup                  # create, migrate, seed (store, sample data, roles, API key)
bin/rails server                    # http://localhost:3000  (admin at /admin)
bundle exec sidekiq -C config/sidekiq.yml   # second terminal — background jobs
bin/rails storefront:publishable_key        # prints SPREE_API_URL + SPREE_PUBLISHABLE_KEY

# 2) Frontend — Next.js storefront
cd ../frontend
npm install
cp .env.local.example .env.local    # paste SPREE_API_URL + SPREE_PUBLISHABLE_KEY
npm run dev                         # http://localhost:3001
```

See [`docs/local-development.md`](docs/local-development.md) for full setup, and
[`docs/architecture.md`](docs/architecture.md) for the system design and roadmap.

## Documentation

- [Architecture & design decisions](docs/architecture.md)
- [Database schema & ERD](docs/database-erd.md)
- [Authentication flow](docs/authentication.md)
- [Local development setup](docs/local-development.md)
- [Deployment strategy (AWS)](docs/deployment.md)
- [Security checklist](docs/security-checklist.md)
- [Performance optimization plan](docs/performance.md)
