# frozen_string_literal: true

module Razorpay
  # Creates a Razorpay Order for a Spree order so the storefront can open Razorpay
  # Checkout. Returns everything the JS SDK needs (key_id, rzp order id, amount).
  #
  #   Razorpay::CreateOrderService.call(order: spree_order, payment_method: pm)
  class CreateOrderService < ApplicationService
    def initialize(order:, payment_method:)
      @order = order
      @payment_method = payment_method
    end

    def call
      return failure('missing order or payment method') if @order.nil? || @payment_method.nil?
      return failure('order has no outstanding balance') if @order.outstanding_balance <= 0

      rzp_order = @payment_method.client::Order.create(
        amount: subunit_amount,
        currency: @order.currency,
        receipt: @order.number,
        notes: { spree_order_number: @order.number, store_id: @order.store_id }
      )

      # Persist the linkage for the confirm step + webhook reconciliation.
      @order.update!(metadata: @order.metadata.to_h.merge('razorpay_order_id' => rzp_order.id))

      success(
        razorpay_order_id: rzp_order.id,
        key_id: @payment_method.preferred_key_id,
        amount: subunit_amount,
        currency: @order.currency,
        order_number: @order.number
      )
    rescue StandardError => e
      failure(e.message)
    end

    private

    # Razorpay expects the smallest currency unit (paise/cents) as an integer.
    def subunit_amount
      (@order.outstanding_balance * 100).round
    end
  end
end
