# frozen_string_literal: true

# Attribute audit-trail versions to the signed-in admin. PaperTrail's controller
# mixin defaults whodunnit to `current_user`; Spree's admin uses
# `spree_current_user`, so we point it there.
module Spree
  module Admin
    module BaseControllerDecorator
      def self.prepended(base)
        base.before_action :set_paper_trail_whodunnit
      end

      private

      def user_for_paper_trail
        spree_current_user&.id
      end
    end
  end
end

Spree::Admin::BaseController.prepend(Spree::Admin::BaseControllerDecorator) if defined?(Spree::Admin::BaseController)
