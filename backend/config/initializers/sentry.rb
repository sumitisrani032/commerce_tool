# frozen_string_literal: true

# Error & performance monitoring. No-ops unless SENTRY_DSN is set, so local dev
# and CI stay quiet. Breadcrumbs come from Rails + Sidekiq integrations.
if ENV["SENTRY_DSN"].present?
  Sentry.init do |config|
    config.dsn = ENV["SENTRY_DSN"]
    config.breadcrumbs_logger = %i[active_support_logger http_logger]
    config.environment = ENV.fetch("SENTRY_ENVIRONMENT", Rails.env)
    config.release = ENV["APP_REVISION"] # set to the git SHA at deploy time

    # Performance tracing — sample a fraction of requests/jobs in production.
    config.traces_sample_rate = ENV.fetch("SENTRY_TRACES_SAMPLE_RATE", "0.1").to_f

    # Never ship PII or secrets to Sentry.
    config.send_default_pii = false
    config.before_send = lambda do |event, _hint|
      event.request&.data = nil
      event
    end

    # Don't report routine, expected exceptions.
    config.excluded_exceptions += %w[
      ActiveRecord::RecordNotFound
      ActionController::RoutingError
      ActionController::InvalidAuthenticityToken
    ]
  end
end
