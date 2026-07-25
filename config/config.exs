import Config

config :weather_api,
  generators: [timestamp_type: :utc_datetime]

config :weather_api, WeatherApiWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [json: WeatherApiWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: WeatherApi.PubSub,
  live_view: [signing_salt: "HDyLgvz1"]

config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

config :phoenix, :json_library, Jason

# Must stay last: overrides the config above per environment.
import_config "#{config_env()}.exs"
