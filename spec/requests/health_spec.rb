# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Health check (GET /up)", type: :request do
  it "returns success for GET /up" do
    get rails_health_check_path

    expect(response).to have_http_status(:ok)
  end
end
