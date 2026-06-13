# frozen_string_literal: true

# Periodically reconciles stock for a location against an external feed. Schedule
# via cron/sidekiq-scheduler, or trigger after a supplier webhook. The actual
# feed fetch is delegated so this job stays a thin orchestration layer.
class InventorySyncJob < ApplicationJob
  queue_as :inventory

  # Transient infra hiccups (feed/db) are worth retrying with backoff.
  retry_on StandardError, wait: :polynomially_longer, attempts: 5

  def perform(stock_location_id, counts)
    stock_location = Spree::StockLocation.find_by(id: stock_location_id)
    return if stock_location.nil?

    result = Inventory::ReconcileStockService.call(stock_location: stock_location, counts: counts)

    if result.success?
      Rails.logger.info(
        msg: "inventory_sync.completed",
        stock_location_id: stock_location_id,
        updated: result.data[:updated],
        missing_skus: result.data[:missing_skus]
      )
    else
      Rails.logger.error(msg: "inventory_sync.failed", error: result.error)
      raise result.error.to_s
    end
  end
end
