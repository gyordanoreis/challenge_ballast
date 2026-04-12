Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    resource :session, only: %i[create destroy]
    resources :passwords, param: :token, only: %i[create update]
    resources :books, only: %i[index show create edit update destroy] do
      collection do
        get :search
      end

      resources :borrowings, only: %i[index], module: :books
    end

    resources :librarian_invites, only: %i[create]
    post "members/register", to: "member_registrations#create", as: :member_registration

    resources :borrowings, only: %i[create] do
      member do
        patch :mark_returned
      end
    end

    get "dashboard/librarian", to: "librarian_dashboards#show", as: :librarian_dashboard
    get "dashboard/member", to: "member_dashboards#show", as: :member_dashboard
  end

  # Defines the root path route ("/")
  # root "posts#index"
end
