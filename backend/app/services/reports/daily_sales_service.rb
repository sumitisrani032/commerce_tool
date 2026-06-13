# frozen_string_literal: true

module Reports
  # Aggregates completed-order sales for a single day, per store. Returns a plain
  # hash the caller can persist (Spree::Report), email, or cache.
  #
  #   Reports::DailySalesService.call(store: store, on: Date.yesterday)
  class DailySalesService < ApplicationService
    def initialize(store:, on: Date.current)
      @store = store
      @date = on
    end

    def call
      return failure("no store") if @store.nil?

      orders = @store.orders.complete
                     .where(completed_at: @date.all_day)

      success(
        store_id: @store.id,
        date: @date.to_s,
        orders_count: orders.count,
        gross_sales: orders.sum(:total).to_f,
        items_sold: Spree::LineItem.where(order_id: orders.select(:id)).sum(:quantity),
        currency: @store.default_currency
      )
    rescue StandardError => e
      failure(e.message)
    end
  end
end
