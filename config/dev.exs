import Config

config :weather_api, WeatherApiWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base: "vUxlfZMo7ITbUtDXOiPjsqLcUnlglumiztOOGVk/dKQD/Zm1at2IsPHL+UOrdH4N",
  watchers: []

config :weather_api, dev_routes: true

config :logger, :default_formatter, format: "[$level] $message\n"

config :phoenix, :stacktrace_depth, 20
config :phoenix, :plug_init_mode, :runtime
