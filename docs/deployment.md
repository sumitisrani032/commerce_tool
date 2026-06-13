# Deployment Strategy (AWS)

Both apps ship as containers. The backend runs on **ECS Fargate** (separate web
and worker services); the storefront runs on **ECS Fargate** (or Vercel). Data
is managed: **RDS PostgreSQL**, **ElastiCache Redis**, **S3 + CloudFront**.

## Topology

```mermaid
flowchart TB
  R53[Route 53] --> CF[CloudFront]
  CF --> ALB1[ALB - storefront]
  CF --> S3pub[(S3 product images)]
  R53 --> ALB2[ALB - backend api/admin]

  ALB1 --> FE[ECS: storefront tasks]
  ALB2 --> WEB[ECS: rails web tasks]

  subgraph ECS Cluster
    FE
    WEB
    WK[ECS: sidekiq worker tasks]
  end

  WEB --> RDS[(RDS PostgreSQL Multi-AZ)]
  WK --> RDS
  WEB --> EC[(ElastiCache Redis)]
  WK --> EC
  WEB --> S3pub
  FE --> WEB
```

## Build & push images

Both Dockerfiles produce small production images (Rails: multi-stage, non-root,
jemalloc, libvips; Next.js: standalone output). Tag with the git SHA and push to
ECR:

```bash
docker build -t $ECR/commerce-backend:$SHA ./backend
docker build --build-arg SPREE_API_URL=$API --build-arg SPREE_PUBLISHABLE_KEY=$PK \
             -t $ECR/commerce-storefront:$SHA ./frontend
docker push $ECR/commerce-backend:$SHA && docker push $ECR/commerce-storefront:$SHA
```

## ECS services

| Service | Container CMD | Notes |
|---|---|---|
| `web` | `bin/rails server` | behind ALB; `/up` liveness, `/healthz` readiness |
| `worker` | `bundle exec sidekiq -C config/sidekiq.yml` | no ALB; scale on queue depth |
| `storefront` | `node server.js` | port 3001; behind ALB/CloudFront |
| `release` (one-off task) | `bin/rails db:migrate` | run before promoting web/worker |

## Configuration & secrets

- 12-factor: all config via environment (see `.env.example`). Store secrets in
  **AWS Secrets Manager / SSM Parameter Store**, injected into the task
  definition — never baked into images.
- Set `RAILS_ENV=production`, `RAILS_LOG_TO_STDOUT=true` (logs → CloudWatch),
  `SECRET_KEY_BASE`, `DATABASE_URL`, `REDIS_URL`/`REDIS_CACHE_URL`,
  `AWS_*` (or use the task IAM role for S3), `SENTRY_DSN`, `APP_REVISION=$SHA`.
- S3: prefer an **IAM task role** over static keys; `storage.yml` resolves
  credentials from the environment/role automatically.

## Release flow

1. CI green on `main` (rspec, brakeman, rubocop, biome, tsc).
2. Build + push both images tagged `$SHA`.
3. Run the `release` task: `db:migrate`.
4. Update web/worker/storefront services to the new image (rolling deploy);
   ALB health checks gate the rollout.
5. Verify `/healthz` and a storefront smoke path; Sentry release = `$SHA`.

## Scaling & resilience

- **Web/storefront**: target-tracking autoscaling on CPU + ALB request count.
- **Worker**: scale on Redis queue latency/depth.
- **RDS**: Multi-AZ, automated backups, read replica for reporting if needed.
- **Redis**: ElastiCache with separate logical DBs (0 = queue, 1 = cache); a
  cache flush never drops jobs.
- **CDN**: CloudFront in front of S3 (images) and the storefront; long-lived
  cache headers + `Spree.cdn_host` for absolute image URLs.

## Rollback

Re-point ECS services to the previous image tag and run the inverse migration
only if a migration was destructive (prefer expand/contract migrations so
rollback needs no schema change).
