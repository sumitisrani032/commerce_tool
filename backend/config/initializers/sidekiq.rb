# frozen_string_literal: true

# Sidekiq client/server Redis wiring. The queue (db 0) is kept separate from the
# Rails cache (db 1, see production.rb) so a cache flush never drops jobs.
redis_url = ENV.fetch("REDIS_URL", "redis://localhost:6379/0")
redis_opts = { url: redis_url, network_timeout: 5 }

Sidekiq.configure_server do |config|
  config.redis = redis_opts

  # Surface job errors to Sentry (the sentry-sidekiq integration also hooks in).
  config.death_handlers << lambda do |job, ex|
    Sentry.capture_exception(ex, extra: { job: job["class"], jid: job["jid"] }) if defined?(Sentry)
  end
end

Sidekiq.configure_client do |config|
  config.redis = redis_opts
end
