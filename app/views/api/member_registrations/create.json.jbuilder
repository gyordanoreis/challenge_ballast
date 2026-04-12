# frozen_string_literal: true

json.partial! "api/shared/token_and_user", token: @session_token, user: @user
