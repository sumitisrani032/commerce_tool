# frozen_string_literal: true

# Base class for the Service Object pattern used across the app for non-trivial
# business logic (keeps controllers/models thin and logic unit-testable).
#
# Usage:
#   class Foo::DoThing < ApplicationService
#     def initialize(order:); @order = order; end
#     def call
#       return failure("no order") if @order.nil?
#       success(total: @order.total)
#     end
#   end
#
#   result = Foo::DoThing.call(order: order)
#   result.success? # => true/false
#   result.data     # => { total: ... }
#   result.error    # => message when failed
class ApplicationService
  # Lightweight result object so callers branch on success?/failure? rather than
  # rescuing exceptions for control flow.
  Result = Struct.new(:success, :data, :error, keyword_init: true) do
    def success? = success
    def failure? = !success
  end

  def self.call(...)
    new(...).call
  end

  private

  def success(data = {})
    Result.new(success: true, data: data, error: nil)
  end

  def failure(error, data = {})
    Result.new(success: false, data: data, error: error)
  end
end
