# Performance Optimization Plan

## Caching (Redis)

- **Cache store**: `:redis_cache_store` in production (logical DB 1, separate
  from the Sidekiq queue on DB 0), connection-pooled, with a Sentry error
  handler so a cache outage degrades rather than crashes.
- **Fragment caching**: cache expensive Spree storefront/admin partials and
  serialized API responses keyed by record + `updated_at` (Russian-doll).
- **HTTP caching**: the Storefront API supports ETag/Last-Modified
  (`http_caching` concern); CloudFront caches storefront assets + images.
- **Report cache**: `DailySalesReportJob` precomputes per-store daily sales into
  the cache for instant admin dashboards.

## Database

- Spree's shipped indexes + project performance-index migrations cover slugs,
  stock items, promotion rules, adjustments.
- `pg_trgm` for trigram search; counter caches avoid N+1 COUNTs on listings.
- Use `includes`/`preload` (the API already passes `includes=`) to avoid N+1;
  watch slow queries via `verbose_query_logs` (dev) and RDS Performance Insights.
- RDS read replica for heavy reporting; connection pool sized to
  `RAILS_MAX_THREADS`.

## Background processing

- Move all non-request work to Sidekiq: emails, inventory sync, reports,
  webhooks. Prioritized queues (`critical` → `low`) in `config/sidekiq.yml`.
- Idempotent + retriable jobs (`retry_on` with backoff) so transient failures
  self-heal without duplicating side effects.

## Frontend (Next.js storefront)

- App Router + **React Server Components**: data fetched server-side via
  `@spree/sdk`, minimal client JS.
- **Partial Prerendering / SSG** for catalog + product pages
  (`generateStaticParams`), streamed Suspense boundaries for dynamic sections.
- `next/image` for responsive, lazy, blurred-placeholder product images served
  from CloudFront.
- Standalone output → small container, fast cold starts. Lighthouse target
  90+/100 (the upstream storefront benchmarks 98 desktop / 88 mobile).

## Asset & media delivery

- S3 + CloudFront for images and storefront static assets; `Spree.cdn_host`
  emits absolute CDN URLs in API payloads. libvips generates variants off the
  request path (Active Storage).

## Capacity & autoscaling

- Web/storefront: autoscale on CPU + ALB request count.
- Workers: autoscale on Redis queue depth/latency.
- Load-test checkout + catalog before launch; set per-process Puma threads to
  match the DB pool.

## Monitoring the above

- Structured JSON logs (lograge) with request_id/user/store → CloudWatch/ELK.
- Sentry performance tracing (sampled) to find slow endpoints/jobs.
- `/healthz` for dependency health; alert on 5xx rate, p95 latency, queue depth.
