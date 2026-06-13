# Local Development Setup

Two ways to run: **native** (fast inner loop) or **Docker Compose** (full
production-like stack). Backend and frontend are separate apps.

## Prerequisites

- Ruby **3.4.8**, Bundler
- Node.js **22+**, npm
- PostgreSQL **16**, Redis **7**
- libvips (Active Storage image processing)

## Backend (native)

```bash
cd backend
bundle install
cp ../.env.example ../.env          # or export the vars; dotenv loads .env in dev/test
bin/rails db:setup                  # create + migrate + seed (store, sample data, roles, API key)
bin/rails server                    # http://localhost:3000  (admin at /admin)
bundle exec sidekiq -C config/sidekiq.yml   # second terminal — background jobs
```

Background jobs run through Sidekiq locally too (set `ACTIVE_JOB_ADAPTER=async`
to bypass Redis if you don't want a worker running).

### Get the storefront API key

```bash
cd backend
bin/rails storefront:publishable_key
# prints SPREE_API_URL + SPREE_PUBLISHABLE_KEY=pk_...
```

## Frontend (native)

```bash
cd frontend
npm install
cp .env.local.example .env.local    # set SPREE_API_URL + SPREE_PUBLISHABLE_KEY from above
npm run dev                         # http://localhost:3001
```

`npm run check` runs Biome (lint + format); `npx tsc --noEmit` typechecks. The
storefront theme is **black & white** (see `src/app/globals.css`).

## Docker Compose (full stack)

```bash
cp .env.example .env
# set SECRET_KEY_BASE (bin/rails secret) and SPREE_PUBLISHABLE_KEY
docker compose up --build
```

Brings up Postgres, Redis, the Rails web app (`:3000`), a Sidekiq worker, and the
Next.js storefront (`:3001`). The web entrypoint runs `db:prepare` automatically.
Seed once with `docker compose run --rm web bin/rails db:seed`.

## Tests & quality gates (mirrors CI)

```bash
# backend
cd backend
bin/rails db:test:prepare
bundle exec rspec
bundle exec rubocop
bundle exec brakeman -q

# frontend
cd frontend
npm run check
npx tsc --noEmit
```

## Environment note (this workspace)

This dev box defaults to a different Ruby; the project uses RVM gemset
`ruby-3.4.8@commerce_tool`. If `rvm use` is unavailable, export the gemset paths
directly (GEM_HOME / GEM_PATH / PATH) before running `bin/rails`. Services:
Postgres on `:5432` (db `commerce_tool_development`), Redis on `:6379`.
