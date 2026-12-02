Rails.application.routes.draw do
  resource :session, only: %i[ new create destroy ]
  resources :logs, only: :index
  resources :traces, only: :show
  resources :saved_views, only: %i[ create destroy ]
  resources :log_alerts, only: %i[ index new create ]

  get "up" => "rails/health#show", as: :rails_health_check
  root "logs#index"
end
