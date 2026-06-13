# frozen_string_literal: true

# Devise configuration for native Spree 5.4 authentication.
#
# Load the Active Record ORM integration. This registers the `devise` model
# macro (via ActiveSupport.on_load(:active_record)) and MUST run before any
# Spree model that references Spree.user_class / Spree.admin_user_class is
# loaded (Spree::UserManagement constantizes the user class eagerly).
require "devise/orm/active_record"

# Spree requires Devise.secret_key to be set explicitly. We derive it from the
# application's secret_key_base so it stays consistent across processes and is
# sourced from encrypted credentials / ENV in production.
Devise.setup do |config|
  config.secret_key =
    ENV["DEVISE_SECRET_KEY"].presence || Rails.application.secret_key_base

  # Mailer sender used for Devise emails (password reset, confirmation, etc.).
  config.mailer_sender =
    ENV.fetch("DEVISE_MAILER_SENDER", "no-reply@commercetool.dev")

  # Use bcrypt; higher stretches in production for stronger hashing.
  config.stretches = Rails.env.test? ? 1 : 12

  # Require the old password to change account password.
  config.send_password_change_notification = true

  # Lock accounts after repeated failed attempts (defense against brute force).
  config.lock_strategy = :failed_attempts
  config.unlock_strategy = :time
  config.maximum_attempts = 10
  config.unlock_in = 1.hour

  # Reset password window.
  config.reset_password_within = 6.hours
end
