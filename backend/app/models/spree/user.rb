# frozen_string_literal: true

module Spree
  # Application user model for native Spree 5.4 Devise authentication.
  #
  # Spree.user_class / Spree.admin_user_class both point here (single user table
  # with role-based access via Spree::Role). The legacy spree_auth_devise gem is
  # intentionally not used; see config/initializers/spree.rb and the
  # spree:{authentication,storefront,admin}:devise generators for the wiring.
  class User < Spree.base_class
    # Spree behaviour (addresses, orders, roles, store credit, payment sources).
    include Spree::UserAddress
    include Spree::UserMethods
    include Spree::UserPaymentSource
    include Spree::Metadata if defined?(Spree::Metadata)

    # Devise modules. Columns for each live on spree_users (see db/schema.rb):
    #   database_authenticatable -> encrypted_password
    #   recoverable              -> reset_password_token / reset_password_sent_at
    #   rememberable             -> remember_created_at / remember_token
    #   trackable                -> sign_in_count, *_sign_in_at, *_sign_in_ip
    #   confirmable              -> confirmation_token, confirmed_at, *_email
    #   lockable                 -> failed_attempts, unlock_token, locked_at
    devise :database_authenticatable, :registerable, :recoverable, :rememberable,
           :trackable, :validatable, :confirmable, :lockable

    # Soft-delete (spree_users.deleted_at) — matches the rest of Spree's models.
    acts_as_paranoid

    before_validation :set_login

    # Admin access is provided by Spree::UserRoles: `Spree::User.spree_admin`
    # (scope) and `user.spree_admin?` (predicate), backed by Spree::Role.

    private

    # Spree historically keys auth on `login`; mirror email so Devise (which keys
    # on email) and any login-based lookups stay consistent.
    def set_login
      self.login ||= email if email.present?
    end
  end
end
