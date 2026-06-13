# frozen_string_literal: true

# Builds the previous day's sales summary for every active store and caches it
# for the admin dashboard. Intended to run nightly (cron/sidekiq-scheduler).
class DailySalesReportJob < ApplicationJob
  queue_as :reports

  def perform(on = Date.yesterday.to_s)
    date = Date.parse(on.to_s)

    Spree::Store.find_each do |store|
      result = Reports::DailySalesService.call(store: store, on: date)
      next unless result.success?

      Rails.cache.write(
        "reports:daily_sales:#{store.id}:#{date}",
        result.data,
        expires_in: 30.days
      )
      Rails.logger.info(result.data.merge(msg: "daily_sales_report.cached"))
    end
  end
end
