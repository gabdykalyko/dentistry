# frozen_string_literal: true

module Clinics
  module GQL
    module QueryTypeConcern
      extend ActiveSupport::Concern

      included do
        # Queries for clinics domain will be added here
      end
    end
  end
end
