# frozen_string_literal: true

# Audit trail for catalog changes (price, status, name, …). Each save records a
# version with the diff and the admin who made it (PaperTrail.whodunnit).
module Spree
  module ProductDecorator
    def self.prepended(base)
      # Guard: in dev the decorator reloads, and has_paper_trail raises if called
      # twice on the same class.
      return if base.respond_to?(:paper_trail_options)

      base.has_paper_trail(ignore: %i[updated_at created_at])
    end
  end
end

Spree::Product.prepend(Spree::ProductDecorator)
