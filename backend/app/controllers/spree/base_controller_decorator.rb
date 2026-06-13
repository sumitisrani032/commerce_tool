# frozen_string_literal: true

# Spree's storefront/admin/API controllers descend from Spree::BaseController,
# not the app's ApplicationController, so we mix LogContext in here too. Loaded
# by the *_decorator autoloader configured in config/application.rb.
module Spree
  module BaseControllerDecorator
    def self.prepended(base)
      base.include(::LogContext)
    end
  end
end

Spree::BaseController.prepend(Spree::BaseControllerDecorator) if defined?(Spree::BaseController)
