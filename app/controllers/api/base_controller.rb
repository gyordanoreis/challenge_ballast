# frozen_string_literal: true

module Api
  class BaseController < ApplicationController
    include Authentication

    def pundit_user
      Current.user
    end
  end
end
