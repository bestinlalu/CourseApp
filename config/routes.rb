Rails.application.routes.draw do
  get "dashboard/show"
  get "session/new"
  root "session#new"
  get "/login", to: "session#new"
  post "/login", to: "session#create"
  delete "/logout", to: "session#destroy"

  get "/signup", to: "students#new"

  get "/dashboard", to: "dashboard#show", as: :dashboard
  # get "/enrollment_history(/:id)", to: "enrollments#index", as: :enrollment_history

  resources :students
  resources :admins, except: [ :new, :create ]

  resources :feedbacks, only: [ :index, :new, :create, :edit, :update, :destroy, :show ] do
    collection { get :mine }
  end

  resources :enrollments, only: [ :index, :new, :create, :destroy ]
  resources :courses

  resource :cart, only: [ :show ] do
    post "add/:course_id", to: "carts#add", as: "add_to"
    delete "remove/:course_id", to: "carts#remove", as: "remove_from"
    get "checkout", to: "carts#checkout"
    post "/save", to: "carts#save", as: "save"
  end
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
