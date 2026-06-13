# frozen_string_literal: true

# Enriches the lograge request event with correlation fields. Included into both
# the Rails ApplicationController and Spree::BaseController (via decorator) so
# every request — storefront API, admin, or app — is tagged with who/where.
module LogContext
  extend ActiveSupport::Concern

  private

  def append_info_to_payload(payload)
    super
    payload[:request_id] = request.request_id
    payload[:user_id]    = current_log_user&.id
    payload[:store_id]   = current_log_store&.id
  end

  def current_log_user
    return spree_current_user if respond_to?(:spree_current_user)
    current_user if respond_to?(:current_user)
  rescue StandardError
    nil
  end

  def current_log_store
    current_store if respond_to?(:current_store)
  rescue StandardError
    nil
  end
end
