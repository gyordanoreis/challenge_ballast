# frozen_string_literal: true

# API variant of Rails 8 authentication: database-backed Session + Bearer token
# (signed session id) instead of signed cookies.
module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :require_authentication
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
    end
  end

  private
    def require_authentication
      resume_session || render_unauthorized
    end

    def resume_session
      token = bearer_token
      return false if token.blank?

      session_id = SessionToken.decode(token)
      return false if session_id.blank?

      session = Session.find_by(id: session_id)
      return false unless session

      Current.session = session
      true
    end

    def authenticated?
      resume_session
      Current.session.present?
    end

    def render_unauthorized
      skip_authorization if respond_to?(:skip_authorization, true)
      render partial: "api/shared/single_error", locals: { message: "Unauthorized" }, formats: :json, status: :unauthorized
    end

    def bearer_token
      request.authorization.to_s[/\ABearer (.+)\z/, 1]
    end

    def start_new_session_for(user)
      user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip).tap do |session|
        Current.session = session
      end
    end

    def terminate_session
      Current.session&.destroy
      Current.session = nil
    end
end
