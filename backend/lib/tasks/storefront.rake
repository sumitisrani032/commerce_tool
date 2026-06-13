# frozen_string_literal: true

namespace :storefront do
  desc "Print (creating if needed) the default store's publishable API key for the headless storefront"
  task publishable_key: :environment do
    store = Spree::Store.default
    abort "No default store found. Run db:seed first." if store.nil?

    key = store.api_keys.active.publishable.first_or_create!(
      key_type: "publishable",
      name: "Headless Storefront"
    )

    puts "Store:                #{store.name} (#{store.url})"
    puts "SPREE_API_URL:        http://localhost:3000"
    puts "SPREE_PUBLISHABLE_KEY=#{key.plaintext_token}"
  end
end
