# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Razorpay::VerifyPaymentService do
  let(:payment_method) do
    instance_double(Spree::PaymentMethod::Razorpay)
  end

  it 'fails fast when the order is missing' do
    result = described_class.call(
      order: nil, payment_method: payment_method,
      razorpay_order_id: 'o', razorpay_payment_id: 'p', razorpay_signature: 's'
    )
    expect(result).to be_failure
    expect(result.error).to match(/missing order/)
  end

  it 'returns a signature failure when verification raises SecurityError' do
    order = instance_double(
      'Spree::Order',
      payments: instance_double('payments', find_by: nil)
    )
    allow(payment_method).to receive(:client)
    allow(::Razorpay::Utility).to receive(:verify_payment_signature)
      .and_raise(SecurityError, 'bad sig')

    result = described_class.call(
      order: order, payment_method: payment_method,
      razorpay_order_id: 'o', razorpay_payment_id: 'p', razorpay_signature: 'bad'
    )

    expect(result).to be_failure
    expect(result.error).to eq('signature verification failed')
  end
end
