# frozen_string_literal: true

module Api
  class BaseController < ApplicationController
    include Authentication

    def pundit_user
      Current.user
    end

    private
      def render_json_forbidden
        render partial: "api/shared/single_error", locals: { message: "Forbidden" }, formats: :json, status: :forbidden
      end
  end
end
