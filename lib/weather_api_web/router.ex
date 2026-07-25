defmodule WeatherApiWeb.Router do
  use WeatherApiWeb, :router

  pipeline :api do
    plug :accepts, ["json", "html"]
  end

  scope "/api", WeatherApiWeb do
    pipe_through :api

    get "/weather", WeatherController, :index
  end

  # LiveDashboard is dev-only; put it behind auth before enabling in prod.
  if Application.compile_env(:weather_api, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through [:fetch_session, :protect_from_forgery]

      live_dashboard "/dashboard", metrics: WeatherApiWeb.Telemetry
    end
  end
end
