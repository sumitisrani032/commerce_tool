# frozen_string_literal: true

# Deep health check for load balancers / uptime monitors. Unlike Rails' built-in
# /up (which only confirms the app booted), /healthz verifies the critical
# downstream dependencies — Postgres and Redis — are actually reachable.
class HealthController < ActionController::API
  def show
    checks = {
      database: database_ok?,
      redis: redis_ok?
    }
    healthy = checks.values.all?

    render json: {
      status: healthy ? "ok" : "degraded",
      checks: checks,
      revision: ENV["APP_REVISION"],
      time: Time.current.iso8601
    }, status: healthy ? :ok : :service_unavailable
  end

  private

  def database_ok?
    ActiveRecord::Base.connection.execute("SELECT 1")
    true
  rescue StandardError
    false
  end

  def redis_ok?
    Sidekiq.redis(&:ping) == "PONG"
  rescue StandardError
    false
  end
end
