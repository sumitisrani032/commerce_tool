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
