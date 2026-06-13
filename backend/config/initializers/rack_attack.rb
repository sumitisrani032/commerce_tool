# frozen_string_literal: true

# Rate limiting / abuse protection at the Rack layer. Backed by the Rails cache
# (Redis in deployed envs), so limits are shared across all web processes.
class Rack::Attack
  ### Allow-list ###
  # Never throttle health checks or local traffic.
  safelist("allow-localhost") do |req|
    %w[127.0.0.1 ::1].include?(req.ip)
  end

  safelist("allow-health-checks") do |req|
    req.path == "/up" || req.path.start_with?("/healthz")
  end

  ### Throttles ###
  # General request ceiling per IP.
  throttle("req/ip", limit: 300, period: 5.minutes) do |req|
    req.ip unless req.path.start_with?("/assets", "/packs")
  end

  # Login / password-reset endpoints — protect against credential stuffing.
  throttle("logins/ip", limit: 10, period: 1.minute) do |req|
    req.ip if req.post? && req.path.match?(%r{/user/(sign_in|password)})
  end

  # Storefront/admin JSON API by token or IP.
  throttle("api/ip", limit: 120, period: 1.minute) do |req|
    req.ip if req.path.start_with?("/api/")
  end

  ### Response ###
  self.throttled_responder = lambda do |request|
    match_data = request.env["rack.attack.match_data"] || {}
    retry_after = (match_data[:period] || 60).to_s
    headers = {
      "Content-Type" => "application/json",
      "Retry-After" => retry_after
    }
    [ 429, headers, [ { error: "Too many requests. Retry later." }.to_json ] ]
  end
end

# Log throttling events so they surface in structured logs.
ActiveSupport::Notifications.subscribe("throttle.rack_attack") do |_name, _start, _finish, _id, payload|
  req = payload[:request]
  Rails.logger.warn(
    msg: "rack_attack.throttled",
    ip: req.ip,
    path: req.path,
    matched: req.env["rack.attack.matched"]
  )
end
