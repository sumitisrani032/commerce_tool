# Commerce Tool — Production-Ready E-Commerce Platform

A modern, scalable, secure e-commerce platform built on **Spree Commerce 5** with the
official Spree Storefront (Hotwire + Tailwind), engineered for production and designed to
be extended with AI-powered features later.

## Monorepo layout

```
commerce_tool/
├── backend/            # Rails 7.2.3 + Ruby 3.4.8 + Spree 5 (storefront + admin + API)
├── docs/               # Architecture, ERD, deployment, security & performance docs
├── docker-compose.yml  # Local dev stack: web, sidekiq, postgres, redis
├── .github/            # CI/CD (GitHub Actions) + Dependabot
└── README.md
```

> **Architecture choice:** Spree 5 ships a first-class Rails storefront (Hotwire/Turbo +
> Tailwind) rendered server-side. We use it directly rather than a separate headless
> Next.js app — fewer moving parts, full SSR/SEO out of the box, and the JSON Storefront
> API v2 remains available for a future headless frontend or mobile app.

## Technology stack

| Layer            | Technology                                                        |
|------------------|-------------------------------------------------------------------|
| Language/Runtime | Ruby 3.4.8                                                         |
| Framework        | Rails 7.2.3                                                        |
| Commerce engine  | Spree Commerce 5 (storefront, admin, core, API v2)                |
| Database         | PostgreSQL 16                                                      |
| Cache / queue    | Redis 7                                                            |
| Background jobs  | Sidekiq                                                            |
| Storefront UI    | Hotwire (Turbo + Stimulus) + Tailwind CSS                         |
| Object storage   | AWS S3 (Active Storage)                                            |
| Payments         | Stripe + Razorpay                                                  |
| Email            | SendGrid / AWS SES (Action Mailer)                                |
| Monitoring       | Sentry, structured JSON logs, health checks                       |
| Infra            | Docker, AWS ECS/EC2, RDS, S3, CloudFront                          |

## Quick start (local, with Docker)

```bash
cp .env.example .env          # fill in secrets
docker compose up --build     # web on http://localhost:3000
```

## Quick start (local, native)

```bash
cd backend
bundle install
bin/rails db:setup            # create, migrate, seed (incl. sample store + admin)
bin/rails server              # http://localhost:3000  (admin at /admin)
bundle exec sidekiq           # in a second terminal
```

See [`docs/local-development.md`](docs/local-development.md) for full setup, and
[`docs/architecture.md`](docs/architecture.md) for the system design and roadmap.

## Documentation

- [Architecture & design decisions](docs/architecture.md)
- [Database schema & ERD](docs/database-erd.md)
- [Local development setup](docs/local-development.md)
- [Deployment strategy (AWS)](docs/deployment.md)
- [Security checklist](docs/security-checklist.md)
- [Performance optimization plan](docs/performance.md)
