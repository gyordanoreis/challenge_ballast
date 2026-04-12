# frozen_string_literal: true

require "uri"

# Browser preflight (OPTIONS) must get Access-Control-Allow-Origin matching the request Origin
# header exactly. A fixed list misses Vite on a new port, Docker/LAN IPs, [::1], etc.
if Rails.env.development?
  explicit_origins = ENV["CORS_ORIGINS"]&.split(",")&.map(&:strip)&.reject(&:blank?)

  development_origin_allowed = lambda do |source|
    uri = URI.parse(source)
    next false unless %w[http https].include?(uri.scheme)

    host = uri.host
    next true if %w[localhost 127.0.0.1 ::1].include?(host)

    # Docker Desktop / WSL / LAN when the dev server advertises a private IP.
    next host.match?(/\A(10\.|172\.(1[6-9]|2\d|3[01])\.|192\.168\.)/)
  rescue URI::InvalidURIError
    false
  end

  Rails.application.config.middleware.insert_before 0, Rack::Cors do
    allow do
      origins do |source, _env|
        next false if source.blank?

        if explicit_origins.present?
          explicit_origins.include?(source)
        else
          development_origin_allowed.call(source)
        end
      end

      resource "/api/*",
        headers: :any,
        methods: %i[get post put patch delete options head],
        max_age: 600

      resource "/up",
        headers: :any,
        methods: %i[get options head],
        max_age: 600
    end
  end
end
