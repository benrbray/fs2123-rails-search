Rails.application.routes.draw do
  root to: "pages#home"

  get "multisearch_example", to: "pages#multisearch_example"

  resources :movies, only: :index
end