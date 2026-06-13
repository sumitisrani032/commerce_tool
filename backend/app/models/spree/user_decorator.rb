# frozen_string_literal: true

# Audit trail for user accounts. Sensitive auth columns are skipped entirely so
# password hashes / reset tokens are never serialized into the versions table.
module Spree
  module UserDecorator
    def self.prepended(base)
      return if base.respond_to?(:paper_trail_options) # dev reload guard

      base.has_paper_trail(
        skip: %w[
          encrypted_password reset_password_token reset_password_sent_at
          remember_created_at remember_token confirmation_token unlock_token
          sign_in_count current_sign_in_at last_sign_in_at
          current_sign_in_ip last_sign_in_ip failed_attempts
        ],
        ignore: %i[updated_at created_at]
      )
    end
  end
end

Spree::User.prepend(Spree::UserDecorator)
