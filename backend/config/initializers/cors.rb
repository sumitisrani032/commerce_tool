# frozen_string_literal: true

# CORS for the headless Next.js storefront (and any future mobile/JS clients).
# Origins are env-driven so we never hard-code production hosts. In development
# we default to the Next.js dev server on :3001.
allowed_origins = ENV.fetch("CORS_ORIGINS", "http://localhost:3001,http://127.0.0.1:3001")
                     .split(",").map(&:strip).reject(&:blank?)

Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    origins(*allowed_origins)

    resource "/api/*",
             headers: :any,
             methods: %i[get post put patch delete options head],
             expose: %w[X-Spree-Token Authorization],
             credentials: false,
             max_age: 600
  end
end
