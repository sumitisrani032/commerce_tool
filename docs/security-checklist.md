# Security Checklist

Status of the security controls requested for the platform. ✅ implemented in
this repo · ⚙️ configured, needs production secrets/values · 📋 operational task.

## Authentication & authorization

- ✅ **Devise auth** (native Spree 5.4, scope `:user`) with `confirmable`,
  `lockable`, `recoverable`, `trackable`, `validatable`.
- ✅ **RBAC** via Spree roles + permission sets (`:admin`, `:customer_service`,
  `:default`); least-privilege customer-service role.
- ✅ **Storefront API auth** with publishable (`pk_*`) keys, scoped per store;
  secret (`sk_*`) keys are HMAC-digested at rest (`spree_api_keys.token_digest`).
- ⚙️ JWT for the storefront session (Spree v3 `auth/login` + refresh tokens) —
  available in the API; storefront stores tokens in httpOnly cookies.

## Transport & headers

- ✅ **secure_headers**: HSTS (prod), `X-Frame-Options=SAMEORIGIN`,
  `X-Content-Type-Options=nosniff`, referrer policy, secure+httponly+samesite
  cookies in production.
- ✅ **CORS** locked to configured storefront origins (`CORS_ORIGINS`), scoped to
  `/api/*` only.
- 📋 Terminate TLS at the ALB/CloudFront; redirect HTTP→HTTPS.

## Abuse & input

- ✅ **Rate limiting** (rack-attack): global per-IP, stricter on login/password
  endpoints (credential stuffing), API throttle; Redis-backed, localhost/health
  safelisted; throttling events logged.
- ✅ **CSRF protection**: Rails default for the admin/session controllers (API is
  token-authenticated, not cookie-CSRF).
- ✅ **Strong params** throughout (Rails/Spree controllers).
- ✅ **Payment signature verification**: Razorpay checkout signature (HMAC-SHA256)
  and webhook signature verified before any state change; Stripe via spree_stripe
  webhook keys.

## Data protection

- ✅ **Secrets via ENV / Secrets Manager**; `.env` gitignored, `.env.example`
  documents required vars; nothing secret in images.
- ✅ **Audit log** (PaperTrail) on Product/Promotion/User, attributed to the admin
  (`whodunnit`); **password/token/sign-in columns excluded** from audit payloads.
- ✅ **PII-safe monitoring**: Sentry `send_default_pii=false`, request data
  scrubbed, expected exceptions excluded.
- 📋 Encrypt RDS/S3 at rest (KMS); enable S3 bucket policies + block public ACLs
  (serve images through CloudFront, not public bucket ACLs).

## Operational

- ✅ **Deep health check** `/healthz` (DB + Redis) for readiness probes.
- ✅ **Sidekiq Web dashboard** gated to signed-in admins (`spree_admin?`).
- ✅ **Dependency scanning**: Brakeman (Rails) + Dependabot (bundler/npm/actions)
  in CI.
- 📋 Rotate API keys / secrets periodically; revoke via `spree_api_keys.revoked_at`.
- 📋 WAF on CloudFront/ALB; security group least-privilege; VPC private subnets
  for RDS/Redis.
