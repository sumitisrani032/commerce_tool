# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

Spree::Core::Engine.load_seed if defined?(Spree::Core)

# RBAC roles. :admin (SuperUser) and :default (customer) ship with Spree; we add
# :customer_service (scoped staff access — see config/initializers/spree.rb).
# Assign to a user with: user.spree_roles << Spree::Role.find_by(name: "customer_service")
%w[admin customer_service].each do |role_name|
  Spree::Role.where(name: role_name).first_or_create!
end

# Ensure the default store has a publishable API key (pk_*) for the headless
# Next.js storefront (SPREE_PUBLISHABLE_KEY). Print it with:
#   bin/rails storefront:publishable_key
if (store = Spree::Store.default) && store.persisted?
  store.api_keys.active.publishable.first_or_create!(
    key_type: 'publishable',
    name: 'Headless Storefront'
  )

  # Auto-provision the Razorpay payment method when credentials are present
  # (dev/docker). In production, create it from the admin instead. The storefront
  # checkout renders the Razorpay option for any active Spree::PaymentMethod::Razorpay.
  if ENV['RAZORPAY_KEY_ID'].present? && ENV['RAZORPAY_KEY_SECRET'].present?
    razorpay = Spree::PaymentMethod::Razorpay.where(name: 'Razorpay').first_or_initialize
    razorpay.update!(
      description: 'Pay securely with Razorpay (UPI, cards, netbanking, wallets)',
      active: true,
      display_on: 'both',
      preferred_key_id: ENV['RAZORPAY_KEY_ID'],
      preferred_key_secret: ENV['RAZORPAY_KEY_SECRET'],
      preferred_webhook_secret: ENV.fetch('RAZORPAY_WEBHOOK_SECRET', '')
    )
    razorpay.stores << store unless razorpay.stores.include?(store)
  end
end
