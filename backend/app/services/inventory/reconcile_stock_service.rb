# frozen_string_literal: true

module Inventory
  # Reconciles Spree stock levels against an external source of truth (an ERP /
  # WMS / supplier feed). Here the feed is injected so the service stays testable
  # and the integration detail (HTTP, S3 CSV, SFTP, …) lives at the call site.
  #
  #   Inventory::ReconcileStockService.call(
  #     stock_location: loc,
  #     counts: { "SKU-1" => 12, "SKU-2" => 0 }
  #   )
  class ReconcileStockService < ApplicationService
    def initialize(stock_location:, counts:)
      @stock_location = stock_location
      @counts = counts
    end

    def call
      return failure("no stock location") if @stock_location.nil?

      updated = 0
      missing = []

      @counts.each do |sku, on_hand|
        variant = Spree::Variant.find_by(sku: sku)
        next missing << sku if variant.nil?

        stock_item = @stock_location.stock_item_or_create(variant)
        delta = on_hand.to_i - stock_item.count_on_hand
        next if delta.zero?

        # set! adjusts count_on_hand and writes a stock movement (audit trail).
        stock_item.set_count_on_hand(on_hand.to_i)
        updated += 1
      end

      success(updated: updated, missing_skus: missing)
    rescue StandardError => e
      failure(e.message)
    end
  end
end
