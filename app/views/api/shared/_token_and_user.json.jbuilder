# frozen_string_literal: true

json.token token
json.user do
  json.id user.id
  json.email user.email
  json.profile_type user.profile_type
  json.profile_id user.profile_id
end
