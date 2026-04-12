# frozen_string_literal: true

# Bullet is bundled only for :test (see Gemfile). It is not loaded in development/production.
if defined?(Bullet) && Rails.env.test?
  Rails.application.config.after_initialize do
    Bullet.enable = true
    Bullet.raise = true
    Bullet.n_plus_one_query_enable = true
    Bullet.unused_eager_loading_enable = true
    Bullet.counter_cache_enable = true
  end
end
