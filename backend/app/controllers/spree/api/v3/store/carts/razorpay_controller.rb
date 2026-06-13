# frozen_string_literal: true

module Spree
  module Api
    module V3
      module Store
        module Carts
          # Razorpay checkout endpoints, nested under a cart:
          #   POST /api/v3/store/carts/:cart_id/razorpay/order   -> create Razorpay order
          #   POST /api/v3/store/carts/:cart_id/razorpay/confirm -> verify signature + capture
          class RazorpayController < Spree::Api::V3::Store::BaseController
            include Spree::Api::V3::CartResolvable

            # Create a Razorpay Order for the cart's outstanding balance.
            def create_order
              find_cart!
              result = Razorpay::CreateOrderService.call(order: @cart, payment_method: razorpay_method)

              if result.success?
                render json: result.data, status: :created
              else
                render json: { error: result.error }, status: :unprocessable_entity
              end
            end

            # Verify the Razorpay Checkout signature and record the payment.
            def confirm
              find_cart!
              result = Razorpay::VerifyPaymentService.call(
                order: @cart,
                payment_method: razorpay_method,
                razorpay_order_id: params.require(:razorpay_order_id),
                razorpay_payment_id: params.require(:razorpay_payment_id),
                razorpay_signature: params.require(:razorpay_signature)
              )

              if result.success?
                render_order
              else
                render json: { error: result.error }, status: :unprocessable_entity
              end
            end

            private

            def razorpay_method
              @razorpay_method ||=
                current_store.payment_methods.active.find_by(type: "Spree::PaymentMethod::Razorpay") ||
                (raise ActiveRecord::RecordNotFound, "Razorpay payment method not configured")
            end
          end
        end
      end
    end
  end
end
