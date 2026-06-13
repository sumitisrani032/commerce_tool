# Configure Spree Preferences
#
# Note: Initializing preferences available within the Admin will overwrite any changes that were made through the user interface when you restart.
#       If you would like users to be able to update a setting with the Admin it should NOT be set here.
#
# Note: If a preference is set here it will be stored within the cache & database upon initialization.
#       Just removing an entry from this initializer will not make the preference value go away.
#       Instead you must either set a new value or remove entry, clear cache, and remove database entry.
#
# In order to initialize a setting do:
# config.setting_name = 'new value'
#
# More on configuring Spree preferences can be found at:
# https://docs.spreecommerce.org/developer/customization
Spree.config do |config|
  # Example:
  # Uncomment to stop tracking inventory levels in the application
  # config.track_inventory_levels = false
end

# Background job queue names
# Spree.queues.default = :default
# Spree.queues.events = :default  # Event subscribers (Spree::Events::SubscriberJob)
# Spree.queues.variants = :default
# Spree.queues.stock_location_stock_items = :default
# Spree.queues.coupon_codes = :default

# Use a CDN host for images, eg. Cloudfront. Used to generate absolute image
# URLs (consumed by the headless storefront + Storefront API).
Spree.cdn_host = ENV["AWS_CLOUDFRONT_HOST"] if ENV["AWS_CLOUDFRONT_HOST"].present?

# Multi-store setup
# You need to set a wildcard `root_domain` on the store to enable multi-store setup
# all new stores will be created in a subdomain of the root domain, eg. store1.lvh.me, store2.lvh.me, etc.
# Spree.root_domain = ENV.fetch('SPREE_ROOT_DOMAIN', 'lvh.me')

# Route Spree's asset storage to S3 when configured. Public assets (product
# images) go to the CloudFront-fronted public bucket; private assets (invoices,
# digital downloads, exports) go to the non-public bucket with signed URLs.
if ENV["AWS_S3_BUCKET"].present?
  Spree.public_storage_service_name = :amazon
  Spree.private_storage_service_name = :amazon_private
end

# Configure Spree Dependencies
#
# Note: If a dependency is set here it will NOT be stored within the cache & database upon initialization.
#       Just removing an entry from this initializer will make the dependency value go away.
#
# More on how to use Spree dependencies can be found at:
# https://docs.spreecommerce.org/customization/dependencies
Spree.dependencies do |dependencies|
  # Example:
  # Uncomment to change the default Service handling adding Items to Cart
  # dependencies.cart_add_item_service = 'MyNewAwesomeService'
end

# Spree::Api::Dependencies.storefront_cart_serializer = 'MyRailsApp::CartSerializer'

# uncomment lines below to add your own custom business logic
# such as promotions, shipping methods, etc
Rails.application.config.after_initialize do
  # Register the custom Razorpay payment method so it appears in the admin
  # ("New Payment Method" type dropdown). Stripe is registered by spree_stripe.
  Rails.application.config.spree.payment_methods << Spree::PaymentMethod::Razorpay

  # Payment methods and shipping calculators
  # Spree.payment_methods << Spree::PaymentMethods::VerySafeAndReliablePaymentMethod
  # Spree.calculators.shipping_methods << Spree::ShippingMethods::SuperExpensiveNotVeryFastShipping
  # Spree.calculators.tax_rates << Spree::TaxRates::FinanceTeamForcedMeToCodeThis

  # Stock splitters and adjusters
  # Spree.stock_splitters << Spree::Stock::Splitters::SecretLogicSplitter
  # Spree.adjusters << Spree::Adjustable::Adjuster::TaxTheRich

  # Custom promotions
  # Spree.calculators.promotion_actions_create_adjustments << Spree::Calculators::PromotionActions::CreateAdjustments::AddDiscountForFriends
  # Spree.calculators.promotion_actions_create_item_adjustments << Spree::Calculators::PromotionActions::CreateItemAdjustments::FinanceTeamForcedMeToCodeThis
  # Spree.promotions.rules << Spree::Promotions::Rules::OnlyForVIPCustomers
  # Spree.promotions.actions << Spree::Promotions::Actions::GiftWithPurchase

  # Taxon rules
  # Spree.taxon_rules << Spree::TaxonRules::ProductsWithColor

  # Exports and reports
  # Spree.export_types << Spree::Exports::Payments
  # Spree.reports << Spree::Reports::MassivelyOvercomplexReportForCfo

  # Admin partials
  # Spree.admin.partials.product_form << 'spree/admin/products/custom_section'

  # Role-based permissions
  # Configure which permission sets are assigned to each role
  # More on permission sets: https://spreecommerce.org/docs/developer/customization/permissions
  Spree.permissions.assign(:default, [ Spree::PermissionSets::DefaultCustomer ])
  Spree.permissions.assign(:admin, [ Spree::PermissionSets::SuperUser ])

  # Customer-service role (RBAC): can view the dashboard, manage orders, and
  # look up customers/products — but cannot change config, promotions, or roles.
  Spree.permissions.assign(:customer_service, [
    Spree::PermissionSets::DashboardDisplay,
    Spree::PermissionSets::OrderManagement,
    Spree::PermissionSets::UserDisplay,
    Spree::PermissionSets::ProductDisplay,
    Spree::PermissionSets::StockDisplay
  ])
  #
  # Available permission sets:
  # - Spree::PermissionSets::SuperUser (full admin access)
  # - Spree::PermissionSets::DefaultCustomer (storefront access)
  # - Spree::PermissionSets::DashboardDisplay (view admin dashboard)
  # - Spree::PermissionSets::OrderDisplay / OrderManagement
  # - Spree::PermissionSets::ProductDisplay / ProductManagement
  # - Spree::PermissionSets::UserDisplay / UserManagement
  # - Spree::PermissionSets::StockDisplay / StockManagement
  # - Spree::PermissionSets::PromotionManagement
  # - Spree::PermissionSets::ConfigurationManagement
  # - Spree::PermissionSets::RoleManagement
end

# Background job queue configuration
# Spree.queues.default = :default
# Spree.queues.events = :default
# Spree.queues.exports = :default
# Spree.queues.images = :default
# Spree.queues.imports = :default
# Spree.queues.products = :default
# Spree.queues.reports = :default
# Spree.queues.variants = :default
# Spree.queues.taxons = :default
# Spree.queues.stock_location_stock_items = :default
# Spree.queues.coupon_codes = :default
# Spree.queues.themes = :default
# Spree.queues.addresses = :default
# Spree.queues.gift_cards = :default
# Spree.queues.webhooks = :default
# Spree.queues.payment_webhooks = :default
# Spree.queues.api_keys = :default
# Spree.queues.search = :default

# Search provider
# Spree.search_provider = 'Spree::SearchProvider::Meilisearch'

Spree.user_class = "Spree::User"
Spree.admin_user_class = "Spree::User"

# Native Devise authentication wiring (from `spree:authentication:devise`).
# Load the authentication helpers (spree_current_user, spree_login_path, …) into
# every controller, and parent Devise's controllers off Spree::BaseController so
# they inherit Spree's store/locale/theme context.
Rails.application.config.to_prepare do
  require_dependency "spree/authentication_helpers"
end

if defined?(Devise) && Devise.respond_to?(:parent_controller)
  Devise.parent_controller = "Spree::BaseController"
end
