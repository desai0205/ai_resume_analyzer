Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  root "home#index"

  resources :analyses, only: %i[new create show] do
    member do
      get :status
    end
  end
end
