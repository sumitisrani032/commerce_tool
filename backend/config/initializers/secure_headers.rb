# frozen_string_literal: true

# Hardened security response headers applied to every response. The headless
# storefront enforces its own CSP, so here we focus on transport/clickjacking/
# referrer/permissions hardening for the Rails-served admin + API.
secure_transport = Rails.env.production? || Rails.env.staging?

SecureHeaders::Configuration.default do |config|
  config.x_frame_options = "SAMEORIGIN"
  config.x_content_type_options = "nosniff"
  config.x_xss_protection = "0" # modern guidance: rely on CSP, disable legacy auditor
  config.referrer_policy = "strict-origin-when-cross-origin"

  # Let Spree's admin/storefront manage their own CSP to avoid double headers.
  config.csp = SecureHeaders::OPT_OUT

  if secure_transport
    config.hsts = "max-age=#{1.year.to_i}; includeSubDomains; preload"
    config.cookies = { secure: true, httponly: true, samesite: { lax: true } }
  else
    # Local dev/test serve plain HTTP — forcing secure cookies/HSTS breaks sessions.
    config.hsts = SecureHeaders::OPT_OUT
    config.cookies = SecureHeaders::OPT_OUT
  end
end
