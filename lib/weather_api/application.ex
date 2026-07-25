defmodule WeatherApi.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      WeatherApiWeb.Telemetry,
      {DNSCluster, query: Application.get_env(:weather_api, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: WeatherApi.PubSub},
      {Finch, name: WeatherApi.Finch},
      WeatherApiWeb.Endpoint
    ]

    opts = [strategy: :one_for_one, name: WeatherApi.Supervisor]
    Supervisor.start_link(children, opts)
  end

  @impl true
  def config_change(changed, _new, removed) do
    WeatherApiWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
