# frozen_string_literal: true

# Structured request logging. Replaces Rails' multi-line per-request log with a
# single structured event, emitted as JSON in production/staging so it can be
# shipped to CloudWatch / ELK / Datadog and queried by field.
Rails.application.configure do
  config.lograge.enabled = !Rails.env.development?

  # JSON in deployed environments, key=value in test for readability.
  config.lograge.formatter =
    if Rails.env.test?
      Lograge::Formatters::KeyValue.new
    else
      Lograge::Formatters::Json.new
    end

  # Keep the default Rails logger for ActiveJob/Sidekiq lines.
  config.lograge.keep_original_rails_log = true

  # Enrich each request event with fields useful for an e-commerce platform:
  # request id (correlate across services), current user, store, params.
  config.lograge.custom_options = lambda do |event|
    payload = event.payload
    {
      time: Time.current.iso8601,
      host: event.payload[:host],
      request_id: payload[:request_id],
      user_id: payload[:user_id],
      store_id: payload[:store_id],
      params: payload[:params]&.except("controller", "action", "format", "utf8"),
      exception: payload[:exception]&.first,
      exception_message: payload[:exception_object]&.message
    }.compact
  end
end
