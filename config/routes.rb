Rails.application.routes.draw do
  resource :session, only: %i[ new create destroy ]
  resources :logs, only: :index
  resources :traces, only: :show
  resources :saved_views, only: %i[ create destroy ]
  resources :deployments, only: %i[ index show create ] do
    resource :release_result, only: :show
  end
  resources :release_policies, only: %i[ new create ]
  resources :metrics, only: %i[ index show ]
  resources :audit_events, only: :index
  namespace :integrations do
    get "github_actions", to: "github_actions#index"
    post "github_actions/webhook", to: "github_actions#receive"
    get "github_actions/metrics", to: "runner_metrics#show"
  end
  resources :errors, only: :index do
    post :resolve, on: :collection
  end
  resources :services, only: :index
  resource :service, only: :show
  resources :log_alerts, only: %i[ index show new create update ]
  resources :log_metrics, only: %i[ index show new create ]

  get "up" => "rails/health#show", as: :rails_health_check
  root "services#index"
end
