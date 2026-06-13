# frozen_string_literal: true

module Razorpay
  # Verifies the Razorpay Checkout callback signature and, if valid, records a
  # completed Spree::Payment and advances the order. Idempotent: a repeat call
  # for an already-recorded razorpay_payment_id is a no-op success.
  #
  #   Razorpay::VerifyPaymentService.call(
  #     order: spree_order, payment_method: pm,
  #     razorpay_order_id:, razorpay_payment_id:, razorpay_signature:
  #   )
  class VerifyPaymentService < ApplicationService
    def initialize(order:, payment_method:, razorpay_order_id:, razorpay_payment_id:, razorpay_signature:)
      @order = order
      @payment_method = payment_method
      @razorpay_order_id = razorpay_order_id
      @razorpay_payment_id = razorpay_payment_id
      @razorpay_signature = razorpay_signature
    end

    def call
      return failure("missing order or payment method") if @order.nil? || @payment_method.nil?
      return success(payment: existing_payment, idempotent: true) if existing_payment

      verify_signature!

      payment = nil
      ActiveRecord::Base.transaction do
        payment = @order.payments.create!(
          payment_method: @payment_method,
          amount: @order.outstanding_balance,
          response_code: @razorpay_payment_id,
          state: "checkout"
        )
        # Drives payment_method#purchase -> marks payment completed + updates
        # the order's payment_state (funds already captured at Razorpay).
        payment.purchase!
        @order.next! if @order.confirm? # advance checkout -> complete when ready
      end

      success(payment: payment)
    rescue SecurityError
      failure("signature verification failed")
    rescue StandardError => e
      failure(e.message)
    end

    private

    def verify_signature!
      # Sets SDK auth then HMAC-verifies "<order_id>|<payment_id>" with key_secret.
      @payment_method.client
      ::Razorpay::Utility.verify_payment_signature(
        razorpay_order_id: @razorpay_order_id,
        razorpay_payment_id: @razorpay_payment_id,
        razorpay_signature: @razorpay_signature
      )
    end

    def existing_payment
      @existing_payment ||= @order.payments.find_by(response_code: @razorpay_payment_id)
    end
  end
end
