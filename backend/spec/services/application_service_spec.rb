# frozen_string_literal: true

require 'rails_helper'

RSpec.describe ApplicationService do
  # A tiny concrete service to exercise the base class contract.
  let(:service_class) do
    Class.new(described_class) do
      def initialize(ok:); @ok = ok; end

      def call
        @ok ? success(value: 42) : failure('nope', code: 1)
      end
    end
  end

  it '.call instantiates and invokes #call' do
    result = service_class.call(ok: true)
    expect(result).to be_success
    expect(result.data).to eq(value: 42)
    expect(result.error).to be_nil
  end

  it 'returns a failure result with error + data' do
    result = service_class.call(ok: false)
    expect(result).to be_failure
    expect(result.success?).to be(false)
    expect(result.error).to eq('nope')
    expect(result.data).to eq(code: 1)
  end
end
