Rails.application.routes.draw do
  # Native Spree 5.4 Devise authentication.
  #
  # Spree.user_class == Spree.admin_user_class (single Spree::User table with
  # role-based admin access), so there is ONE Devise scope (:user). The admin
  # reuses it — Spree::Admin::BaseController#try_spree_current_user falls back to
  # the generic current_user when admin_user_class == user_class, and
  # spree_admin_login_path resolves to new_user_session_path. We therefore do NOT
  # register a second `devise_for` for the admin (it would collide on the
  # new_user_session route name). The admin session/password controllers shipped
  # by spree_admin are only needed when admin uses a distinct user class.
  Spree::Core::Engine.add_routes do
    scope "(:locale)", locale: /#{Spree.available_locales.join('|')}/, defaults: { locale: nil } do
      devise_for(
        Spree.user_class.model_name.singular_route_key,
        class_name: Spree.user_class.to_s,
        path: :user,
        controllers: {
          sessions: "spree/user_sessions",
          passwords: "spree/user_passwords",
          registrations: "spree/user_registrations"
        },
        router_name: :spree
      )
    end
  end
  # Custom Razorpay endpoints, added into Spree's v3 Storefront API namespace.
  Spree::Core::Engine.add_routes do
    namespace :api, defaults: { format: "json" } do
      namespace :v3 do
        namespace :store do
          resources :carts, only: [] do
            member do
              post "razorpay/order",   to: "carts/razorpay#create_order"
              post "razorpay/confirm", to: "carts/razorpay#confirm"
            end
          end
          post "razorpay/webhook", to: "razorpay_webhooks#create"
        end
      end
    end
  end

  # This line mounts Spree's routes at the root of your application.
  # This means, any requests to URLs such as /products, will go to
  # Spree::ProductsController.
  # If you would like to change where this engine is mounted, simply change the
  # :at option to something different.
  #
  # We ask that you don't use the :as option here, as Spree relies on it being
  # the default of "spree".
  mount Spree::Core::Engine, at: "/"
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Liveness: 200 if the app booted with no exceptions. Readiness/deep check
  # (/healthz) additionally verifies Postgres + Redis are reachable.
  get "up" => "rails/health#show", as: :rails_health_check
  get "healthz" => "health#show", as: :health_check

  # Sidekiq dashboard, gated to signed-in Spree admins only.
  require "sidekiq/web"
  authenticate(Spree.user_class.model_name.singular_route_key.to_sym, ->(u) { u.spree_admin? }) do
    mount Sidekiq::Web => "/admin/sidekiq"
  end

  # Render dynamic PWA files from app/views/pwa/*
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest

  # Defines the root path route ("/")
  # root "posts#index"
end
