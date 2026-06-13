# frozen_string_literal: true

# Audit trail for promotions/coupons — sensitive because they affect revenue.
module Spree
  module PromotionDecorator
    def self.prepended(base)
      return if base.respond_to?(:paper_trail_options) # dev reload guard

      base.has_paper_trail(ignore: %i[updated_at created_at])
    end
  end
end

Spree::Promotion.prepend(Spree::PromotionDecorator)
