# Database Schema & ERD

PostgreSQL, **139 tables** (`backend/db/schema.rb`, schema version
`2026_06_13_123719`). The bulk is Spree 5.4's commerce schema; this project adds
the `versions` audit table (PaperTrail) and the `spree_stripe_*` tables. Below is
the **core commerce subset** most relevant to the catalog → cart → order flow.

## Core ERD

```mermaid
erDiagram
  spree_taxonomies ||--o{ spree_taxons : has
  spree_taxons ||--o{ spree_products_taxons : classifies
  spree_products ||--o{ spree_products_taxons : in
  spree_products ||--o{ spree_variants : has
  spree_variants ||--o{ spree_prices : priced_by
  spree_variants ||--o{ spree_stock_items : stocked_as
  spree_stock_locations ||--o{ spree_stock_items : holds

  spree_users ||--o{ spree_orders : places
  spree_users ||--o{ spree_addresses : owns
  spree_orders ||--o{ spree_line_items : contains
  spree_variants ||--o{ spree_line_items : sold_as
  spree_orders ||--o{ spree_payments : paid_by
  spree_payment_methods ||--o{ spree_payments : via
  spree_orders ||--o{ spree_shipments : ships_as

  spree_promotions ||--o{ spree_coupon_codes : grants
  spree_orders ||--o{ spree_order_promotions : applies

  spree_users ||--o{ spree_role_users : assigned
  spree_roles ||--o{ spree_role_users : grants
  spree_stores ||--o{ spree_api_keys : authenticates
```

## Key tables

| Domain | Tables |
|---|---|
| Catalog | `spree_products`, `spree_variants`, `spree_prices`, `spree_option_types/values`, `spree_product_properties` |
| Categories | `spree_taxonomies`, `spree_taxons`, `spree_products_taxons` |
| Inventory | `spree_stock_locations`, `spree_stock_items`, `spree_stock_movements` |
| Cart / Order | `spree_orders`, `spree_line_items`, `spree_shipments`, `spree_adjustments` |
| Payments | `spree_payments`, `spree_payment_methods`, `spree_payment_sources`, `spree_stripe_payment_intents` |
| Customers | `spree_users`, `spree_addresses`, `spree_customer_groups`, `spree_customer_group_users` |
| Promotions | `spree_promotions`, `spree_promotion_rules/actions`, `spree_coupon_codes` |
| RBAC | `spree_roles`, `spree_role_users`, `spree_permissions` (via permission sets) |
| Auth/API | `spree_users` (Devise columns), `spree_api_keys` (publishable/secret) |
| Audit | `versions` (PaperTrail) — Product / Promotion / User changes |

## Indexing & query notes

- Spree ships extensive indexes (unique slugs per locale, stock-item uniqueness,
  promotion-rule associations, adjustment performance indexes). The migration
  set includes several dedicated "add performance indexes" / "fix unique index"
  migrations.
- `pg_trgm` extension is enabled (`enable_pg_trgm_extension`) for fuzzy product
  search (`ILIKE`/trigram).
- Counter caches exist on products/taxons/variants (image counts, product
  counts) to avoid N+1 COUNT queries on listing pages.
- Money is stored in decimal columns; Razorpay/Stripe amounts are converted to
  the smallest currency subunit at the gateway boundary (see payment services).

## Regenerating the ERD

For a full visual ERD of all 139 tables, add the `rails-erd` gem in development
and run `bundle exec erd`, or point a tool like dbdiagram.io / SchemaSpy at the
database. The mermaid diagram above is intentionally scoped to the commerce core.
