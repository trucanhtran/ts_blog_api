Rails.application.routes.draw do
  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Swagger UI + swagger.yaml (development and test only; see config/initializers/rswag.rb).
  if defined?(Rswag::Ui)
    mount Rswag::Ui::Engine => "/api-docs"
    mount Rswag::Api::Engine => "/api-docs"
  end

  namespace :api do
    namespace :v1 do
      scope :auth do
        post "sign_up", to: "registrations#create"
        post "sign_in", to: "sessions#create"
        delete "sign_out", to: "sessions#destroy"
      end

      get "me", to: "me#show"
      patch "me", to: "me#update"
      get "me/likes", to: "me#likes"

      # Usernames may contain dots, so they must not be read as a format.
      resources :users, only: %i[index show], param: :username, format: false,
        constraints: { username: %r{[^/]+} } do
        get :posts, on: :member
      end

      resources :topics, only: :index
      resources :uploads, only: :create

      resources :posts do
        resource :like, only: %i[create destroy]
        resources :comments, shallow: true
      end
    end
  end
end
