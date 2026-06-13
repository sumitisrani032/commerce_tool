# frozen_string_literal: true

module Spree
  module Api
    module V3
      module Store
        # Server-to-server Razorpay webhook receiver (no publishable key; secured
        # by HMAC signature on the raw body). Reconciles payments that the client
        # confirm step may have missed (e.g. browser closed after capture).
        #
        #   POST /api/v3/store/razorpay/webhook
        #
        # Inherits from V3::BaseController (NOT Store::BaseController) to skip the
        # publishable-key check; webhooks authenticate via signature instead.
        class RazorpayWebhooksController < Spree::Api::V3::BaseController
          def create
            payload = request.body.read
            verify_webhook!(payload)
            event = JSON.parse(payload)

            case event['event']
            when 'payment.captured', 'order.paid'
              reconcile(event)
            end

            head :ok
          rescue SecurityError
            head :unauthorized
          rescue StandardError => e
            Rails.logger.error(msg: 'razorpay_webhook.error', error: e.message)
            head :unprocessable_entity
          end

          private

          def reconcile(event)
            entity = event.dig('payload', 'payment', 'entity') || {}
            spree_number = entity.dig('notes', 'spree_order_number')
            return if spree_number.blank?

            order = current_store.orders.find_by(number: spree_number)
            return if order.nil?

            # Idempotent: skip if we already recorded this Razorpay payment.
            razorpay_payment_id = entity['id']
            return if order.payments.exists?(response_code: razorpay_payment_id)

            payment = order.payments.create!(
              payment_method: razorpay_method,
              amount: order.outstanding_balance,
              response_code: razorpay_payment_id,
              state: 'checkout'
            )
            payment.purchase!
            order.next! if order.confirm?
          end

          def verify_webhook!(payload)
            signature = request.headers['X-Razorpay-Signature']
            razorpay_method.client
            ::Razorpay::Utility.verify_webhook_signature(
              payload, signature, razorpay_method.preferred_webhook_secret
            )
          end

          def razorpay_method
            @razorpay_method ||=
              current_store.payment_methods.active.find_by(type: 'Spree::PaymentMethod::Razorpay') ||
              (raise ActiveRecord::RecordNotFound, 'Razorpay payment method not configured')
          end
        end
      end
    end
  end
end
