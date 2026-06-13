# Authentication Flow

## Admin & app users (Devise)

Spree 5.4 uses **native Devise**, scope `:user` (because
`Spree::User.model_name.singular_route_key == "user"` → helper `current_user`).
The legacy `spree_auth_devise` gem is intentionally **not** used — it targets the
old `spree_frontend`/`spree_backend` stack and its controllers don't load under
`spree_storefront`/`spree_admin`.

Wiring (`config/initializers/spree.rb`, `config/routes.rb`, `app/models/spree/user.rb`):

- `Spree.user_class == Spree.admin_user_class == "Spree::User"` (one table,
  role-based admin via `Spree::Role` / `user.spree_admin?`).
- `devise_for :user` registered inside the Spree engine routes (path `:user`),
  with custom sessions/registrations/passwords controllers.
- `Spree::User` includes `Spree::UserMethods/UserAddress/UserPaymentSource`,
  enables Devise modules (`database_authenticatable`, `registerable`,
  `recoverable`, `rememberable`, `trackable`, `validatable`, `confirmable`,
  `lockable`) and `acts_as_paranoid` (soft delete).

```mermaid
sequenceDiagram
  participant U as User
  participant W as Rails (Devise)
  U->>W: POST /user/sign_in (email, password)
  W->>W: validate, set warden session, track sign-in
  W-->>U: session cookie (httpOnly, secure in prod)
  U->>W: GET /admin (spree_admin? required)
  W-->>U: 200 if admin role, else redirect
```

## Storefront (headless) — API keys + JWT

The Next.js storefront authenticates to the Storefront API v3 in two layers:

1. **Publishable key** (`pk_*`, `X-Spree-Api-Key`): identifies the store for
   every Store API request. Scoped per store, safe to use server-side in the
   frontend. Generate with `bin/rails storefront:publishable_key`.
2. **Customer session** (JWT): `POST /api/v3/store/auth/login` returns a token +
   refresh token; the storefront keeps them in httpOnly cookies and sends the
   bearer token for customer-scoped endpoints (orders, addresses, profile).
   Guest carts use an order token (`X-Spree-Token`).

```mermaid
sequenceDiagram
  participant FE as Next.js (server)
  participant API as Storefront API v3
  FE->>API: any request + X-Spree-Api-Key: pk_*
  API-->>FE: store-scoped data
  FE->>API: POST auth/login {email,password} + pk_*
  API-->>FE: { token, refresh_token }
  Note over FE: store tokens in httpOnly cookies
  FE->>API: GET customers/me/orders (Bearer token)
  API-->>FE: customer orders
```

Rate limiting (rack-attack) protects `sign_in`/`password` and `/api/*`. Secret
(`sk_*`) keys are for server-to-server Admin API use and are stored as HMAC
digests, never in plaintext.
