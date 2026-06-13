# frozen_string_literal: true

module Spree
  # Razorpay payment method for the headless storefront.
  #
  # Flow (see Razorpay::CreateOrderService + Razorpay::VerifyPaymentService):
  #   1. Storefront calls the backend to create a Razorpay Order for the cart.
  #   2. Razorpay Checkout (JS) collects payment and returns a signature.
  #   3. Storefront posts the signature back; we verify it (HMAC) and capture,
  #      creating a completed Spree::Payment.
  #   4. A webhook (RazorpayWebhooksController) reconciles async/edge cases.
  #
  # It is a source-less, off-site gateway (like Spree::PaymentMethod::Check):
  # funds are already captured at Razorpay by the time Spree drives purchase!.
  class PaymentMethod::Razorpay < Spree::PaymentMethod
    preference :key_id, :string
    preference :key_secret, :password
    preference :webhook_secret, :password

    # Razorpay charges in the smallest currency subunit (paise for INR).
    def payment_source_class
      nil
    end

    def source_required?
      false
    end

    def payment_profiles_supported?
      false
    end

    def auto_capture?
      true
    end

    def actions
      %w[capture void credit]
    end

    # Configure the SDK with THIS method's credentials and return it. Razorpay's
    # SDK keeps auth in a global, so always call this immediately before use.
    def client
      ::Razorpay.setup(preferred_key_id, preferred_key_secret)
      ::Razorpay
    end

    # Funds are captured during the storefront confirm step, so by the time
    # Spree drives purchase!/capture! we just acknowledge success.
    def purchase(_amount_in_cents, _source, gateway_options)
      Spree::PaymentResponse.new(true, 'Razorpay payment captured', {},
                                 authorization: gateway_options[:order_id])
    end
    alias_method :capture, :purchase

    def authorize(_amount_in_cents, _source, gateway_options)
      Spree::PaymentResponse.new(true, 'Razorpay payment authorized', {},
                                 authorization: gateway_options[:order_id])
    end

    def can_capture?(payment)
      %w[checkout pending].include?(payment.state)
    end

    def can_void?(payment)
      payment.state != 'void'
    end

    # Full refund. response_code carries the razorpay_payment_id.
    def void(response_code, _gateway_options = {})
      refund(response_code, nil)
    end

    # Partial/full refund (admin reimbursements). amount is in cents.
    def credit(amount_in_cents, response_code, _gateway_options = {})
      refund(response_code, amount_in_cents)
    end

    private

    def refund(razorpay_payment_id, amount_in_cents)
      opts = amount_in_cents ? { amount: amount_in_cents.to_i } : {}
      refund = client::Payment.fetch(razorpay_payment_id).refund(opts)
      Spree::PaymentResponse.new(true, 'Razorpay refund issued', { id: refund.id }, authorization: refund.id)
    rescue StandardError => e
      Spree::PaymentResponse.new(false, "Razorpay refund failed: #{e.message}", {})
    end
  end
end
