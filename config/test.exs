import Config

config :weather_api, WeatherApiWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "d9d8EdcqwZU2eVNog2UbQfx18SpvbjWCA5j68gXdki5vCb9cTQki5ggS3iSMK/J2",
  server: false

config :logger, level: :warning

# Routes WeatherApi.Weather's HTTP calls through a Req.Test stub instead of
# hitting the real Open-Meteo API in the test suite.
config :weather_api,
  weather_req_options: [plug: {Req.Test, WeatherApi.Weather}, retry: false]

config :phoenix, :plug_init_mode, :runtime
config :phoenix, sort_verified_routes_query_params: true
